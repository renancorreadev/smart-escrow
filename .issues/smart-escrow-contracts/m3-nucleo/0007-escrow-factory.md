---
id: contracts/escrow-factory
number: 7
title: "feat(factory): EscrowFactory"
milestone: M3
labels: [contrato]
adrs: ["0001", "0002", "0007", "0011", "0016", "0018", "0019"]
depends_on: [contracts/base, contracts/identity-registry, contracts/brl-token, contracts/receivable-nft]
status: todo
pr: null
---

## Objetivo

Implementar a `EscrowFactory` (UUPS). Ela cuida de:
- validar o voucher EIP-712 e o aceite do vendedor por ERC-1271 (D24, D74);
- criar o `BeaconProxy` por CREATE2 e inicializá-lo na mesma transação (D25);
- os grupos de implementação, cada um com um beacon cujo dono é o Timelock (D122, PROP-36);
- a pausa global (D68);
- a taxa com teto (D69), a allowlist de ativos de entrega (D47) e a carência (D133).

Nasce pausada (D118).

## Funções

`initialize`, `createEscrow`, `revokeVoucher`, `pause`, `unpause`, `setFeeBps`, `setDeliveryAssetAllowed`, `createGroup`, `setActiveGroup`, `setSettlementHold` e as views (`predictEscrowAddress`, `isEscrow`, `groupOf`, `beaconOf`, `voucherStatus`, `hashVoucher`, `paused`, `feeBps`).

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/escrow-factory/*.md`
- `docs/architecture/solidity/flows/governance/*.md`
- `docs/architecture/solidity/catalogs/traceability.md` (seções Criação e Satélites e governança)

## Testes previstos (rastreabilidade)

- [ ] Todos os `createEscrow` C01–C16, entre eles:
  - `test_RevertWhen_FrontRunnerUsesVoucher`;
  - `test_RevertWhen_VoucherReplayedOnOtherChain`;
  - `testFuzz_CreateEscrow_AddressMatchesPredictionPerGroup`.
- [ ] Governança:
  - `test_Pause_ByPauserImmediately`, `test_Unpause_OnlyThroughTimelock`, `test_Unpause_AccumulatesPausedTime`;
  - `test_RevertWhen_FeeAboveMax`, `test_FeeChange_DoesNotAffectOpenEscrow`;
  - `test_RevertWhen_AllowBrlAsDelivery`, `test_RevertWhen_SettlementHoldOutOfBounds`.
- [ ] Grupos:
  - `test_CreateGroup_DeploysBeaconOwnedByTimelock`, `test_RevertWhen_CreateGroupWithForeignImplementation`;
  - `test_RevertWhen_SetActiveGroupUnknown`, `test_UpgradeGroup_DoesNotAffectOtherGroups`.
- [ ] Árvore BTT de cada função que muda estado.

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] Layout de storage (ERC-7201) registrado.
- [ ] Digest EIP-712 conferido contra um vetor fixo, o mesmo que o backend vai usar.
- [ ] NatSpec completo.
- [ ] Gates do CI verdes; cobertura ≥ 95%.
- [ ] Revisão de segurança do diff no PR.
