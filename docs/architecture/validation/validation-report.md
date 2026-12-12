# Relatório de validação dos diagramas

Gerado por `docs/architecture/tooling/validate.mjs` em 2026-12-12T06:38:55.866Z. PASS = a ferramenta rodou e não achou erro
(não prova correção de negócio). NOT RUN = não rodou, com o motivo. Revisão humana continua necessária.

Resumo: 42 PASS, 0 FAIL, 1 NOT RUN.

| Arquivo | Ferramenta | Resultado | Detalhe |
| --- | --- | --- | --- |
| c4/workspace.dsl | structurizr | NOT RUN | validar com o structurizr-cli da stack (architecture-diagrams-as-code) |
| data/README.md | mermaid (bloco 1) | PASS | flowchart-v2 |
| data/model.dbml | @dbml/core | PASS | 29 tabelas |
| security/threat-model.md | mermaid (bloco 1) | PASS | flowchart-v2 |
| solidity/catalogs/call-graph.md | mermaid (bloco 1) | PASS | flowchart-v2 |
| solidity/contract-dependencies.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/audit-anchor/anchor.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/brl-token/brl-token.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/deploy/deploy.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/attest.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/deposit-delivery.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/fund-payment.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/initialize.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/open-dispute.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/reassign-arbiter.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/refund.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/release-held-payment.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/resolve-dispute.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/reverse-payment.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/settle.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow/withdraw-returned-delivery.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow-factory/create-escrow.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/escrow-factory/revoke-voucher.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/escrow-groups.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/pause.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/set-asset.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/set-fee.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/set-settlement-hold.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/unpause.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/governance/upgrade.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/identity-registry/identity-registry.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/paymaster/escrow-paymaster.mmd | mermaid | PASS | flowchart-v2 |
| solidity/flows/receivable-nft/receivable-nft.mmd | mermaid | PASS | flowchart-v2 |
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
