#!/usr/bin/env bash
# Gera a CA de laboratorio, os certificados mTLS de cada servico e os segredos de desenvolvimento.
# Idempotente: o que ja existe e mantido. Use --force para recriar tudo.
# Saida em stack/pki/out/ e stack/secrets/ (ambos fora do Git). Nada daqui vale fora do laboratorio (R1).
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

# ---------------------------------------------------------------- segredos de desenvolvimento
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
# nome:uso  (server = serverAuth, client = clientAuth, both = os dois)
IDENTITIES=(
  mongo:both          # servidor e membro do replica set
  kafka:both          # broker (tambem cliente de si mesmo)
  vault:server
  keycloak:server
  bank-sim:both       # recebe chamadas e envia webhooks
  signer-service:server
  escrow-api:both     # recebe webhooks do banco e chama signer, banco, Kafka, Mongo
  tx-manager:client
  event-indexer:client
  audit-service:client
  kafka-admin:client  # scripts de topicos e ACLs
  mongo-admin:client  # scripts do mongosh
  vault-admin:client  # Vault -> MongoDB (plugin de banco)
  lab-driver:client   # testes: endpoints /sim do simulador do banco (pagar Pix, MED, KYC)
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
  # PKCS#8 sem senha (Kafka PEM, Keycloak), PEM unico chave+certificado (MongoDB) e PKCS#12 (Java)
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

# Os containers rodam com usuarios proprios (mongodb, appuser, keycloak...): leitura para todos dentro do
# laboratorio. Em homologacao isso e substituido pelo Vault PKI (D121).
chmod 755 "$OUT" "$SECRETS"
chmod 644 "$OUT"/* "$SECRETS"/*
echo "PKI de laboratorio pronta em stack/pki/out"
