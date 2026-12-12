// Smoke test: Vault (certificate login + dynamic credential) -> MongoDB (mTLS + least privilege).
// Runs in the sandbox: npm --prefix stack/tests ci && npm --prefix stack/tests run smoke:vault-mongo
import { readFileSync } from "node:fs";
import https from "node:https";
import { MongoClient } from "mongodb";

const PKI = new URL("../pki/out/", import.meta.url).pathname;
const ca = readFileSync(`${PKI}ca.crt`);
let failures = 0;

const result = (ok, msg) => {
  console.log(`${ok ? "PASS" : "FAIL"}  ${msg}`);
  if (!ok) failures++;
};

function vault(identity, method, path, body, token) {
  const payload = body ? JSON.stringify(body) : undefined;
  return new Promise((resolve, reject) => {
    const req = https.request(
      {
        host: "vault",
        port: 8210,
        path: `/v1/${path}`,
        method,
        ca,
        cert: readFileSync(`${PKI}${identity}.crt`),
        key: readFileSync(`${PKI}${identity}.pk8`),
        headers: { "Content-Type": "application/json", ...(token ? { "X-Vault-Token": token } : {}) },
      },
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

async function login(identity, role = identity) {
  const r = await vault(identity, "POST", "auth/cert/login", { name: role });
  return r.status === 200 ? r.body.auth.client_token : null;
}

// Vault creates the dynamic user in the service's own database (creation_statements), which is the authSource.
async function mongoAs(identity, creds, authSource) {
  const client = new MongoClient(
    `mongodb://${encodeURIComponent(creds.username)}:${encodeURIComponent(creds.password)}@mongo:27017/?authSource=${authSource}&replicaSet=rs0&tls=true`,
    { tlsCAFile: `${PKI}ca.crt`, tlsCertificateKeyFile: `${PKI}${identity}.pem`, serverSelectionTimeoutMS: 8000 },
  );
  await client.connect();
  return client;
}

const denied = async (fn) => {
  try {
    await fn();
    return false;
  } catch (e) {
    return e.codeName === "Unauthorized" || e.code === 13;
  }
};

// ---------------------------------------------------------------- Vault
const txToken = await login("tx-manager");
result(txToken !== null, "tx-manager entra no Vault com o proprio certificado");

const forged = await login("escrow-api", "tx-manager");
result(forged === null, "escrow-api NAO entra no Vault como tx-manager");

const other = await vault("tx-manager", "GET", "database/creds/escrow-api", null, txToken);
result(other.status === 403, "tx-manager NAO le a credencial da escrow-api");

const txCreds = await vault("tx-manager", "GET", "database/creds/tx-manager", null, txToken);
result(txCreds.status === 200 && txCreds.body.lease_duration > 0, "credencial dinamica do tx-manager com TTL");

// ---------------------------------------------------------------- MongoDB with the dynamic credential
const tx = await mongoAs("tx-manager", txCreds.body.data, "tx_manager");
await tx.db("tx_manager").collection("smoke").insertOne({ at: new Date() });
result(true, "tx-manager grava no banco tx_manager");
result(
  await denied(() => tx.db("escrow_api").collection("smoke").insertOne({ at: new Date() })),
  "tx-manager NAO grava no banco escrow_api",
);
await tx.db("tx_manager").collection("smoke").drop();
await tx.close();

// ---------------------------------------------------------------- append-only audit
const auditToken = await login("audit-service");
const auditCreds = await vault("audit-service", "GET", "database/creds/audit-service", null, auditToken);
const audit = await mongoAs("audit-service", auditCreds.body.data, "audit");
const events = audit.db("audit").collection("audit_events");
const id = `smoke-${Date.now()}`;
await events.insertOne({ _id: id, seq: -1, action: "SMOKE" });
result(true, "audit-service acrescenta evento de auditoria");
result(await denied(() => events.updateOne({ _id: id }, { $set: { action: "ADULTERADO" } })), "audit-service NAO altera evento");
result(await denied(() => events.deleteOne({ _id: id })), "audit-service NAO apaga evento");
await audit.close();

// Cleanup with the laboratory root: the test event must not stay in the audit chain.
const labEnv = Object.fromEntries(
  readFileSync(new URL("../secrets/lab.env", import.meta.url), "utf8")
    .split("\n")
    .filter((l) => l && !l.startsWith("#"))
    .map((l) => [l.slice(0, l.indexOf("=")), l.slice(l.indexOf("=") + 1)]),
);
const root = await mongoAs("mongo-admin", { username: labEnv.MONGO_ROOT_USER, password: labEnv.MONGO_ROOT_PASSWORD }, "admin");
await root.db("audit").collection("audit_events").deleteOne({ _id: id });
await root.close();

// ---------------------------------------------------------------- revogacao
for (const [identity, token, creds] of [
  ["tx-manager", txToken, txCreds],
  ["audit-service", auditToken, auditCreds],
]) {
  const r = await vault(identity, "PUT", "sys/leases/revoke", { lease_id: creds.body.lease_id }, token);
  result(r.status === 204, `${identity} revoga a propria credencial`);
}
let revokedLoginFails = false;
try {
  await (await mongoAs("tx-manager", txCreds.body.data, "tx_manager")).close();
} catch {
  revokedLoginFails = true;
}
result(revokedLoginFails, "credencial revogada nao entra mais no MongoDB");

console.log(failures === 0 ? "RESULTADO: PASS" : `RESULTADO: FAIL (${failures})`);
process.exit(failures === 0 ? 0 : 1);
