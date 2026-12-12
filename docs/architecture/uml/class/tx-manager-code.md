# C4 Code: tx-manager (TO-BE)

Diagrama: [`tx-manager-code.mmd`](tx-manager-code.mmd). Componentes: view `C3-TxManager` em `../../c4/workspace.dsl`.

## Fluxo do `SubmitTransactionUseCase`

| Passo | Estado depois | Garantia |
| --- | --- | --- |
| 1. `insertIfAbsent` pela `idempotencyKey` | `RECEIVED` | mesma chave com outro `payloadHash` é rejeitada; mesma chave e mesmo payload devolve a intenção existente |
| 2. Commit do offset Kafka | — | só depois do passo 1; uma reentrega cai no passo 1 e não duplica |
| 3. Validar destino e função contra o `ChainRegistry`, e o papel do signer contra o tópico de origem (D57) | `VALIDATED` ou `REJECTED` | endereço e ABI nunca vêm da mensagem sem conferência; `escrow.tx.requested` não pede `AUDIT_ANCHOR`, e `audit.anchor.requested` só pede `AUDIT_ANCHOR` |
| 4. `simulate` + `estimateGas` | `SIMULATED` ou `REJECTED` | revert detectado sem gastar gás e **sem consumir nonce** |
| 5. `reserveNext` (ou `findLeaseOf`, se já existir lease da intenção) | — | o nonce é amarrado à intenção; um retry reaproveita o mesmo nonce |
| 6. `sign` no signer-service | `SIGNED` | os bytes assinados e o hash são gravados **antes** do envio |
| 7. `sendRaw` | `SUBMITTED`/`PENDING` ou `UNKNOWN_SUBMISSION` | timeout no envio não reassina: a reconciliação reenvia os mesmos bytes |
| 8. `publish` | — | resultado com chave = id da intenção; o consumidor deduplica |

Toda mudança de estado usa `compareAndSet` com `version` (lock otimista) e passa por `TxStateMachine.requireAllowed`.
Uma transição inválida é erro de programação e não é tratada como falha de rede.

## Regras de nonce

- **Escritor único por signer:** a partição Kafka tem como chave o endereço do signer, e só um consumidor por grupo
  lê cada partição. O lease no MongoDB é a segunda barreira, para os casos de rebalance e de duas réplicas.
- **Unicidade:** índice único `(chainId, signer, nonce)` na coleção de leases. Dois leases com o mesmo nonce são
  impossíveis.
- **Sem buraco:** um nonce reservado só é liberado se a intenção falhar **antes** de assinar. Depois de assinada, a
  transação com aquele nonce precisa ser minerada, substituída ou cancelada (D49).
- **Substituição:** é feita com o mesmo nonce e fee maior (`GasPolicy.bumpPercentMin` ≥ 10%). Cada tentativa vira um
  `TxAttempt` com `replacesTxHash`. Quando uma delas minera, a **intenção** vai para `MINED_SUCCESS` ou
  `MINED_REVERTED`, e as outras **tentativas** ficam `REPLACED`.
- **Cancelamento (D49):** uma intenção cancelada antes de minerar ocupa o nonce com uma tx de valor 0 para o
  próprio signer. Estados: `CANCEL_REQUESTED` → `CANCELLED`, ou `MINED_SUCCESS` se a original minerar antes.
- **Ressincronização:** na partida e periodicamente, `resyncFrom(pendingNonce)` compara o próximo nonce local
  com `eth_getTransactionCount(pending)`. Se houver divergência, os envios daquele signer param até a reconciliação.

## Casos de falha cobertos

| Falha | Comportamento |
| --- | --- |
| Crash entre reservar o nonce e assinar | o retry acha o lease da intenção (`findLeaseOf`) e usa o mesmo nonce |
| Crash entre assinar e enviar | a reconciliação reenvia os bytes gravados (mesmo hash) |
| Timeout no `sendRaw` | `UNKNOWN_SUBMISSION` → busca a tx pelo hash → `PENDING` ou reenvio |
| Tx travada no mempool | após `stuckAfter`, substituição com fee maior |
| Receipt com status 0 | `MINED_REVERTED` (terminal) e resultado publicado |
| Reorg (Anvil) | `REORGED` → `PENDING`; volta a acompanhar |
| Nonce on-chain à frente do local | `RECONCILIATION_REQUIRED`: alguém usou a chave fora do tx-manager (incidente) |
