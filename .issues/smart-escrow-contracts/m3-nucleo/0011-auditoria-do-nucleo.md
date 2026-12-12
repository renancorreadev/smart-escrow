---
id: contracts/core-audit
number: 11
title: "auditoria independente do núcleo (M1–M3)"
milestone: M3
labels: [seguranca]
adrs: ["0017"]
depends_on: [contracts/core-invariants]
status: todo
pr: null
---

## Objetivo

Fazer a revisão de segurança independente do núcleo (M1 a M3), numa etapa separada da implementação. Ela fecha o marco M3.

## Escopo

`IdentityRegistry`, `AuditAnchor`, `BrlToken`, `ReceivableNFT`, `EscrowFactory` e `Escrow`, no commit da tag que fecha o M3.

## Método

- [ ] Contexto antes de procurar bugs: suposições e garantias de cada função (audit-context-building).
- [ ] Pontos de entrada que mudam estado, por nível de acesso (entry-point-analyzer).
- [ ] Varredura em várias passadas (solidity-auditor) e checklist SCSVS (solidity-security).
- [ ] Análise de unidades e escala: BRL com 6 casas, bps e `CENT` (dimensional-analysis).
- [ ] Conferência da especificação: LLD × código (spec-to-code-compliance).
- [ ] Cada achado passa por verificação de falso positivo (fp-check).
- [ ] Variantes de cada achado confirmado (variant-analysis).
- [ ] Testes de mutação no núcleo: mutantes sobreviventes viram testes (mutation-testing).

## Saída

- [ ] Relatório em `docs/security/audit-m3.md` (no smart-escrow), com severidade, localização, impacto, evidência e correção.
- [ ] Cada achado corrigido com teste de regressão, num PR próprio.
- [ ] Gates verdes de novo depois das correções.
