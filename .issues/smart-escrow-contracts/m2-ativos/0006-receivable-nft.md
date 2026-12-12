---
id: contracts/receivable-nft
number: 6
title: "feat(receivable): ReceivableNFT"
milestone: M2
labels: [contrato]
adrs: ["0008", "0009", "0016"]
depends_on: [contracts/base, contracts/identity-registry]
status: todo
pr: null
---

## Objetivo

Implementar o `ReceivableNFT`: o recebível do vendedor, com `tokenId = uint256(escrowId)`. A cessão tem três restrições:
- KYC do destino em todas as rotas (D26, D104);
- trava durante a disputa, na janela de 3 dias (D60) e na carência (PROP-38);
- bloqueio pela pausa global (D91).

As restrições ficam no `_update`, antes do callback `onERC721Received`.

| Função | Chamador | Pausa |
| --- | --- | --- |
| `initialize(accessManager, factory, identityRegistry)` | deploy | — |
| `mint(seller)` | escrow registrado | — |
| `burn()` | o escrow do token | — |
| `transferFrom` e `safeTransferFrom` (2 variantes) | detentor ou aprovado | B |
| `approve`, `setApprovalForAll` | detentor | L |
| `escrowOf(tokenId)` | qualquer | — |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/receivable-nft/receivable-nft.md`
- Invariantes I-C7 e I-C8.

## Testes previstos (rastreabilidade)

- [ ] `test_RevertWhen_ReceivableToUnverified` (cada rota e o mint)
- [ ] `testFuzz_ReceivableLockWindow`
- [ ] `test_Receivable_LockedDuringDispute`, `test_Receivable_LockedDuringHold` (com mock do escrow)
- [ ] `test_RevertWhen_ReceivableTransferWhilePaused`
- [ ] reentrância pelo `onERC721Received` sem efeito
- [ ] árvore BTT de `mint`, de `burn` e do `_update`

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] Layout de storage (ERC-7201) registrado.
- [ ] NatSpec completo.
- [ ] Gates do CI verdes; cobertura ≥ 95%.
- [ ] Revisão de segurança do diff no PR.
