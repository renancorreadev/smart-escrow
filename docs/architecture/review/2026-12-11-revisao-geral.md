# Revisão geral da arquitetura: 2026-12-11

> Escopo: todos os artefatos de `docs/architecture/` (C4, sequências, estados, C4 Code, threat model, invariantes,
> ADRs 0001–0008, modelo de dados, tópicos do Kafka e as decisões D1–D58). Método: cruzar cada decisão com os
> diagramas, as ameaças, as invariantes e o modelo de dados, procurando contradição, lacuna ou elemento sem dono.
> Nada foi implementado, então a revisão é de **coerência do desenho**, não de código.

## Achados corrigidos nesta revisão

| # | Severidade | Achado | Onde | Correção |
| --- | --- | --- | --- | --- |
| R-01 | Alta | O signer "alertava o SOC via `audit.events`", mas não tem acesso ao Kafka nem à API: era uma seta inexistente no C4 | `uml/sequence/02-atestacao-com-alcada.mmd`, `uml/state/atestacao.mmd` | o signer grava a recusa em `signing_log` e expõe métrica (alerta no Prometheus); o tx-manager grava `REJECTED` + `SigningRefused` no próprio outbox |
| R-02 | Alta | tx-manager e event-indexer publicavam `audit.events` sem outbox; um crash entre mudar o estado e publicar perderia o evento (viola I-O7) | `data/model.dbml`, `data/kafka-topics.md` | `tx_outbox` e `indexer_outbox` na mesma transação; invariante I-O12 |
| R-03 | Média | O threat model não cobria o sistema de KYC nem a base do signer, que entraram depois | `security/threat-model.md` | DFD atualizado; T37 (KYC forjado) e T38 (passkey falsa gravada direto no banco) |
| R-04 | Média | Rotas dos webhooks (bolsão, evidência, KYC) não estavam no catálogo | `README.md` | `POST /webhooks/omnibus-account`, `/webhooks/delivery-evidence` e `/webhooks/kyc` |
| R-05 | Baixa | O fluxo do tx-manager não citava a checagem de papel × tópico da D57 | `uml/class/tx-manager-code.md` | passo 3 atualizado; invariante I-O11 |
| R-06 | Baixa | O C3 da escrow-api não recebia o webhook de KYC | `c4/workspace.dsl` | relação do sistema de KYC com o `WebhookController` |
| R-07 | Baixa | Contagens desatualizadas (ameaças e invariantes) | `README.md` | 38 ameaças; 12 invariantes off-chain |

## Achados que dependiam de decisão

Decididos em 2026-12-11: R-08 → **D59**, R-09 → **D60** (trava de 3 dias), R-10 → **D61**.

| # | Severidade | Achado | Proposta |
| --- | --- | --- | --- |
| R-08 | Alta | **T38 continua com risco Médio:** quem tem acesso de admin ao MongoDB grava uma passkey em `signer_passkeys` e anula a D40 | cada registro de passkey leva a **assinatura de dois membros do time de segurança**, e o signer confere essas assinaturas antes de aceitar a passkey. Assim, escrever no banco não basta: é preciso também as chaves de cadastro |
| R-09 | Média | **Risco do investidor do recebível:** se a negociação for reembolsada (prazo vencido ou decisão do árbitro), o NFT é queimado e quem comprou o recebível fica sem nada | tornar isso explícito como regra de negócio: o recebível é um direito **condicionado** à entrega; a plataforma informa o risco na cessão e, opcionalmente, trava a transferência do NFT perto do deadline |
| R-10 | Baixa | **Voucher vencido sem criação** leva a negociação a `EXPIRED` (terminal). O comprador precisaria refazer todo o fluxo, inclusive o aceite do vendedor | permitir reemitir o voucher enquanto a negociação não for criada on-chain, com o mesmo `escrowId` e um novo deadline. O CREATE2 e o uso único continuam valendo, porque se referem ao `escrowId` |

## Verificado sem achado

- Toda decisão D1–D58 aparece em pelo menos um diagrama ou documento, e as refinadas apontam para quem as refinou.
- Os estados off-chain só avançam por evento indexado depois de `CREATED` (I-O5), e as sequências respeitam isso.
- Os nomes seguem a convenção (contrapartida/`counterpart`, negociação/`Escrow`, rotas e enums em inglês).
- Toda ameaça Crítica tem controle decidido, e o risco residual de cada uma está registrado.
- As três chaves de idempotência (API, tx-manager, audit-service) estão no modelo de dados com índice único.
