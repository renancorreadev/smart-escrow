// Simulador do banco para o laboratorio do Smart Escrow. NAO e codigo de producao.
//
// Faz o papel de tres sistemas externos do banco (C1): conta bolsao e Pix, sistema de conciliacao (prova assinada,
// D86/D114) e sistema de KYC. Tudo por HTTPS com certificado de cliente obrigatorio (mTLS).
//
//   API do banco (CN=escrow-api):  POST /pix/charges, POST /conciliations, GET /conciliations/signer,
//                                  POST /pix/payouts, GET /pix/payouts/:id, GET /omnibus/balance
//   Controle do teste (CN=lab-driver): POST /sim/pix/charges/:id/pay, POST /sim/pix/receipts/:e2eId/med,
//                                  POST /sim/kyc/:customerId, POST /sim/failures, GET /sim/webhooks
import { createHash, randomBytes, randomUUID } from "node:crypto";
import { existsSync, readFileSync, writeFileSync } from "node:fs";
import https from "node:https";
import { getAddress, isAddress } from "viem";
import { generatePrivateKey, privateKeyToAccount } from "viem/accounts";
import { buildProof, proofDomain, proofTypes } from "./proof.mjs";
import { Store } from "./store.mjs";

const PKI = process.env.PKI_DIR ?? "/pki";
const DATA = process.env.DATA_DIR ?? "/data";
const PORT = Number(process.env.PORT ?? 8443);
const WEBHOOK_BASE_URL = process.env.WEBHOOK_BASE_URL ?? "https://escrow-api:8443";
const MAX_WEBHOOK_ATTEMPTS = 10;

const store = new Store(`${DATA}/state.json`);

// Chave do sistema de conciliacao do banco: gerada na primeira subida e guardada no volume do simulador.
// E o "banco" quem a detem; ela nunca passa pelo HSM do Smart Escrow (o signer so conhece o endereco).
const keyFile = `${DATA}/conciliation.key`;
if (!existsSync(keyFile)) writeFileSync(keyFile, generatePrivateKey(), { mode: 0o600 });
const conciliationAccount = privateKeyToAccount(readFileSync(keyFile, "utf8").trim());

const tls = {
  key: readFileSync(`${PKI}/bank-sim.pk8`),
  cert: readFileSync(`${PKI}/bank-sim.crt`),
  ca: readFileSync(`${PKI}/ca.crt`),
};

// ---------------------------------------------------------------- utilitarios HTTP

class HttpError extends Error {
  constructor(status, title, detail) {
    super(detail ?? title);
    this.status = status;
    this.title = title;
  }
}

const send = (res, status, body) => {
  res.writeHead(status, { "Content-Type": status >= 400 ? "application/problem+json" : "application/json" });
  res.end(JSON.stringify(body, (_, v) => (typeof v === "bigint" ? v.toString() : v)));
};

async function readJson(req) {
  let size = 0;
  const chunks = [];
  for await (const chunk of req) {
    size += chunk.length;
    if (size > 64 * 1024) throw new HttpError(413, "Payload muito grande");
    chunks.push(chunk);
  }
  if (chunks.length === 0) return {};
  try {
    return JSON.parse(Buffer.concat(chunks).toString("utf8"));
  } catch {
    throw new HttpError(400, "JSON invalido");
  }
}

const requireCn = (cn, ...allowed) => {
  if (!allowed.includes(cn)) throw new HttpError(403, "Identidade nao autorizada", `CN=${cn}`);
};

const positiveInt = (v, name) => {
  if (!Number.isSafeInteger(v) || v <= 0) throw new HttpError(400, "Campo invalido", `${name} deve ser inteiro > 0`);
  return v;
};

const address = (v, name) => {
  if (typeof v !== "string" || !isAddress(v)) throw new HttpError(400, "Campo invalido", `${name} nao e endereco`);
  return getAddress(v);
};

/** Idempotency-Key: mesma chave e mesmo corpo devolvem a mesma resposta; corpo diferente e conflito. */
function idempotent(req, body, compute) {
  const key = req.headers["idempotency-key"];
  if (!key) throw new HttpError(400, "Idempotency-Key obrigatorio");
  const bodyHash = createHash("sha256").update(JSON.stringify(body)).digest("hex");
  const previous = store.state.idempotency[key];
  if (previous) {
    if (previous.bodyHash !== bodyHash) throw new HttpError(422, "Idempotency-Key reutilizada com outro corpo");
    return { ...previous.response, replayed: true };
  }
  const response = compute();
  store.state.idempotency[key] = { bodyHash, response };
  return response;
}

function enqueueWebhook(path, type, payload) {
  store.state.webhooks.push({
    eventId: randomUUID(),
    path,
    type,
    payload,
    occurredAt: new Date().toISOString(),
    status: "PENDING",
    attempts: 0,
    nextAttemptAt: Date.now(),
  });
}

// ---------------------------------------------------------------- regras do banco

function createCharge(body) {
  const escrowRef = String(body.escrowRef ?? "");
  if (!escrowRef) throw new HttpError(400, "Campo invalido", "escrowRef obrigatorio");
  const charge = {
    chargeId: randomUUID(),
    escrowRef,
    amountCents: positiveInt(body.amountCents, "amountCents"),
    status: "PENDING",
    createdAt: new Date().toISOString(),
  };
  store.state.charges[charge.chargeId] = charge;
  return charge;
}

function payCharge(chargeId) {
  const charge = store.state.charges[chargeId];
  if (!charge) throw new HttpError(404, "Cobranca nao encontrada");
  if (charge.status !== "PENDING") throw new HttpError(409, "Cobranca ja paga");
  const e2eId = `E${Date.now()}${randomBytes(6).toString("hex")}`.slice(0, 32);
  charge.status = "PAID";
  const receipt = {
    e2eId,
    chargeId,
    escrowRef: charge.escrowRef,
    amountCents: charge.amountCents,
    status: "CONFIRMED",
    receivedAt: new Date().toISOString(),
  };
  store.state.receipts[e2eId] = receipt;
  enqueueWebhook("/webhooks/omnibus-account", "PIX_RECEIVED", receipt);
  return receipt;
}

function conciliate(body) {
  const e2eId = String(body.e2eId ?? "");
  const receipt = store.state.receipts[e2eId];
  if (!receipt) throw new HttpError(404, "Pix nao encontrado");
  if (receipt.status !== "CONFIRMED") throw new HttpError(409, "Pix nao conciliavel", `status ${receipt.status}`);
  const escrow = address(body.escrow, "escrow");
  const amountCents = positiveInt(body.amountCents, "amountCents");
  if (amountCents !== receipt.amountCents) throw new HttpError(409, "Valor divergente do Pix recebido");
  const chainId = positiveInt(body.chainId, "chainId");
  const brlToken = address(body.brlToken, "brlToken");

  // Um Pix financia uma unica negociacao (pix_receipts._id, D78). Reemitir para o mesmo escrow e permitido.
  const bound = store.state.conciliations[e2eId];
  if (bound && bound !== escrow) throw new HttpError(409, "Pix ja conciliado para outra negociacao");
  store.state.conciliations[e2eId] = escrow;

  const message = buildProof({ escrow, amountCents, e2eId });
  return { domain: proofDomain(chainId, brlToken), message };
}

function createPayout(body) {
  const payoutId = String(body.payoutId ?? "");
  if (!payoutId) throw new HttpError(400, "Campo invalido", "payoutId (eventId do desfecho) obrigatorio");
  const existing = store.state.payouts[payoutId];
  if (existing) return { ...existing, replayed: true }; // um desfecho gera no maximo um Pix (I-O14)
  const payout = {
    payoutId,
    kind: String(body.kind ?? "SETTLEMENT"),
    beneficiaryAccountRef: String(body.beneficiaryAccountRef ?? ""),
    amountCents: positiveInt(body.amountCents, "amountCents"),
    feeCents: Number.isSafeInteger(body.feeCents) && body.feeCents >= 0 ? body.feeCents : 0,
    status: "SENT",
    createdAt: new Date().toISOString(),
  };
  if (!payout.beneficiaryAccountRef) throw new HttpError(400, "Campo invalido", "beneficiaryAccountRef obrigatorio");
  store.state.payouts[payoutId] = payout;
  setTimeout(() => settlePayout(payoutId), 1000);
  return payout;
}

function settlePayout(payoutId) {
  const payout = store.state.payouts[payoutId];
  if (!payout || payout.status !== "SENT") return;
  if (store.state.failures.payout > 0) {
    store.state.failures.payout--;
    payout.status = "FAILED";
    payout.reason = "conta de destino bloqueada (falha injetada)";
  } else {
    payout.status = "CONFIRMED";
    payout.pixEndToEndId = `E${Date.now()}${randomBytes(6).toString("hex")}`.slice(0, 32);
  }
  payout.updatedAt = new Date().toISOString();
  enqueueWebhook("/webhooks/omnibus-account", `PAYOUT_${payout.status}`, payout);
  store.save();
}

function med(e2eId, body) {
  const receipt = store.state.receipts[e2eId];
  if (!receipt) throw new HttpError(404, "Pix nao encontrado");
  const kind = body.kind === "CAUTIONARY_BLOCK" ? "CAUTIONARY_BLOCK" : "MED";
  receipt.status = kind === "MED" ? "MED_REQUESTED" : "BLOCKED";
  receipt.medAt = new Date().toISOString();
  enqueueWebhook("/webhooks/omnibus-account", kind === "MED" ? "PIX_MED_REQUESTED" : "PIX_CAUTIONARY_BLOCK", {
    e2eId,
    escrowRef: receipt.escrowRef,
    amountCents: receipt.amountCents,
    conciliatedEscrow: store.state.conciliations[e2eId] ?? null,
  });
  return receipt;
}

function kyc(customerId, body) {
  const status = String(body.status ?? "");
  if (!["APPROVED", "REVOKED", "EXPIRED"].includes(status)) {
    throw new HttpError(400, "Campo invalido", "status deve ser APPROVED, REVOKED ou EXPIRED");
  }
  const event = { customerId, status, validUntil: body.validUntil ?? null, changedAt: new Date().toISOString() };
  enqueueWebhook("/webhooks/kyc", "KYC_STATUS_CHANGED", event);
  return event;
}

// ---------------------------------------------------------------- roteamento

const routes = [
  ["POST", /^\/pix\/charges$/, ["escrow-api"], (req, body) => idempotent(req, body, () => createCharge(body))],
  ["POST", /^\/conciliations$/, ["escrow-api"], (_req, body) => conciliate(body)],
  ["GET", /^\/conciliations\/signer$/, ["escrow-api", "signer-service", "lab-driver"], () => ({
    address: conciliationAccount.address,
    domainName: "SmartEscrow Conciliation",
    version: "1",
  })],
  ["POST", /^\/pix\/payouts$/, ["escrow-api"], (_req, body) => createPayout(body)],
  ["GET", /^\/pix\/payouts\/([\w%:.-]+)$/, ["escrow-api", "lab-driver"], (_req, _body, [id]) => {
    const p = store.state.payouts[id];
    if (!p) throw new HttpError(404, "Payout nao encontrado");
    return p;
  }],
  ["GET", /^\/omnibus\/balance$/, ["escrow-api", "lab-driver"], () => ({
    frozenCents: store.frozenCents(),
    asOf: new Date().toISOString(),
  })],
  ["POST", /^\/sim\/pix\/charges\/([\w-]+)\/pay$/, ["lab-driver"], (_req, _body, [id]) => payCharge(id)],
  ["POST", /^\/sim\/pix\/receipts\/(\w+)\/med$/, ["lab-driver"], (_req, body, [id]) => med(id, body)],
  ["POST", /^\/sim\/kyc\/([\w-]+)$/, ["lab-driver"], (_req, body, [id]) => kyc(id, body)],
  ["POST", /^\/sim\/failures$/, ["lab-driver"], (_req, body) => {
    store.state.failures.payout = Number.isSafeInteger(body.payout) ? body.payout : 0;
    return store.state.failures;
  }],
  ["GET", /^\/sim\/webhooks$/, ["lab-driver"], () => store.state.webhooks],
  ["GET", /^\/health$/, null, () => ({ status: "UP" })],
];

async function handle(req, res) {
  const cn = req.socket.getPeerCertificate()?.subject?.CN ?? "";
  const path = new URL(req.url, "https://bank-sim").pathname;
  const params = (match) => match.slice(1).map((p) => decodeURIComponent(p)); // payoutId = chainId:txHash:logIndex
  try {
    for (const [method, pattern, allowed, handler] of routes) {
      const match = pattern.exec(path);
      if (!match || req.method !== method) continue;
      if (allowed) requireCn(cn, ...allowed);
      const body = method === "POST" ? await readJson(req) : {};
      let result = handler(req, body, params(match));
      if (result && result.domain && result.message) {
        // Prova de conciliacao: assinatura EIP-712 com a chave do sistema de conciliacao do banco.
        const signature = await conciliationAccount.signTypedData({
          domain: result.domain,
          types: proofTypes,
          primaryType: "ConciliationProof",
          message: result.message,
        });
        result = { ...result, signer: conciliationAccount.address, signature };
      }
      store.save();
      return send(res, method === "POST" ? 201 : 200, result);
    }
    throw new HttpError(404, "Rota nao encontrada");
  } catch (e) {
    const status = e instanceof HttpError ? e.status : 500;
    if (status === 500) console.error(e);
    return send(res, status, { type: "about:blank", title: e.title ?? "Erro interno", status, detail: e.message });
  }
}

// ---------------------------------------------------------------- entrega dos webhooks (outbox com retry)

function deliver(webhook) {
  return new Promise((resolve) => {
    const url = new URL(webhook.path, WEBHOOK_BASE_URL);
    const body = JSON.stringify({ eventId: webhook.eventId, type: webhook.type, occurredAt: webhook.occurredAt, payload: webhook.payload });
    const req = https.request(
      {
        host: url.hostname,
        port: url.port || 443,
        path: url.pathname,
        method: "POST",
        ...tls,
        timeout: 5000,
        headers: {
          "Content-Type": "application/json",
          "X-Event-Id": webhook.eventId,
          "X-Timestamp": String(Math.floor(Date.now() / 1000)),
        },
      },
      (res) => {
        res.resume();
        resolve(res.statusCode >= 200 && res.statusCode < 300);
      },
    );
    req.on("timeout", () => req.destroy());
    req.on("error", () => resolve(false));
    req.end(body);
  });
}

async function webhookWorker() {
  const due = store.state.webhooks.filter((w) => w.status === "PENDING" && w.nextAttemptAt <= Date.now());
  for (const w of due) {
    w.attempts++;
    if (await deliver(w)) {
      w.status = "DELIVERED";
    } else if (w.attempts >= MAX_WEBHOOK_ATTEMPTS) {
      w.status = "DEAD"; // fica visivel em /sim/webhooks; nunca descartado em silencio
    } else {
      w.nextAttemptAt = Date.now() + Math.min(60_000, 1000 * 2 ** w.attempts);
    }
  }
  if (due.length > 0) store.save();
}
setInterval(webhookWorker, 2000).unref();

https
  .createServer({ ...tls, requestCert: true, rejectUnauthorized: true, minVersion: "TLSv1.2" }, handle)
  .listen(PORT, () => {
    console.log(`bank-sim em https://0.0.0.0:${PORT} (mTLS); conciliacao assinada por ${conciliationAccount.address}`);
  });
