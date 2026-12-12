#!/usr/bin/env bash
# Starts a Kafka script in the background and returns at once. Every Kafka tool starts a new JVM and
# `stackctl exec` cuts commands longer than 30 s. Follow with: stackctl smartescrow exec kafka cat /tmp/<name>.log
# Uso: bash /setup/setup-detached.sh [script] (padrao: setup.sh)
set -euo pipefail
script="${1:-setup.sh}"
log="/tmp/${script%.sh}.log"
bash "/setup/$script" > "$log" 2>&1 < /dev/null &
disown
echo "rodando /setup/$script em segundo plano; log em $log"
