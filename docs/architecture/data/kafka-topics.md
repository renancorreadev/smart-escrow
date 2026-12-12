# Tópicos do Kafka

> Status: **TO-BE**. mTLS e ACL por tópico desde o laboratório (D42). Os nomes seguem a convenção do projeto: em
> inglês, no formato `<domínio>.<entidade>.<evento>`.

## Catálogo

| Tópico | Chave de partição | Produtor (ACL WRITE) | Consumidores (ACL READ) | Partições | Retenção |
| --- | --- | --- | --- | --- | --- |
| `escrow.tx.requested` | endereço do signer | escrow-api | tx-manager | 6 | 7 dias |
| `audit.anchor.requested` | endereço do signer `AUDIT_ANCHOR` | audit-service | tx-manager | 1 | 7 dias |
| `escrow.tx.result` | id da intenção | tx-manager | escrow-api, audit-service | 6 | 7 dias |
| `escrow.chain.events` | endereço do escrow | event-indexer | escrow-api | 6 | 30 dias |
| `audit.events` | — (partição única) | escrow-api, tx-manager, event-indexer | audit-service | 1 | 30 dias |
| `<tópico>.dlq` | a mesma do tópico de origem | o consumidor que falhou | SOC (leitura) e reprocessamento manual | 1 | 30 dias |

## Por que assim

- **Dois tópicos de pedido de tx.** A ACL do Kafka é por tópico, e não por partição. Com um tópico só, a escrow-api
  poderia publicar um pedido para o signer `AUDIT_ANCHOR`. Separados, a ACL garante quem pede o quê, e o tx-manager
  ainda confere que o `signer_role` da mensagem é permitido para o tópico de origem (`transaction_intents.source_topic`).
- **A chave de partição é o endereço do signer.** Todas as tx do mesmo endereço caem na mesma partição e são lidas
  por um consumidor só, em ordem (ADR 0004). Dois signers podem cair na mesma partição sem problema: a ordem de
  cada um continua preservada.
- **`audit.events` tem partição única.** A cadeia de hashes precisa de uma ordem total. O volume de auditoria cabe
  numa partição; se um dia não couber, a cadeia passa a ser por partição, com uma âncora por partição.
- **`escrow.chain.events` tem como chave o endereço do escrow.** Os eventos de uma mesma negociação chegam em ordem.

## Envelope comum

Toda mensagem usa o mesmo envelope JSON, versionado. Não há schema registry no laboratório: o schema fica no
repositório e é validado no produtor e no consumidor.

| Campo | Descrição |
| --- | --- |
| `eventId` | UUID v7; chave de deduplicação no inbox e no `audit_events` |
| `type` | ex.: `AttestationRequested`, `TxFinalized`, `CounterpartAttested` |
| `version` | versão do schema do `payload` |
| `occurredAt` | UTC |
| `correlationId` | gerado pelo servidor; atravessa API, fila, tx e evento |
| `producer` | serviço produtor; conferido contra o sujeito mTLS |
| `payload` | conteúdo do evento; nunca token, chave ou dado pessoal livre |

## Garantias de entrega

| Ponto | Garantia | Como |
| --- | --- | --- |
| API, tx-manager e event-indexer → Kafka | pelo menos uma vez | cada um com outbox na mesma transação (`outbox`, `tx_outbox`, `indexer_outbox`) + publisher com lease (D19) |
| Kafka → tx-manager | efeito exatamente uma vez | `insertIfAbsent` pela `idempotency_key` antes de confirmar o offset (I-O3, I-O4) |
| Kafka → escrow-api | efeito exatamente uma vez | inbox `(consumer, eventId)` |
| Kafka → audit-service | efeito exatamente uma vez | `_id = eventId` em `audit_events` |
| Reprocessamento | idempotente | se um outbox se perder, o estado é reconstruível da chain (receipt, checkpoint) e reprocessar republica com o mesmo `eventId` |

## Produtores idempotentes e consumidores

- Produtores com `enable.idempotence=true` e `acks=all`.
- Consumidores com commit manual do offset, sempre depois do efeito persistido.
- Uma mensagem que falha N vezes com erro não transitório vai para a DLQ, com alerta. Ela nunca é descartada em
  silêncio.
