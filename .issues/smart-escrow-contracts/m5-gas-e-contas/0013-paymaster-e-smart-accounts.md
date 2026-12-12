---
id: contracts/paymaster
number: 13
title: "feat(paymaster): EscrowPaymaster e smart accounts"
milestone: M5
labels: [contrato]
adrs: ["0010", "0019"]
depends_on: [contracts/deploy-dev]
status: todo
pr: null
---

## Objetivo

Implementar o `EscrowPaymaster`: um verifying paymaster imutável, contra o EntryPoint v0.7.0 (D88, D110, PROP-30). Ele vem junto com as smart accounts das partes: Safe, módulo 4337, passkey e recuperação (D107–D109).

Fica para depois do núcleo, como foi decidido. Até lá, as partes usam EOAs de teste no dev.

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/paymaster/escrow-paymaster.md`
- `docs/architecture/solidity/smart-account-options.md`

## Definição de pronto

- [ ] Versões do Safe, dos módulos e do EntryPoint fixadas e conferidas.
- [ ] Testes de `validatePaymasterUserOp` e `postOp`, incluindo a ameaça T41 (drenagem do depósito).
- [ ] Teste de integração com o EntryPoint no Anvil.
- [ ] Revisão de segurança do diff no PR.
