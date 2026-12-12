---
id: contracts/roadmap
number: 14
kind: epic
title: "Roadmap: implementação dos contratos"
labels: [epico]
adrs: ["0021", "0023"]
status: in-progress
pr: null
---

Visão geral da implementação dos contratos do Smart Escrow. O progresso por marco também aparece em [Milestones](https://github.com/renancorreadev/smart-escrow-contracts/milestones).

## Como se lê

- **Um PR por contrato:** o PR fecha a sua issue (`Closes #n`) e marca o item abaixo.
- **Ordem por dependência:** base → satélites → ativos → núcleo → deploy. O paymaster vem depois do núcleo.
- **Em cada PR:** BTT + fuzz em tudo, gates do CI verdes e revisão de segurança do diff.
- **No núcleo:** invariantes com handler e, no fim do M3, auditoria independente.
- **Versão:** cada marco fechado gera uma versão `vX.Y.Z` pelo release-please.
- **Fonte da verdade:** os arquivos em `.issues/smart-escrow-contracts/` do `smart-escrow`. Esta issue é gerada a partir deles; editar pelo site é sobrescrito no próximo sync.
