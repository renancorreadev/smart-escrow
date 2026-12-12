# 0002: Um contrato por negociação, criado como BeaconProxy por CREATE2

- Status: aceito; **complementado** em 2026-12-12: além de factory, NFT e registry, também `BrlToken` (D82) e
  `AuditAnchor` (D73) são UUPS; o `EscrowPaymaster` é imutável (D111); storage em ERC-7201 e endereços fixos
  imutáveis na implementação (D72, D92); endereços do deploy previstos pelo nonce (D93). **Complementado pelo 0018**:
  um beacon por grupo de negociações, com versão (D122)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D8, D20, D21, D23, D25; ameaças T25, T32

## Contexto e problema

Cada negociação deve ter os fundos isolados, mas os contratos precisam ser atualizáveis para corrigir bugs sem
migrar negociações abertas. Além disso, o signer e o indexer precisam reconhecer um contrato de negociação legítimo
sem confiar no RPC nem em outro serviço.

## Drivers da decisão

- Isolamento de fundos por negociação.
- Upgrade único, sob governança com atraso.
- Endereço verificável offline.

## Opções consideradas

1. Um `EscrowManager` único (UUPS) guardando todas as negociações.
2. Factory + clone EIP-1167 por negociação.
3. Factory + `BeaconProxy` por negociação, com `UpgradeableBeacon` dono do Timelock.

## Decisão

Escolhida a opção 3, com **CREATE2** (`salt = escrowId`). O BeaconProxy é criado sem dados de inicialização, para
que o hash do código seja constante, e o `initialize` é chamado pela factory na mesma transação. Factory,
ReceivableNFT e IdentityRegistry são UUPS sob o mesmo Timelock.

## Consequências

- Boas: fundos isolados; um upgrade no Beacon vale para todas as negociações; o endereço de qualquer negociação é
  calculável a partir de factory + `escrowId`, então o signer e o indexer o conferem offline.
- Ruins / riscos aceitos: um upgrade defeituoso no Beacon afeta todas as negociações (mitigado por Safe 2/3 +
  timelock + checagem de storage layout); o deploy de cada negociação custa mais gás que um clone; o inicializador
  precisa de proteção explícita.
- Impacto em diagramas, testes e operação: invariantes I-C4 a I-C9; teste de `initialize` externo revertendo;
  checagem de storage layout no CI.

## Links

View `C2-OnChain` em `../c4/workspace.dsl`, `../uml/state/negociacao-on-chain.mmd`, ADR 0001 e ADR 0007.
