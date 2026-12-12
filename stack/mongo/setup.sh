#!/usr/bin/env bash
# Roda dentro do container mongo: stackctl smartescrow exec mongo bash /setup/setup.sh
# A conexao usa o certificado de cliente mongo-admin (mTLS) e, na primeira vez, a excecao de localhost.
set -euo pipefail
exec mongosh --quiet --tls --tlsCAFile /pki/ca.crt --tlsCertificateKeyFile /pki/mongo-admin.pem \
  "mongodb://localhost:27017/admin?directConnection=true" /setup/setup.js
