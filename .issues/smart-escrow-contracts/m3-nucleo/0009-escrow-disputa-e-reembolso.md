---
id: contracts/escrow-dispute
number: 9
title: "feat(escrow): disputa, reversão e reembolso"
milestone: M3
labels: [contrato]
adrs: ["0007", "0008", "0016"]
depends_on: [contracts/escrow-value]
status: todo
pr: null
---

## Objetivo

Implementar o `Escrow`, parte 2 de 2: disputa, reversão e reembolso.

| Função | Chamador | Transição | Pausa |
| --- | --- | --- | --- |
| `openDispute(reasonCommitment)` | comprador ou vendedor | `Active`, `Ready` → `Disputed` | B |
| `resolveDispute(outcome)` | árbitro com `ARBITER` | `Disputed` | B |
| `reassignArbiter(newArbiter)` | Timelock | `Disputed` | L |
| `reversePayment(reversalCommitment)` | `PAYMENT_REVERSER`, MED (D135) | abertos com pagamento → `Refunded` | B |
| `refund()` | qualquer | `Active` após o deadline; `Disputed` após 24 dias | **L** (D55) |
| `withdrawReturnedDelivery()` | vendedor | `Refunded` com devolução pendente | **L** (D99) |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/escrow/{open-dispute,resolve-dispute,reassign-arbiter,reverse-payment,refund,withdraw-returned-delivery}.md`
- `docs/architecture/solidity/catalogs/traceability.md` (seção Disputa e reembolso)

## Testes previstos (rastreabilidade)

- [ ] Todos os testes da seção "Disputa e reembolso", entre eles:
  - `test_ReversePayment_FromEachOpenState`;
  - `test_Refund_WorksWhilePaused`;
  - `test_Refund_SucceedsWhenDeliveryTokenBlocksSeller`;
  - `test_ArbitrationDeadline_ExtendedByPause`;
  - `test_ReassignArbiter_DoesNotResetDeadline`.
- [ ] Árvore BTT de cada função que muda estado.

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] NatSpec completo.
- [ ] Gates do CI verdes; cobertura ≥ 95%.
- [ ] Revisão de segurança do diff no PR.
