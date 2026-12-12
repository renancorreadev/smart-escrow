#!/usr/bin/env bash
# Sobe o Kafka com o server.properties versionado (sem o configurador por variaveis da imagem).
set -euo pipefail
CONFIG=/setup/server.properties
CLUSTER_ID="${CLUSTER_ID:?defina CLUSTER_ID}"

# Formata o storage so na primeira subida (idempotente).
if [[ ! -f /var/lib/kafka/data/meta.properties ]]; then
  /opt/kafka/bin/kafka-storage.sh format --cluster-id "$CLUSTER_ID" --config "$CONFIG"
fi
exec /opt/kafka/bin/kafka-server-start.sh "$CONFIG"
