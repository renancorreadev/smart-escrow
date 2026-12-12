#!/usr/bin/env bash
# Teste de fumaca das ACLs do Kafka (D57): o que deve passar passa, o que deve ser negado e negado.
# Rode em segundo plano: stackctl smartescrow exec kafka bash /setup/setup-detached.sh smoke.sh
set -uo pipefail
BIN=/opt/kafka/bin
BOOT=kafka:9093
fail=0

props() { # identidade -> arquivo de configuracao do cliente com o certificado dela
  local f="/tmp/client-$1.properties"
  cat > "$f" <<EOF
security.protocol=SSL
ssl.keystore.type=PEM
ssl.keystore.location=/pki/$1.pem
ssl.truststore.type=PEM
ssl.truststore.location=/pki/ca.crt
EOF
  echo "$f"
}

produce() { # identidade topico -> saida do produtor
  echo "{\"eventId\":\"smoke-$(date +%s%N)\",\"type\":\"Smoke\"}" | timeout 25 "$BIN/kafka-console-producer.sh" \
    --bootstrap-server "$BOOT" --producer.config "$(props "$1")" --topic "$2" \
    --producer-property max.block.ms=10000 --producer-property delivery.timeout.ms=15000 \
    --producer-property request.timeout.ms=10000 2>&1
}

consume() { # identidade topico grupo
  timeout 25 "$BIN/kafka-console-consumer.sh" --bootstrap-server "$BOOT" --consumer.config "$(props "$1")" \
    --topic "$2" --group "$3" --from-beginning --max-messages 1 --timeout-ms 15000 2>&1
}

check() { # descricao esperado(allow|deny) saida
  local denied=no
  grep -qiE "AuthorizationException|not authorized" <<<"$3" && denied=yes
  if { [[ "$2" == deny && "$denied" == yes ]] || [[ "$2" == allow && "$denied" == no ]]; }; then
    echo "PASS  $1"
  else
    echo "FAIL  $1"
    grep -iE "error|exception" <<<"$3" | head -3
    fail=1
  fi
}

check "escrow-api publica em escrow.tx.requested" allow "$(produce escrow-api escrow.tx.requested)"
check "escrow-api NAO publica em audit.anchor.requested" deny "$(produce escrow-api audit.anchor.requested)"
check "event-indexer NAO publica em escrow.tx.requested" deny "$(produce event-indexer escrow.tx.requested)"
out="$(consume tx-manager escrow.tx.requested tx-manager)"
check "tx-manager consome escrow.tx.requested" allow "$out"
grep -q '"type":"Smoke"' <<<"$out" && echo "PASS  tx-manager recebeu a mensagem" || { echo "FAIL  tx-manager nao recebeu"; fail=1; }
check "event-indexer NAO consome escrow.tx.requested" deny "$(consume event-indexer escrow.tx.requested event-indexer)"

[[ $fail -eq 0 ]] && echo "RESULTADO: PASS" || echo "RESULTADO: FAIL"
