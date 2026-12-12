# 0013: Observabilidade com OpenTelemetry, Prometheus, Loki, Tempo e Grafana

- Status: aceito
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D29; ameaças T18, T20, T40, T41; invariantes I-O13, I-O14

## Contexto e problema

Num sistema assíncrono com blockchain, a maior parte das falhas é silenciosa: uma tx presa no mempool, um nonce
divergente, um outbox que não publica, um evento indexado sem o Pix correspondente. Sem observabilidade correlacionada
(métrica, log e trace da mesma operação), o SOC só descobre o problema quando o cliente reclama.

## Drivers da decisão

- Correlacionar API, fila, transação on-chain e evento indexado numa mesma operação.
- Alertas específicos de blockchain e de pagamento.
- Nenhum dado sensível em log ou trace.
- Só componentes locais no laboratório.

## Opções consideradas

1. Prometheus + Grafana (só métricas).
2. OTel Collector + Prometheus + Loki + Tempo + Grafana.

## Decisão

Escolhida a opção 2 (D29):

- Todos os serviços enviam OTLP ao **OTel Collector**, que **remove dados sensíveis** antes de exportar.
- **Prometheus** (métricas e regras de alerta), **Loki** (logs JSON redigidos), **Tempo** (traces) e **Grafana**
  (dashboards e alertas correlacionados).
- O `correlationId` gerado pelo servidor atravessa API, Kafka, tx-manager e eventos (`../data/kafka-topics.md`).
- **Alertas mínimos:** divergência ou buraco de nonce; idade da tx pendente; recusas do signer (possível
  comprometimento); atraso do indexer; atraso do outbox; evento de desfecho sem Pix (I-O14); divergência entre
  `totalSupply` do BRL e reais congelados (I-O13); saldo do paymaster; recuperação de conta em curso; operação
  agendada no Timelock; `RoleGranted` na janela inicial (D103).

## Consequências

- Boas: cada operação é rastreável de ponta a ponta; o SOC vê os sinais de ataque descritos no threat model.
- Ruins / riscos aceitos: cinco containers a mais no laboratório; a redação no Collector é uma camada a mais, mas
  não substitui escrever logs com campos tipados desde a origem (T20).
- Impacto em diagramas, testes e operação: view `C2-Observabilidade`; testes que buscam padrões de segredo e de CPF
  nos logs de teste; dashboards e regras de alerta versionados no repositório.

## Links

View `C2-Observabilidade` em `../c4/workspace.dsl`, `../security/threat-model.md`, `../security/invariants.md`.
