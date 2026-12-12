#!/usr/bin/env bash
# Inspecao independente do token com o pkcs11-tool (OpenSC), sem passar pelo Java:
# mostra os atributos de acesso das chaves privadas (devem ser "sensitive" e "never extractable").
set -euo pipefail
pkcs11-tool --module /usr/lib/softhsm/libsofthsm2.so --token-label smartescrow \
  --login --pin "$HSM_USER_PIN" --list-objects --type privkey 2>/dev/null \
  | grep -E "Private Key Object|label:|Access:|Usage:"
