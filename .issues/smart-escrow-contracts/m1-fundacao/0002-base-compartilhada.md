---
id: contracts/base
number: 2
title: "feat: base compartilhada (tipos, erros, eventos, papéis, interfaces)"
milestone: M1
labels: [contrato]
adrs: ["0001", "0002", "0007", "0008", "0011", "0022"]
depends_on: []
status: in-progress
pr: https://github.com/renancorreadev/smart-escrow-contracts/pull/16
---

## Objetivo

Criar a base que todos os contratos usam, sem lógica de negócio. Nada aqui custodia valor.

- **Tipos compartilhados:** `State`, `CounterpartKind`, `AssetStandard`, `Outcome`, `RefundReason`, `Counterpart` e `Voucher` (catálogo de funções).
- **Erros customizados e eventos:** catálogos `errors.md` e `events.md`.
- **IDs dos papéis do `AccessManager` e constantes:** catálogos `access-control.md` e `constants.md`.
- **Interfaces:** `IEscrow`, `IEscrowFactory`, `IBrlToken`, `IReceivableNFT`, `IIdentityRegistry` e `IAuditAnchor`.
- **Mocks de teste:** factory com `isEscrow` e `paused`, para os satélites serem testados antes do núcleo.
- **Base de testes:** `BaseTest` com contas, `AccessManager` e helpers de tempo.

## Referências (smart-escrow)

- `docs/architecture/solidity/catalogs/functions.md`
- `docs/architecture/solidity/catalogs/{errors,events,constants,access-control}.md`

## Definição de pronto

- [ ] Nomes, tipos e seletores conferidos contra os catálogos; divergência vira decisão registrada.
- [ ] Teste que fixa os IDs dos papéis e as constantes, porque mudar qualquer um quebra o backend.
- [ ] NatSpec nas interfaces (`@notice`, `@param`, `@return`, `@custom:security` quando couber).
- [ ] Gates do CI verdes: fmt, lint, build, test, coverage e slither.
- [ ] Revisão de segurança do diff no PR.
