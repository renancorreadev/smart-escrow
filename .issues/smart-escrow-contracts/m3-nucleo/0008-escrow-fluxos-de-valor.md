---
id: contracts/escrow-value
number: 8
title: "feat(escrow): inicialização e fluxos de valor"
milestone: M3
labels: [contrato]
adrs: ["0002", "0008", "0009", "0016"]
depends_on: [contracts/escrow-factory]
status: todo
pr: null
---

## Objetivo

Implementar o `Escrow`, parte 1 de 2: inicialização e fluxos de valor. É a implementação atrás do beacon, com uma instância por negociação (D20, D25).

O `Escrow` concentra a custódia. Por isso fica dividido em dois PRs para a revisão de segurança ser profunda.

| Função | Chamador | Transição |
| --- | --- | --- |
| `constructor(factory)` + `_disableInitializers` | deploy | — |
| `initialize(v, feeBpsSnapshot, settlementHoldSnapshot)` | só a factory | — → `Active` |
| `fundPayment(pixRefCommitment)` | `BRL_MINTER`, atraso zero | `Active` |
| `depositDelivery()` | vendedor, entrega on-chain | `Active` |
| `attest(evidenceCommitment, declaredAmount)` | `ATTESTOR`, entrega off-chain | `Active` |
| `settle()` | `SETTLER`, partes ou detentor do NFT, depois da carência | `Ready` → `Settled` ou `PaymentHeld` |
| `releaseHeldPayment()` | qualquer | `PaymentHeld` → `Settled` |
| views, `VERSION()`, `isReceivableTransferLocked()` | qualquer | — |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/escrow/{initialize,fund-payment,deposit-delivery,attest,settle,release-held-payment}.md`
- `docs/architecture/solidity/catalogs/traceability.md` (seção Fluxos de valor)

## Testes previstos (rastreabilidade)

- [ ] Todos os testes da seção "Fluxos de valor", entre eles:
  - `testFuzz_Settle_FeeConservation`;
  - `testFuzz_RevertWhen_FeeOnTransferToken`;
  - `test_RevertWhen_SettleDuringHold`, `test_Settle_AtHoldEnd`;
  - `test_Settle_HoldsPaymentWhenHolderLacksKyc`.
- [ ] `test_RevertWhen_InitializeNotFromFactory`, `test_RevertWhen_InitializeOnImplementation`.
- [ ] Reentrância por ERC-721 e ERC-20 maliciosos sem efeito.
- [ ] Árvore BTT de cada função que muda estado.

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] Layout de storage registrado (beacon: compatível entre versões).
- [ ] NatSpec completo.
- [ ] Gates do CI verdes; cobertura ≥ 95%.
- [ ] Revisão de segurança do diff no PR.
