// Smoke test of the bank simulator. Runs in the sandbox: npm --prefix stack/tests run smoke:bank-sim
import { readFileSync } from "node:fs";
import https from "node:https";
import { recoverTypedDataAddress } from "viem";

const PKI = new URL("../pki/out/", import.meta.url).pathname;
const ca = readFileSync(`${PKI}ca.crt`);
let failures = 0;
const result = (ok, msg) => {
  console.log(`${ok ? "PASS" : "FAIL"}  ${msg}`);
  if (!ok) failures++;
};
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function call(identity, method, path, body, headers = {}) {
  const payload = body === undefined ? undefined : JSON.stringify(body);
  const creds = identity ? { cert: readFileSync(`${PKI}${identity}.crt`), key: readFileSync(`${PKI}${identity}.pk8`) } : {};
  return new Promise((resolve, reject) => {
    const req = https.request(
      { host: "bank-sim", port: 8443, path, method, ca, ...creds, headers: { "Content-Type": "application/json", ...headers } },
      (res) => {
        let data = "";
        res.on("data", (c) => (data += c));
        res.on("end", () => resolve({ status: res.statusCode, body: data ? JSON.parse(data) : {} }));
      },
    );
    req.on("error", reject);
    if (payload) req.write(payload);
    req.end();
  });
}

const API = "escrow-api";
const DRIVER = "lab-driver";
const ESCROW_A = "0x00000000000000000000000000000000000000aa";
const ESCROW_B = "0x00000000000000000000000000000000000000bb";
const BRL = "0x00000000000000000000000000000000000000b1";
const key = `smoke-${Date.now()}`;

// ---------------------------------------------------------------- identidade e idempotencia
let noCert = false;
try {
  await call(null, "GET", "/health");
} catch {
  noCert = true;
}
result(noCert, "sem certificado de cliente a conexao TLS e recusada");

const charge = await call(API, "POST", "/pix/charges", { escrowRef: "neg-1", amountCents: 500000 }, { "Idempotency-Key": key });
result(charge.status === 201 && charge.body.status === "PENDING", "escrow-api cria cobranca Pix de R$ 5.000");
const replay = await call(API, "POST", "/pix/charges", { escrowRef: "neg-1", amountCents: 500000 }, { "Idempotency-Key": key });
result(replay.body.chargeId === charge.body.chargeId && replay.body.replayed, "mesma Idempotency-Key devolve a mesma cobranca");
const conflict = await call(API, "POST", "/pix/charges", { escrowRef: "neg-1", amountCents: 1 }, { "Idempotency-Key": key });
result(conflict.status === 422, "mesma chave com outro corpo e recusada (422)");
const forbidden = await call("tx-manager", "POST", "/pix/charges", { escrowRef: "x", amountCents: 1 }, { "Idempotency-Key": `${key}-x` });
result(forbidden.status === 403, "tx-manager NAO cria cobranca (403)");
const notDriver = await call(API, "POST", `/sim/pix/charges/${charge.body.chargeId}/pay`, {});
result(notDriver.status === 403, "escrow-api NAO controla a simulacao (403)");

// ---------------------------------------------------------------- received Pix and reconciliation proof (D114)
const paid = await call(DRIVER, "POST", `/sim/pix/charges/${charge.body.chargeId}/pay`, {});
const e2eId = paid.body.e2eId;
result(paid.status === 201 && paid.body.status === "CONFIRMED", "Pix pago e confirmado na conta bolsao");

const signer = (await call(API, "GET", "/conciliations/signer")).body.address;
const proof = await call(API, "POST", "/conciliations", { e2eId, escrow: ESCROW_A, amountCents: 500000, chainId: 1337, brlToken: BRL });
const message = Object.fromEntries(Object.entries(proof.body.message).map(([k, v]) => [k, /^\d+$/.test(v) ? BigInt(v) : v]));
const recovered = await recoverTypedDataAddress({
  domain: proof.body.domain,
  types: {
    ConciliationProof: [
      { name: "purpose", type: "bytes32" },
      { name: "escrow", type: "address" },
      { name: "amount", type: "uint256" },
      { name: "pixId", type: "bytes32" },
      { name: "issuedAt", type: "uint64" },
      { name: "expiresAt", type: "uint64" },
    ],
  },
  primaryType: "ConciliationProof",
  message,
  signature: proof.body.signature,
});
result(recovered === signer, "prova EIP-712 recupera o endereco do sistema de conciliacao");
result(message.amount === 5_000_000_000n, "valor da prova em unidades do BRL (6 casas): 5.000 BRL");
result(Number(message.expiresAt - message.issuedAt) === 600, "prova com validade de 10 minutos");
result(
  proof.body.domain.chainId === 1337 && proof.body.domain.verifyingContract.toLowerCase() === BRL,
  "dominio amarra rede e BrlToken",
);

const other = await call(API, "POST", "/conciliations", { e2eId, escrow: ESCROW_B, amountCents: 500000, chainId: 1337, brlToken: BRL });
result(other.status === 409, "o mesmo Pix NAO financia outra negociacao (409)");
const wrong = await call(API, "POST", "/conciliations", { e2eId, escrow: ESCROW_A, amountCents: 400000, chainId: 1337, brlToken: BRL });
result(wrong.status === 409, "valor divergente do Pix e recusado (409)");

// ---------------------------------------------------------------- MED trava a conciliacao (D113)
const c2 = await call(API, "POST", "/pix/charges", { escrowRef: "neg-2", amountCents: 10000 }, { "Idempotency-Key": `${key}-2` });
const p2 = await call(DRIVER, "POST", `/sim/pix/charges/${c2.body.chargeId}/pay`, {});
await call(DRIVER, "POST", `/sim/pix/receipts/${p2.body.e2eId}/med`, { kind: "MED" });
const blocked = await call(API, "POST", "/conciliations", { e2eId: p2.body.e2eId, escrow: ESCROW_B, amountCents: 10000, chainId: 1337, brlToken: BRL });
result(blocked.status === 409, "Pix com MED NAO gera prova de conciliacao (409)");

// ---------------------------------------------------------------- payout idempotente e falha injetada
const before = (await call(DRIVER, "GET", "/omnibus/balance")).body.frozenCents;
const payoutId = `1337:0xabc:${Date.now()}`;
const po = { payoutId, kind: "SETTLEMENT", beneficiaryAccountRef: "conta-ref-1", amountCents: 495000, feeCents: 5000 };
const p1 = await call(API, "POST", "/pix/payouts", po);
const pDup = await call(API, "POST", "/pix/payouts", po);
result(p1.status === 201 && pDup.body.replayed === true, "mesmo eventId NAO gera dois Pix de payout (I-O14)");
await sleep(1600);
const done = await call(API, "GET", `/pix/payouts/${encodeURIComponent(payoutId)}`);
result(done.body.status === "CONFIRMED", "payout confirmado");
const after = (await call(DRIVER, "GET", "/omnibus/balance")).body.frozenCents;
result(before - after === 500000, "saldo congelado cai pelo valor bruto (R$ 4.950 + R$ 50 de taxa)");

await call(DRIVER, "POST", "/sim/failures", { payout: 1 });
const failId = `1337:0xdef:${Date.now()}`;
await call(API, "POST", "/pix/payouts", { ...po, payoutId: failId });
await sleep(1600);
const failed = await call(API, "GET", `/pix/payouts/${encodeURIComponent(failId)}`);
result(failed.body.status === "FAILED", "falha injetada gera payout FAILED (vira RECONCILIATION_REQUIRED na escrow-api)");

// ---------------------------------------------------------------- webhooks
const hooks = (await call(DRIVER, "GET", "/sim/webhooks")).body;
const types = new Set(hooks.map((h) => h.type));
result(["PIX_RECEIVED", "PIX_MED_REQUESTED", "PAYOUT_CONFIRMED", "PAYOUT_FAILED"].every((t) => types.has(t)), "webhooks enfileirados para a escrow-api");
result(hooks.every((h) => h.status !== "DELIVERED"), "sem escrow-api no ar, nenhum webhook se perde: ficam PENDING com retry");

console.log(failures === 0 ? "RESULTADO: PASS" : `RESULTADO: FAIL (${failures})`);
process.exit(failures === 0 ? 0 : 1);
