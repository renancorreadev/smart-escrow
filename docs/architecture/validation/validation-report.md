# Relatório de validação dos diagramas

Gerado por `docs/architecture/tooling/validate.mjs` em 2026-12-12T20:17:40.076Z. PASS = a ferramenta rodou e não achou erro
(não prova correção de negócio). NOT RUN = não rodou, com o motivo. Revisão humana continua necessária.

Resumo: 13 PASS, 0 FAIL, 1 NOT RUN.

| Arquivo | Ferramenta | Resultado | Detalhe |
| --- | --- | --- | --- |
| c4/workspace.dsl | structurizr | NOT RUN | validar com o structurizr-cli da stack (architecture-diagrams-as-code) |
| data/README.md | mermaid (bloco 1) | PASS | flowchart-v2 |
| data/model.dbml | @dbml/core | PASS | 29 tabelas |
| security/threat-model.md | mermaid (bloco 1) | PASS | flowchart-v2 |
| uml/class/tx-manager-code.mmd | mermaid | PASS | classDiagram |
| uml/sequence/01-criacao-com-voucher.mmd | mermaid | PASS | sequence |
| uml/sequence/02-atestacao-com-alcada.mmd | mermaid | PASS | sequence |
| uml/sequence/03-reconciliacao-de-nonce.mmd | mermaid | PASS | sequence |
| uml/sequence/04-deposito-e-liquidacao.mmd | mermaid | PASS | sequence |
| uml/sequence/05-disputa-e-reembolso.mmd | mermaid | PASS | sequence |
| uml/state/atestacao.mmd | mermaid | PASS | stateDiagram |
| uml/state/negociacao-off-chain.mmd | mermaid | PASS | stateDiagram |
| uml/state/negociacao-on-chain.mmd | mermaid | PASS | stateDiagram |
| uml/state/transacao.mmd | mermaid | PASS | stateDiagram |
