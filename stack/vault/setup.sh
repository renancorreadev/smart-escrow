#!/bin/sh
# Configuracao idempotente do Vault do laboratorio (D27, ADR 0014). Rode depois de cada restart do Vault
# (modo dev perde o estado): stackctl smartescrow exec vault sh /setup/setup.sh
#
# - auth "cert": cada servico entra com o proprio certificado mTLS (CN = nome do servico)
# - database/: credenciais dinamicas do MongoDB, uma por servico, com TTL e revogacao
set -eu

export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN="$VAULT_DEV_ROOT_TOKEN_ID"
TTL=1h
MAX_TTL=24h

enabled() { vault "$1" list -format=json | grep -q "\"$2/\""; }

# ---------------------------------------------------------------- engines
enabled secrets database || vault secrets enable database >/dev/null
enabled auth cert || vault auth enable cert >/dev/null

# ---------------------------------------------------------------- conexao com o MongoDB (mTLS + usuario vault-admin)
vault write database/config/mongo \
  plugin_name=mongodb-database-plugin \
  connection_url="mongodb://{{username}}:{{password}}@mongo:27017/admin?tls=true&replicaSet=rs0" \
  username="$MONGO_VAULT_USER" password="$MONGO_VAULT_PASSWORD" \
  tls_certificate_key=@/pki/vault-admin.pem tls_ca=@/pki/ca.crt \
  allowed_roles="*" verify_connection=true >/dev/null
echo "conexao database/config/mongo"
# Em producao, rodar database/rotate-root/mongo para que so o Vault conheca a senha. No laboratorio nao:
# o modo dev perde o estado no restart e a senha nova se perderia junto.

# ---------------------------------------------------------------- papeis de banco por servico
# O usuario dinamico nasce no banco do servico. A revogacao precisa apontar o mesmo banco: o padrao do plugin
# remove o usuario so do banco admin, e a credencial revogada continuaria valendo (achado do teste de fumaca).
db_role() { # papel banco papel_mongo
  vault write "database/roles/$1" db_name=mongo \
    creation_statements="{\"db\":\"$2\",\"roles\":[{\"role\":\"$3\",\"db\":\"$2\"}]}" \
    revocation_statements="{\"db\":\"$2\"}" \
    default_ttl="$TTL" max_ttl="$MAX_TTL" >/dev/null
  echo "papel   database/roles/$1 -> $2.$3"
}
db_role escrow-api escrow_api readWrite
db_role tx-manager tx_manager readWrite
db_role event-indexer event_indexer readWrite
db_role audit-service audit auditAnchorWriter
db_role signer-service signer signerService
db_role soc-reader audit auditReader
db_role passkey-enroller signer passkeyEnroller

# ---------------------------------------------------------------- politicas e login por certificado
service() { # servico [papel_de_banco]
  name="$1"
  role="${2:-$1}"
  vault policy write "$name" - >/dev/null <<EOF
path "database/creds/$role" { capabilities = ["read"] }
path "sys/leases/renew"     { capabilities = ["update"] }
path "sys/leases/revoke"    { capabilities = ["update"] }
EOF
  vault write "auth/cert/certs/$name" display_name="$name" policies="$name" \
    certificate=@/pki/ca.crt allowed_common_names="$name" token_ttl="$TTL" token_max_ttl="$MAX_TTL" >/dev/null
  echo "login   auth/cert/certs/$name (CN=$name)"
}
service escrow-api
service tx-manager
service event-indexer
service audit-service
service signer-service

echo "Vault configurado"
