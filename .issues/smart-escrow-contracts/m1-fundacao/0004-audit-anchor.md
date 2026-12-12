---
id: contracts/audit-anchor
number: 4
title: "feat(audit): AuditAnchor"
milestone: M1
labels: [contrato]
adrs: ["0006", "0007"]
depends_on: [contracts/base]
status: todo
pr: null
---

## Objetivo

Implementar o `AuditAnchor`: guarda em sequência, sem lacunas, as raízes Merkle da trilha de auditoria (D28, D73, D104). É UUPS e segue o padrão firmado no `IdentityRegistry`.

| Função | Chamador | Pausa |
| --- | --- | --- |
| `initialize(accessManager)` | deploy | — |
| `anchor(merkleRoot, fromSeq, toSeq)` | `AUDIT_ANCHOR` | L |
| `lastToSeq()`, `rootOf(toSeq)` | qualquer (`AuditVerifier`) | — |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/audit-anchor/anchor.md`
- Invariante I-O8 e ameaça T21.

## Testes previstos (rastreabilidade)

- [ ] `test_RevertWhen_AnchorGap`
- [ ] `test_RevertWhen_AnchorRepeated`
- [ ] árvore BTT de `anchor`
- [ ] fuzz de faixas `fromSeq` e `toSeq`, sempre contíguas
- [ ] invariante: as faixas nunca se sobrepõem nem deixam lacuna

## Definição de pronto

- [ ] LLD conferido; divergência vira decisão registrada.
- [ ] Layout de storage (ERC-7201) registrado.
- [ ] NatSpec completo.
- [ ] Gates do CI verdes; cobertura ≥ 95%.
- [ ] Revisão de segurança do diff no PR.
