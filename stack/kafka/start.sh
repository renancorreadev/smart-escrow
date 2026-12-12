#!/usr/bin/env bash
# Starts Kafka with the versioned server.properties (without the image's environment-variable configurator).
set -euo pipefail
CONFIG=/setup/server.properties
CLUSTER_ID="${CLUSTER_ID:?defina CLUSTER_ID}"

# Formats the storage on the first start only (idempotent).
if [[ ! -f /var/lib/kafka/data/meta.properties ]]; then
  /opt/kafka/bin/kafka-storage.sh format --cluster-id "$CLUSTER_ID" --config "$CONFIG"
fi
exec /opt/kafka/bin/kafka-server-start.sh "$CONFIG"
