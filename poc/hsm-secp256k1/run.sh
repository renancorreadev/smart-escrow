#!/usr/bin/env bash
# Roda a PoC dentro do container:
#   stackctl smartescrow exec hsm-poc bash /poc/run.sh [all|reset|provision|verify|sign PAPEL MENSAGEM_SEM_ESPACOS]
# (o stackctl junta os argumentos: mensagem com espacos chega cortada)
set -euo pipefail
mode="${1:-all}"
if [[ "$mode" == "reset" ]]; then
  bash /poc/init-token.sh --reset
  mode=all
  set -- all
else
  bash /poc/init-token.sh
fi
export PKCS11_CONFIG=/var/lib/softhsm/tokens/pkcs11.cfg
run() { java -cp "/app/hsm-poc.jar:/app/lib/*" com.smartescrow.poc.HsmSecp256k1Poc "$@"; }
if [[ "$mode" == "all" ]]; then
  run provision
  run verify
else
  run "$@"
fi
