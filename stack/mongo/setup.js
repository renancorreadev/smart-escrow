// Configuracao idempotente do MongoDB do laboratorio. Rodada por stack/mongo/setup.sh dentro do container.
// Cria o replica set, o usuario root, o usuario do Vault e os papeis de cada banco (D27, ADR 0014).
// Colecoes e indices sao responsabilidade das migracoes de cada servico, nao deste script.

const env = (name) => {
  const value = process.env[name];
  if (!value) throw new Error(`variavel ${name} ausente`);
  return value;
};

// ---------------------------------------------------------------- papeis customizados
// Privilegios minimos por servico. O Vault cria os usuarios dinamicos com estes papeis.
const customRoles = {
  audit: [
    {
      role: "auditAppend", // servicos: so gravam e leem a cauda da cadeia; nunca alteram nem apagam
      privileges: [{ resource: { db: "audit", collection: "" }, actions: ["find", "insert"] }],
      roles: [],
    },
    {
      role: "auditAnchorWriter", // audit-service: registra o resultado da ancoragem no lote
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
      role: "signerService", // le passkeys; so acrescenta no log e nas provas usadas; atualiza a epoca (D116)
      privileges: [
        { resource: { db: "signer", collection: "signer_passkeys" }, actions: ["find"] },
        { resource: { db: "signer", collection: "signing_log" }, actions: ["find", "insert"] },
        { resource: { db: "signer", collection: "used_conciliation_proofs" }, actions: ["find", "insert"] },
        { resource: { db: "signer", collection: "lease_epochs" }, actions: ["find", "insert", "update"] },
      ],
      roles: [],
    },
    {
      role: "passkeyEnroller", // ferramenta de cadastro do time de seguranca (D59)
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

// Espera o no virar primario antes de criar usuarios.
for (let i = 0; i < 60 && !db.hello().isWritablePrimary; i++) sleep(1000);
if (!db.hello().isWritablePrimary) throw new Error("o no nao virou primario");

// ---------------------------------------------------------------- usuario root (excecao de localhost so na 1a vez)
const admin = db.getSiblingDB("admin");
try {
  admin.createUser({ user: env("MONGO_ROOT_USER"), pwd: env("MONGO_ROOT_PASSWORD"), roles: ["root"] });
  print("usuario root criado");
} catch (e) {
  if (e.codeName !== "Unauthorized" && e.code !== 51003) throw e; // ja existe: segue autenticado
}
admin.auth(env("MONGO_ROOT_USER"), env("MONGO_ROOT_PASSWORD"));

// ---------------------------------------------------------------- usuario do Vault
// So administra usuarios: o Vault cria e revoga as credenciais dinamicas dos servicos.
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
