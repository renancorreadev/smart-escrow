// Idempotent configuration of the laboratory MongoDB. Run by stack/mongo/setup.sh inside the container.
// Creates the replica set, the root user, the Vault user and the roles of each database (D27, ADR 0014).
// Collections and indexes belong to each service's migrations, not to this script.

const env = (name) => {
  const value = process.env[name];
  if (!value) throw new Error(`variavel ${name} ausente`);
  return value;
};

// ---------------------------------------------------------------- papeis customizados
// Least privilege per service. Vault creates the dynamic users with these roles.
const customRoles = {
  audit: [
    {
      role: "auditAppend", // services: only append and read the chain tail; never update or delete
      privileges: [{ resource: { db: "audit", collection: "" }, actions: ["find", "insert"] }],
      roles: [],
    },
    {
      role: "auditAnchorWriter", // audit-service: records the anchoring result on the batch
      privileges: [
        { resource: { db: "audit", collection: "audit_events" }, actions: ["find", "insert"] },
        { resource: { db: "audit", collection: "audit_anchors" }, actions: ["find", "insert", "update"] },
      ],
      roles: [],
    },
    {
      role: "auditReader", // SOC
      privileges: [{ resource: { db: "audit", collection: "" }, actions: ["find"] }],
      roles: [],
    },
  ],
  signer: [
    {
      role: "signerService", // reads passkeys; append-only on the log and on used proofs; updates the epoch (D116)
      privileges: [
        { resource: { db: "signer", collection: "signer_passkeys" }, actions: ["find"] },
        { resource: { db: "signer", collection: "signing_log" }, actions: ["find", "insert"] },
        { resource: { db: "signer", collection: "used_conciliation_proofs" }, actions: ["find", "insert"] },
        { resource: { db: "signer", collection: "lease_epochs" }, actions: ["find", "insert", "update"] },
      ],
      roles: [],
    },
    {
      role: "passkeyEnroller", // enrollment tool of the security team (D59)
      privileges: [{ resource: { db: "signer", collection: "signer_passkeys" }, actions: ["find", "insert", "update"] }],
      roles: [],
    },
  ],
};

// ---------------------------------------------------------------- replica set
let initiated = true;
try {
  rs.status();
} catch (e) {
  if (e.codeName === "NotYetInitialized") initiated = false;
  else if (e.codeName !== "Unauthorized") throw e;
}
if (!initiated) {
  rs.initiate({ _id: "rs0", members: [{ _id: 0, host: "mongo:27017" }] });
  print("replica set rs0 iniciado");
}

// Waits for the node to become primary before creating users.
for (let i = 0; i < 60 && !db.hello().isWritablePrimary; i++) sleep(1000);
if (!db.hello().isWritablePrimary) throw new Error("o no nao virou primario");

// ---------------------------------------------------------------- root user (localhost exception on the 1st run only)
const admin = db.getSiblingDB("admin");
try {
  admin.createUser({ user: env("MONGO_ROOT_USER"), pwd: env("MONGO_ROOT_PASSWORD"), roles: ["root"] });
  print("usuario root criado");
} catch (e) {
  if (e.codeName !== "Unauthorized" && e.code !== 51003) throw e; // already exists: continue authenticated
}
admin.auth(env("MONGO_ROOT_USER"), env("MONGO_ROOT_PASSWORD"));

// ---------------------------------------------------------------- Vault user
// Only administers users: Vault creates and revokes the services' dynamic credentials.
const vaultUser = env("MONGO_VAULT_USER");
if (admin.getUser(vaultUser) === null) {
  admin.createUser({ user: vaultUser, pwd: env("MONGO_VAULT_PASSWORD"), roles: ["userAdminAnyDatabase"] });
  print("usuario do Vault criado");
} else {
  admin.updateUser(vaultUser, { pwd: env("MONGO_VAULT_PASSWORD"), roles: ["userAdminAnyDatabase"] });
}

// ---------------------------------------------------------------- papeis
for (const [dbName, roles] of Object.entries(customRoles)) {
  const target = db.getSiblingDB(dbName);
  for (const r of roles) {
    if (target.getRole(r.role) === null) {
      target.createRole(r);
      print(`papel ${dbName}.${r.role} criado`);
    } else {
      target.updateRole(r.role, { privileges: r.privileges, roles: r.roles });
    }
  }
}

print("MongoDB configurado");
