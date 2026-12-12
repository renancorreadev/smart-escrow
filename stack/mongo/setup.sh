#!/usr/bin/env bash
# Runs inside the mongo container: stackctl smartescrow exec mongo bash /setup/setup.sh
# The connection uses the mongo-admin client certificate (mTLS) and, the first time, the localhost exception.
set -euo pipefail
exec mongosh --quiet --tls --tlsCAFile /pki/ca.crt --tlsCertificateKeyFile /pki/mongo-admin.pem \
  "mongodb://localhost:27017/admin?directConnection=true" /setup/setup.js
