---
id: contracts/brl-token
number: 5
title: "feat(brl): BrlToken"
milestone: M2
labels: [contrato]
adrs: ["0009", "0016"]
depends_on: [contracts/base]
status: todo
pr: null
---

## Objetivo

Implementar o `BrlToken`: o token de recibo BRL, 1:1 com os reais congelados na conta bolsão (D75, D76, D80, D83). As regras:
- só um escrow registrado emite, e sempre para si mesmo;
- só o escrow queima, e só do próprio saldo;
- não há `transfer`, `transferFrom` nem `approve`, nem `ERC20Permit`.

| Função | Chamador |
| --- | --- |
| `initialize(accessManager, factory)` | deploy |
| `mint(amount)` | escrow registrado (`factory.isEscrow`) |
| `burn(amount)` | escrow registrado |
| `transfer`, `transferFrom`, `approve` | sempre revertem com `TransferDisabled()` |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/brl-token/brl-token.md`
- Invariantes I-C14 e I-C15; ameaça T39.

## Testes previstos (rastreabilidade)

- [ ] `test_RevertWhen_BrlTransfer`, `test_RevertWhen_BrlApprove`
- [ ] `test_RevertWhen_MintByNonEscrow`
- [ ] árvore BTT de `mint`, de `burn` e do `_update`
- [ ] fuzz: o `totalSupply` é sempre a soma dos saldos dos escrows
- [ ] `decimals() == 6`; `name` e `symbol` = `BRL`

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] Layout de storage (ERC-7201) registrado.
- [ ] NatSpec completo, com `@custom:security` explicando o lastro off-chain.
- [ ] Gates do CI verdes; cobertura ≥ 95%.
- [ ] Revisão de segurança do diff no PR.
