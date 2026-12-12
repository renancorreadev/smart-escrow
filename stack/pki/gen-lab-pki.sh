#!/usr/bin/env bash
# Generates the laboratory CA, the mTLS certificates of every service and the development secrets.
# Idempotent: whatever exists is kept. Use --force to recreate everything.
# Output in stack/pki/out/ and stack/secrets/ (both outside Git). Nothing here is valid outside the laboratory (R1).
set -euo pipefail

STACK_DIR="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$STACK_DIR/pki/out"
SECRETS="$STACK_DIR/secrets"
DAYS_CA=825
DAYS_LEAF=397

if [[ "${1:-}" == "--force" ]]; then
  rm -rf "$OUT" "$SECRETS"
fi
mkdir -p "$OUT" "$SECRETS"
umask 077

# ---------------------------------------------------------------- development secrets
rand() { openssl rand -hex 24; }
if [[ ! -f "$SECRETS/lab.env" ]]; then
  cat > "$SECRETS/lab.env" <<EOF
# Gerado por stack/pki/gen-lab-pki.sh. Somente laboratorio. Nunca versionar.
MONGO_ROOT_USER=lab-root
MONGO_ROOT_PASSWORD=$(rand)
MONGO_VAULT_USER=vault-admin
MONGO_VAULT_PASSWORD=$(rand)
VAULT_DEV_ROOT_TOKEN_ID=$(rand)
KC_BOOTSTRAP_ADMIN_USERNAME=lab-admin
KC_BOOTSTRAP_ADMIN_PASSWORD=$(rand)
HSM_SO_PIN=$(rand)
HSM_USER_PIN=$(rand)
KEYSTORE_PASSWORD=$(rand)
EOF
  echo "criado  secrets/lab.env"
fi
if [[ ! -f "$SECRETS/mongo-keyfile" ]]; then
  openssl rand -base64 756 > "$SECRETS/mongo-keyfile"
  echo "criado  secrets/mongo-keyfile"
fi
# shellcheck disable=SC1091
source "$SECRETS/lab.env"

# ---------------------------------------------------------------- CA
if [[ ! -f "$OUT/ca.crt" ]]; then
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$OUT/ca.key"
  openssl req -x509 -new -key "$OUT/ca.key" -sha256 -days "$DAYS_CA" \
    -subj "/O=Smart Escrow Lab/CN=Smart Escrow Lab CA" \
    -addext "basicConstraints=critical,CA:TRUE,pathlen:0" \
    -addext "keyUsage=critical,keyCertSign,cRLSign" \
    -out "$OUT/ca.crt"
  echo "criado  pki/out/ca.crt"
fi

# ---------------------------------------------------------------- folhas
# name:usage  (server = serverAuth, client = clientAuth, both = both)
IDENTITIES=(
  mongo:both          # server and replica set member
  kafka:both          # broker (also a client of itself)
  vault:server
  keycloak:server
  bank-sim:both       # recebe chamadas e envia webhooks
  signer-service:server
  escrow-api:both     # receives bank webhooks and calls the signer, the bank, Kafka and Mongo
  tx-manager:client
  event-indexer:client
  audit-service:client
  kafka-admin:client  # topic and ACL scripts
  mongo-admin:client  # mongosh scripts
  vault-admin:client  # Vault -> MongoDB (database plugin)
  lab-driver:client   # tests: /sim endpoints of the bank simulator (pay Pix, MED, KYC)
)

leaf() {
  local name="$1" usage="$2" eku
  case "$usage" in
    server) eku="serverAuth" ;;
    client) eku="clientAuth" ;;
    both) eku="serverAuth,clientAuth" ;;
  esac
  [[ -f "$OUT/$name.crt" ]] && return 0
  openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out "$OUT/$name.key"
  openssl req -new -key "$OUT/$name.key" -subj "/O=Smart Escrow Lab/CN=$name" -out "$OUT/$name.csr"
  cat > "$OUT/$name.ext" <<EOF
basicConstraints=critical,CA:FALSE
keyUsage=critical,digitalSignature
extendedKeyUsage=$eku
subjectAltName=DNS:$name,DNS:localhost,IP:127.0.0.1
EOF
  openssl x509 -req -in "$OUT/$name.csr" -CA "$OUT/ca.crt" -CAkey "$OUT/ca.key" -CAcreateserial \
    -days "$DAYS_LEAF" -sha256 -extfile "$OUT/$name.ext" -out "$OUT/$name.crt" 2>/dev/null
  # PKCS#8 without password (Kafka PEM, Keycloak), single PEM key+certificate (MongoDB) and PKCS#12 (Java)
  openssl pkcs8 -topk8 -nocrypt -in "$OUT/$name.key" -out "$OUT/$name.pk8"
  cat "$OUT/$name.crt" "$OUT/$name.pk8" > "$OUT/$name.pem"
  openssl pkcs12 -export -name "$name" -inkey "$OUT/$name.key" -in "$OUT/$name.crt" -certfile "$OUT/ca.crt" \
    -passout "pass:$KEYSTORE_PASSWORD" -out "$OUT/$name.p12"
  rm -f "$OUT/$name.csr" "$OUT/$name.ext"
  echo "criado  pki/out/$name ($eku)"
}

for entry in "${IDENTITIES[@]}"; do
  leaf "${entry%%:*}" "${entry##*:}"
done

# Containers run as their own users (mongodb, appuser, keycloak...): world-readable inside the laboratory.
# In homolog this is replaced by Vault PKI (D121).
chmod 755 "$OUT" "$SECRETS"
chmod 644 "$OUT"/* "$SECRETS"/*
echo "PKI de laboratorio pronta em stack/pki/out"
