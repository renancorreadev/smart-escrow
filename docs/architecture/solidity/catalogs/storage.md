# Catálogo de storage

> Status: **PROPOSED**. Todos os contratos atualizáveis usam storage em namespace **ERC-7201** (D72, PROP-01). O id
> do namespace segue o padrão `smartescrow.storage.<Contrato>`; o slot é calculado pela fórmula do ERC-7201 na
> implementação. Storage herdado do OpenZeppelin (`Initializable`, `AccessManagedUpgradeable`, `ERC20Upgradeable`,
> `ERC721Upgradeable`, `EIP712Upgradeable`, `PausableUpgradeable`, `ReentrancyGuard`) fica nos namespaces da
> própria biblioteca, a conferir na versão fixada (OPEN-01).
>
> **Regra de upgrade:** campo novo só no fim da struct do namespace; nunca remover, reordenar nem mudar tipo.
> Verificar com a checagem de storage layout do OpenZeppelin Foundry Upgrades antes de cada upgrade.
>
> Nenhum campo guarda dado pessoal: só endereços, compromissos (HMAC) e valores (D43).

## EscrowFactory: `smartescrow.storage.EscrowFactory`

| Campo | Tipo | Unidade | Inicial | Escrito por | Lido por | Sensibilidade |
| --- | --- | --- | --- | --- | --- | --- |
| `beacon` | `address` | — | `initialize` | `initialize` | `createEscrow`, `predictEscrowAddress` | público |
| `feeBps` | `uint16` | bps | 100 (D65) | `initialize`, `setFeeBps` | `createEscrow` (snapshot, D64) | público |
| `deliveryAssets` | `mapping(address => AssetStandard)` | — | vazio | `setDeliveryAssetAllowed` | `createEscrow` | público |
| `isEscrow` | `mapping(address => bool)` | — | vazio | `createEscrow` | `isEscrow` (NFT, BRL, indexer) | público |
| `voucherStatus` | `mapping(bytes32 => VoucherStatus)` (`Unused`, `Used`, `Revoked`) | — | `Unused` | `createEscrow`, `revokeVoucher` | `createEscrow`, `voucherStatus` | público |
| `paused` (via `PausableUpgradeable`) | `bool` | — | `false` | `pause`, `unpause` | todos os contratos (D68) | público |
| `pausedAt` | `uint64` | segundos | 0 | `pause` | `totalPausedDuration()` | público |
| `accumulatedPause` | `uint64` | segundos | 0 | `unpause` (soma `now - pausedAt`) | `totalPausedDuration()` (D94) | público |

`totalPausedDuration()` (view, proposta) = `accumulatedPause` + (`paused ? now - pausedAt : 0`).

Endereços fixos (`receivableNft`, `identityRegistry`, `brlToken`) são **imutáveis na implementação** da factory
(PROP-22): leitura sem SLOAD, e trocá-los só é possível por upgrade com timelock.

## Escrow: `smartescrow.storage.Escrow` (uma instância por negociação)

| Campo | Tipo | Unidade | Inicial | Escrito por | Lido por | Sensibilidade |
| --- | --- | --- | --- | --- | --- | --- |
| `escrowId` | `bytes32` | — | voucher | `initialize` | eventos, NFT | público |
| `buyer`, `seller` | `address` | — | voucher | `initialize` | guardas de chamador | público |
| `arbiter` | `address` | — | voucher | `initialize`, `reassignArbiter` | `resolveDispute` | público |
| `termsCommitment` | `bytes32` | HMAC | voucher | `initialize` | eventos | público (compromisso, D43) |
| `payment` | `Counterpart` | BRL, 6 casas | voucher | `initialize`, `fundPayment` | `settle`, `refund` | público |
| `delivery` | `Counterpart` | token ou tokenId | voucher | `initialize`, `depositDelivery`, `attest` | `settle`, `refund` | público |
| `deadline` | `uint64` | segundos (timestamp) | voucher | `initialize` | guardas de tempo (PROP-06) | público |
| `feeBps` | `uint16` | bps | factory (snapshot, D64) | `initialize` | `settle` | público |
| `state` | `State` | — | `Active` | todas as transições | todas as guardas | público |
| `heldNetAmount` | `uint256` | BRL, 6 casas | 0 | `settle` (retenção) | `releaseHeldPayment` | público |
| `disputeOpenedAt` | `uint64` | segundos | 0 | `openDispute` | `resolveDispute`, `refund` | público |
| `pauseAtDisputeOpen` | `uint64` | segundos | 0 | `openDispute` (fotografa `factory.totalPausedDuration()`) | `arbitrationEndsAt()` (D94) | público |
| `disputeOpenedBy` | `address` | — | 0 | `openDispute` | eventos | público |
| `disputeReasonCommitment` | `bytes32` | HMAC | 0 | `openDispute` | eventos | público |
| `deliveryReturnPending` | `bool` | — | `false` | `_refund` (`true`), `withdrawReturnedDelivery` (`false`) | `withdrawReturnedDelivery` (D99) | público |

`arbitrationEndsAt()` (view, proposta) = `disputeOpenedAt + ARBITRATION_PERIOD + (factory.totalPausedDuration() -
pauseAtDisputeOpen)`: o prazo de 24 dias anda só enquanto o sistema não está pausado.

Endereços fixos imutáveis na implementação do `Escrow` (PROP-22): `FACTORY`, `ACCESS_MANAGER`, `BRL_TOKEN`,
`RECEIVABLE_NFT`, `IDENTITY_REGISTRY`, `TIMELOCK`. Como ficam no bytecode da implementação, valem para todos os
proxies e só mudam com upgrade do Beacon.

## BrlToken: storage do `ERC20Upgradeable`

Nenhum campo próprio. `FACTORY` imutável na implementação.

## ReceivableNFT: `smartescrow.storage.ReceivableNFT`

| Campo | Tipo | Inicial | Escrito por | Lido por |
| --- | --- | --- | --- | --- |
| `escrowOf` | `mapping(uint256 => address)` | vazio | `mint`, `burn` | `_update` (trava e KYC), `escrowOf` |

`FACTORY` e `IDENTITY_REGISTRY` imutáveis na implementação.

## IdentityRegistry: `smartescrow.storage.IdentityRegistry`

| Campo | Tipo | Unidade | Escrito por | Lido por |
| --- | --- | --- | --- | --- |
| `validUntil` | `mapping(address => uint64)` | segundos | `setKyc`, `revokeKyc` | `isVerified` (factory, escrow, NFT) |

## AuditAnchor: `smartescrow.storage.AuditAnchor`

| Campo | Tipo | Escrito por | Lido por |
| --- | --- | --- | --- |
| `lastToSeq` | `uint64` | `anchor` | `anchor` (sequência, D73), `AuditVerifier` |
| `rootOf` | `mapping(uint64 => bytes32)` (chave = `toSeq`) | `anchor` | `AuditVerifier` |
