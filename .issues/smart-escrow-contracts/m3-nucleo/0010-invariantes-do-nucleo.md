---
id: contracts/core-invariants
number: 10
title: "test: invariantes do núcleo com handler"
milestone: M3
labels: [seguranca]
adrs: ["0008", "0009", "0016", "0018"]
depends_on: [contracts/escrow-dispute]
status: todo
pr: null
---

## Objetivo

Criar a suíte de invariantes do núcleo, com handlers no Foundry (`invariant_*`). Ela cobre `EscrowFactory`, `Escrow`, `BrlToken` e `ReceivableNFT` juntos.

| Invariantes | Ações aleatórias do handler |
| --- | --- |
| I-C1, I-C2, I-C5, I-C16 | criar, emitir BRL, depositar, atestar, liquidar, disputar, decidir, reembolsar, reverter, retirar, avançar o tempo, pausar e despausar |
| I-C17, I-C18 | as anteriores com carência curta e longa e `reversePayment` em qualquer momento |
| I-C19 | criar grupos, trocar o grupo ativo, criar negociações em grupos diferentes e fazer upgrade de um grupo |
| I-C7, I-C8 | as anteriores mais cessões do NFT entre contas com e sem KYC |
| I-C14, I-C15 | as anteriores mais tentativas de transferência de BRL |

## Referências (smart-escrow)

- `docs/architecture/solidity/catalogs/traceability.md` (seção Invariantes com handler)
- `docs/architecture/solidity/catalogs/state-transitions.md`

## Definição de pronto

- [ ] Uma `invariant_<Propriedade>` por invariante, com o ID no NatSpec.
- [ ] Ghost variables para a conservação: BRL emitido = queimado + saldo dos escrows abertos.
- [ ] Perfil `ci` com runs e depth suficientes, e perfil profundo documentado.
- [ ] Os mesmos handlers prontos para Echidna/Medusa (skill fizz), rodados ao menos uma vez.
- [ ] Gates do CI verdes.
