#!/usr/bin/env bash
# Dispara um script do Kafka em segundo plano e devolve na hora. Cada ferramenta do Kafka abre uma JVM nova e o
# `stackctl exec` corta comandos com mais de 30 s. Acompanhe com: stackctl smartescrow exec kafka cat /tmp/<nome>.log
# Uso: bash /setup/setup-detached.sh [script] (padrao: setup.sh)
set -euo pipefail
script="${1:-setup.sh}"
log="/tmp/${script%.sh}.log"
bash "/setup/$script" > "$log" 2>&1 < /dev/null &
disown
echo "rodando /setup/$script em segundo plano; log em $log"
