#!/usr/bin/env bash
# Independent inspection of the token with pkcs11-tool (OpenSC), without going through Java:
# shows the access attributes of the private keys (they must be "sensitive" and "never extractable").
set -euo pipefail
pkcs11-tool --module /usr/lib/softhsm/libsofthsm2.so --token-label smartescrow \
  --login --pin "$HSM_USER_PIN" --list-objects --type privkey 2>/dev/null \
  | grep -E "Private Key Object|label:|Access:|Usage:"
