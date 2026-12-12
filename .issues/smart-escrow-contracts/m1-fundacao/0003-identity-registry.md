---
id: contracts/identity-registry
number: 3
title: "IdentityRegistry"
milestone: M1
labels: [contrato]
adrs: ["0001", "0007", "0008", "0011"]
depends_on: [contracts/base]
status: in-progress
pr: https://github.com/renancorreadev/smart-escrow-contracts/pull/18
---

## Objetivo

Implementar o `IdentityRegistry`: o status de KYC on-chain por endereço, sem dado pessoal (D26, D43, D72). É o primeiro contrato UUPS do projeto e firma o padrão que os outros seguem:
- `AccessManaged` com `restricted`;
- `_authorizeUpgrade` só para o Timelock;
- storage ERC-7201;
- `_disableInitializers` no constructor.

| Função | Chamador | Pausa |
| --- | --- | --- |
| `initialize(accessManager, factory)` | deploy | — |
| `setKyc(account, validUntil)` | `KYC_REGISTRAR` | B |
| `revokeKyc(account)` | `KYC_REGISTRAR` | L (D91) |
| `isVerified(account)`, `validUntil(account)` | qualquer | — |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/identity-registry/identity-registry.md`
- `docs/architecture/solidity/catalogs/traceability.md` (seção Satélites)

## Testes previstos (rastreabilidade)

- [ ] `test_Kyc_ExpiresNaturally`
- [ ] `test_RevokeKyc_WorksWhilePaused`
- [ ] árvore BTT de `setKyc` e de `revokeKyc` (`.tree` + bulloak)
- [ ] fuzz de `validUntil` em torno de `block.timestamp`
- [ ] `test_RevertWhen_InitializeOnImplementation`, `test_RevertWhen_InitializeTwice`
- [ ] upgrade só pelo Timelock

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] Layout de storage (ERC-7201) registrado.
- [ ] NatSpec completo.
- [ ] Gates do CI verdes; cobertura de linhas e de branches ≥ 95% no contrato.
- [ ] Revisão de segurança do diff no PR, com teste de regressão para cada achado.
