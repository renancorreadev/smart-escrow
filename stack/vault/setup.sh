#!/bin/sh
# Idempotent configuration of the laboratory Vault (D27, ADR 0014). Run it after every Vault restart
# (modo dev perde o estado): stackctl smartescrow exec vault sh /setup/setup.sh
#
# - auth "cert": every service logs in with its own mTLS certificate (CN = service name)
# - database/: dynamic MongoDB credentials, one per service, with TTL and revocation
set -eu

export VAULT_ADDR=http://127.0.0.1:8200
export VAULT_TOKEN="$VAULT_DEV_ROOT_TOKEN_ID"
TTL=1h
MAX_TTL=24h

enabled() { vault "$1" list -format=json | grep -q "\"$2/\""; }

# ---------------------------------------------------------------- engines
enabled secrets database || vault secrets enable database >/dev/null
enabled auth cert || vault auth enable cert >/dev/null

# ---------------------------------------------------------------- MongoDB connection (mTLS + vault-admin user)
vault write database/config/mongo \
  plugin_name=mongodb-database-plugin \
  connection_url="mongodb://{{username}}:{{password}}@mongo:27017/admin?tls=true&replicaSet=rs0" \
  username="$MONGO_VAULT_USER" password="$MONGO_VAULT_PASSWORD" \
  tls_certificate_key=@/pki/vault-admin.pem tls_ca=@/pki/ca.crt \
  allowed_roles="*" verify_connection=true >/dev/null
echo "conexao database/config/mongo"
# In production, run database/rotate-root/mongo so that only Vault knows the password. Not in the laboratory:
# dev mode loses its state on restart and the new password would be lost with it.

# ---------------------------------------------------------------- database roles per service
# The dynamic user is created in the service's database. Revocation must target the same database: the plugin
# default removes the user from the admin database only, and the revoked credential would keep working (smoke
# test finding).
db_role() { # role database mongo_role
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
service() { # service [database_role]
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
