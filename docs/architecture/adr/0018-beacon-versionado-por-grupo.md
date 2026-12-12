# 0018: Beacon versionado por grupo de negociações

- Status: aceito; desenho detalhado no LLD em 2026-12-12 ([`docs/lld/flows/governance/escrow-groups`](https://github.com/renancorreadev/smart-escrow-contracts/tree/main/docs/lld/flows/governance/escrow-groups)), com PROP-33,
  PROP-36 e PROP-37 aguardando aprovação
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D122; ameaça T52
- Complementa: ADR 0002 (escrow por BeaconProxy com CREATE2)

## Contexto e problema

Com um único `UpgradeableBeacon`, um upgrade com defeito atinge todas as negociações abertas ao mesmo tempo. Também
não fica explícito, para cada escrow, qual versão de regra ele segue.

## Drivers da decisão

- Limitar o impacto de um upgrade.
- Saber a versão de cada negociação.
- Manter a pausa global numa única transação (D68).

## Opções consideradas

Um beacon único (ADR 0002); um beacon por grupo com versão já no MVP; clones imutáveis por versão.

## Decisão

- A `EscrowFactory` mantém um registro de grupos. Cada grupo tem o seu `UpgradeableBeacon` e uma versão.
- Cada escrow nasce no **grupo ativo** e fica preso a ele.
- Criar grupo, trocar o grupo ativo e fazer upgrade de um grupo passam pelo Timelock de 48 h.
- A pausa global continua na factory e vale para todos os grupos.

## Consequências

- Boas: um upgrade com defeito fica restrito a um grupo; a versão de cada negociação fica rastreável; é possível
  migrar o produto para regras novas sem tocar as negociações antigas.
- Ruins / riscos aceitos:
  - mais beacons para administrar e testar;
  - o endereço CREATE2 passa a depender do beacon do grupo (D25);
  - o indexer valida o emissor por grupo;
  - correção de segurança urgente pode exigir um upgrade por grupo.
- Impacto em diagramas, testes e operação: LLD da factory (storage ERC-7201, novas funções e eventos), C2-OnChain,
  sequência 01, testes de isolamento entre grupos e runbook de upgrade.

## Links

ADR 0002, [`docs/lld/`](https://github.com/renancorreadev/smart-escrow-contracts/tree/main/docs/lld/) (a atualizar pela P28), `../security/threat-model.md` (T52).
