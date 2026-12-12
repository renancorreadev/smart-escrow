# LLD dos smart contracts

> Status: **DRAFT**. Design de baixo nível antes da implementação: nada aqui é código Solidity. Os fluxos são
> **prescritivos** (como cada função deve se comportar). O CFG extraído do código depois (Slither) será a evidência
> **descritiva** do que foi implementado.

## Etapas

| Etapa | Artefato | Status |
| --- | --- | --- |
| 1. Inventário e dependências | `contract-inventory.md`, `contract-dependencies.mmd` | DRAFT |
| 2. Decisões antes das funções | `decisions-open.md` | resolvidas D62–D104; abertos OPEN-01, OPEN-21, OPEN-24 (etapa de configuração) e duas PROPOSED (ver relatório de cobertura) |
| 3. Catálogos | `catalogs/`: funções, storage, constantes, eventos, erros, acesso, transições, chamadas e rastreabilidade | PROPOSED |
| 4. Fluxos por função | `flows/` (23 diagramas, 21 especificações) | PROPOSED; todos os contratos próprios cobertos, exceto `EscrowPaymaster` (OPEN-24) |
| 5. Rastreabilidade | `catalogs/traceability.md` | PROPOSED |
| 6. Cobertura e validação | `validation/coverage-report.md` | concluído em 2026-12-12: 38 PASS, 0 FAIL; ordem de implementação definida |

## Ordem planejada dos fluxos

1. Deploy, inicialização e governança básica (topologia completa, papéis, beacon, proxies).
2. `EscrowFactory.createEscrow` (voucher, CREATE2, inicialização atômica, registro).
3. Fluxos de valor no `Escrow`: `deposit`, `attest`, `settle`, `releaseHeldPayment`.
4. Caminhos excepcionais: `openDispute`, `resolveDispute`, `refund`, pausa, KYC revogado, upgrade.
5. `ReceivableNFT` (todas as rotas de transferência), `IdentityRegistry`, `AuditAnchor`.

## Como ler um fluxo

Prefixos de nó: `A` início, `M` modificador, `C` condição, `S` leitura e cálculo, `E` escrita, `I` chamada, `V`
evento, `R` revert, `Z`/`F` fim. Cores: amarelo = decisão, azul = leitura, roxo = storage, laranja = externo, verde
= evento/sucesso, vermelho = falha, cinza = modificador. O prefixo textual vale mais que a cor.

## Referências

Decisões D1–D61 e pendências: `../README.md` · ADRs: `../adr/` · estados: `../uml/state/` · sequências:
`../uml/sequence/` · invariantes: `../security/invariants.md` · ameaças: `../security/threat-model.md` · termos:
`../glossary.md`.
