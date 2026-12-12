#!/usr/bin/env bash
# Kafka topics and ACLs, as in docs/architecture/data/kafka-topics.md (D42, D57). Idempotent.
# Runs inside the container: stackctl smartescrow exec kafka bash /setup/setup.sh
set -euo pipefail

BIN=/opt/kafka/bin
BOOT=kafka:9093
CFG=/setup/admin.properties
DAY=86400000

topic() { # nome particoes retencao_ms
  "$BIN/kafka-topics.sh" --bootstrap-server "$BOOT" --command-config "$CFG" --create --if-not-exists \
    --topic "$1" --partitions "$2" --replication-factor 1 \
    --config retention.ms="$3" --config min.insync.replicas=1 >/dev/null
  echo "topico  $1 ($2 particoes)"
}

# In Kafka 4.x, adding an ACL that already exists exits with an error: that is the only tolerated case (idempotency).
add_acl() { # resource arguments
  local out
  if ! out=$("$BIN/kafka-acls.sh" --bootstrap-server "$BOOT" --command-config "$CFG" --add --force "$@" 2>&1); then
    if ! grep -q "already exists" <<<"$out"; then
      echo "$out" | head -5
      exit 1
    fi
  fi
}

acl() { # principal operacao topico
  add_acl --allow-principal "User:$1" --operation "$2" --topic "$3"
  echo "acl     $1 $2 $3"
}

group() { # principal grupo
  add_acl --allow-principal "User:$1" --operation Read --group "$2"
  echo "acl     $1 Read grupo $2"
}

# ---------------------------------------------------------------- topicos
topic escrow.tx.requested 6 $((7 * DAY))
topic audit.anchor.requested 1 $((7 * DAY))
topic escrow.tx.result 6 $((7 * DAY))
topic escrow.chain.events 6 $((30 * DAY))
topic audit.events 1 $((30 * DAY))
for t in escrow.tx.requested audit.anchor.requested escrow.tx.result escrow.chain.events audit.events; do
  topic "$t.dlq" 1 $((30 * DAY))
done

# ---------------------------------------------------------------- ACLs (principal = mTLS certificate CN)
# Two tx request topics: only the escrow-api requests on escrow.tx.requested and only the audit-service requests anchoring.
acl escrow-api Write escrow.tx.requested
acl escrow-api Write audit.events
acl escrow-api Read escrow.tx.result
acl escrow-api Read escrow.chain.events
acl escrow-api Write escrow.tx.result.dlq
acl escrow-api Write escrow.chain.events.dlq
group escrow-api escrow-api

acl tx-manager Read escrow.tx.requested
acl tx-manager Read audit.anchor.requested
acl tx-manager Write escrow.tx.result
acl tx-manager Write audit.events
acl tx-manager Write escrow.tx.requested.dlq
acl tx-manager Write audit.anchor.requested.dlq
group tx-manager tx-manager

acl event-indexer Write escrow.chain.events
acl event-indexer Write audit.events

acl audit-service Write audit.anchor.requested
acl audit-service Read escrow.tx.result
acl audit-service Read audit.events
acl audit-service Write escrow.tx.result.dlq
acl audit-service Write audit.events.dlq
group audit-service audit-service

echo "Kafka configurado"
