# Matriz de rastreabilidade

> Status: **PROPOSED**. Requisito → nó do fluxo → evento ou erro → teste previsto → invariante ou ameaça. Os nomes
> de teste seguem a convenção `test_<Comportamento>` e `test_RevertWhen_<Condição>`; invariantes com handler usam
> `invariant_<Propriedade>`. Nada aqui foi implementado: os testes são o contrato da próxima etapa.

## Criação e inicialização

| Requisito | Função | Caminho (nó) | Resultado esperado | Teste previsto | Invariante / ameaça |
| --- | --- | --- | --- | --- | --- |
| D46 | `createEscrow` | C01 = Não | `NotBuyer` | `test_RevertWhen_FrontRunnerUsesVoucher` | T24 |
| D24, D61 | `createEscrow` | C02 = Não | `VoucherExpired` | `test_RevertWhen_VoucherExpired` (exatamente no `voucherDeadline`) | T23 |
| D24, D66 | `createEscrow` | C03 = Used / Revoked | `VoucherAlreadyUsed` / `VoucherIsRevoked` | `test_RevertWhen_VoucherReused`, `test_RevertWhen_VoucherRevoked` | I-C9, T23 |
| D95 | `createEscrow` | C04 = Não | `InvalidParties` | `test_RevertWhen_ArbiterIsParty`, `test_RevertWhen_BuyerIsSeller` | — |
| D90 | `createEscrow` | C05, C10 = Não | `InvalidAmount` | `testFuzz_RevertWhen_AmountNotCentMultiple` | — |
| D95 | `createEscrow` | C06 = Não | `InvalidDeadline` | `test_RevertWhen_DeadlineBeforeVoucherDeadline` | — |
| D47, D63 | `createEscrow` | C08 = Não | `DeliveryAssetNotAllowed` | `test_RevertWhen_DeliveryAssetNotAllowed` | T26 |
| D24, D62 | `createEscrow` | C11 = Não | `InvalidApproverSignature` | `test_RevertWhen_VoucherReplayedOnOtherChain`, `test_RevertWhen_ApproverRevoked` | T23 |
| D74, D90 | `createEscrow` | C12 = Não | `InvalidSellerSignature` | `test_RevertWhen_SellerDidNotAccept` | — |
| D56 | `createEscrow` | C13 = Não | `ArbiterNotAuthorized` | `test_RevertWhen_ArbiterWithoutRole` | — |
| D72 | `createEscrow` | C14 = Não | `PartyNotVerified` | `test_RevertWhen_PartyWithoutKyc` | — |
| D25 | `createEscrow` | I05, C15 | endereço = `predictEscrowAddress` | `testFuzz_CreateEscrow_AddressMatchesPrediction` | I-C9 |
| D95 | `createEscrow` | E02 antes de I06 | mint do NFT aceito | `test_CreateEscrow_MintsReceivableToSeller` | I-C7 |
| ADR 0002 | `initialize` | C00 | `InvalidInitialization` | `test_RevertWhen_InitializeOnImplementation`, `test_RevertWhen_InitializeTwice` | T25 |
| D92 | `initialize` | C01 = Não | `NotFactory` | `test_RevertWhen_InitializeNotFromFactory` | T25 |

## Fluxos de valor

| Requisito | Função | Caminho (nó) | Resultado esperado | Teste previsto | Invariante / ameaça |
| --- | --- | --- | --- | --- | --- |
| D78 | `fundPayment` | C05 = Não | `AlreadyFulfilled` | `test_RevertWhen_FundPaymentTwice` | I-C15, T39 |
| D62 | `fundPayment` | C02 = Não | `RoleHasExecutionDelay` | `test_RevertWhen_MinterRoleHasDelay` | — |
| D72 | `fundPayment`, `depositDelivery`, `attest` | C04 / C03 = Não | `DeadlinePassed` | `test_RevertWhen_ActionAtDeadline` (exatamente no `deadline`) | T28 |
| D100 | `fundPayment` | C07 = Não | `BalanceMismatch` | `test_RevertWhen_MintedAmountMismatch` (BRL de teste com defeito) | I-C15 |
| D47 | `depositDelivery` | C07 = Não | `BalanceMismatch` | `testFuzz_RevertWhen_FeeOnTransferToken` | T26, I-C1 |
| D92, D98 | `depositDelivery` | C08 = Não | `DeliveryNotReceived` | `test_RevertWhen_Erc721NotReceived` | — |
| D50 | `attest` | C08 = Não | `AmountMismatch` | `testFuzz_RevertWhen_DeclaredAmountDiffers` | T13, I-C11 |
| I-C10 | `attest`, `depositDelivery` | C05 / C04 = Não | `WrongCounterpartKind` | `test_RevertWhen_AttestOnChainDelivery` | I-C10 |
| D53 | `settle` | C02, C03 = Não | `Unauthorized` | `test_RevertWhen_SettleByStranger`; `test_Settle_ByEachAllowedCaller` | T14 |
| D51 | `settle` | C01 = Não | `InvalidState` | `test_RevertWhen_SettleNotReady` | I-C6 |
| D64, D69, D90 | `settle` | S02, S03 | `net + fee == amount`; `fee` múltiplo de `CENT` | `testFuzz_Settle_FeeConservation` | I-C2, I-C3 |
| D44, D98 | `settle` | C04 = Não | `PaymentHeld`; entrega vai ao comprador | `test_Settle_HoldsPaymentWhenHolderLacksKyc` | T29 |
| D77 | `settle` | I06 | saldo de BRL = 0 em `Settled` | `invariant_BrlBurnedOnOutcome` | I-C16 |
| D73 | `releaseHeldPayment` | qualquer chamador | `Settled`; `HeldPaymentReleased` | `test_ReleaseHeldPayment_ByAnyone` | I-O14 |
| D44 | `releaseHeldPayment` | C02 = Não | `HolderNotVerified` | `test_RevertWhen_ReleaseWithoutKyc` | — |

## Disputa e reembolso

| Requisito | Função | Caminho (nó) | Resultado esperado | Teste previsto | Invariante / ameaça |
| --- | --- | --- | --- | --- | --- |
| D92 | `openDispute` | C03 = Não | `DeadlinePassed` | `test_RevertWhen_DisputeAfterDeadlineInActive` | T28 |
| D100 | `openDispute` | C01 = Não | `Unauthorized` | `test_RevertWhen_DisputeByHolder` | — |
| D60 | `openDispute` → NFT | trava | `ReceivableLocked` na cessão | `test_Receivable_LockedDuringDispute` | I-C7 |
| D67 | `resolveDispute` | C03 = Não | `ArbiterRevoked` | `test_RevertWhen_RevokedArbiterResolves` | — |
| D54, D94 | `resolveDispute` | C04 = Não | `ArbitrationPeriodOver` | `test_RevertWhen_ResolveAfterArbitrationPeriod`; `test_ArbitrationDeadline_ExtendedByPause` | — |
| D92 | `resolveDispute` | C06 = Não | `PaymentNotFunded` | `test_RevertWhen_DeliveryDecisionWithoutPayment` | — |
| D100 | `resolveDispute` | C08 = Não | `DeliveryNotDeposited` | `test_RevertWhen_DeliveryDecisionWithoutOnChainAsset` | — |
| D71 | `reassignArbiter` | E01 | prazo não reinicia | `test_ReassignArbiter_DoesNotResetDeadline` | — |
| D51 | `refund` | C02 = Não | `DeadlineNotReached` | `test_RevertWhen_RefundBeforeDeadline` (1 s antes) | T28 |
| D51 | `refund` | estado `Ready` | `InvalidState` | `test_RevertWhen_RefundInReady` | I-C6 |
| D55 | `refund` | sem pausa | reembolso com o sistema pausado | `test_Refund_WorksWhilePaused` | I-C13 |
| D99 | `refund` | E02 | devolução pendente; reembolso não depende do token | `test_Refund_SucceedsWhenDeliveryTokenBlocksSeller` | — |
| D100 | `refund` | V01 | `paidAmount = 0` sem BRL | `test_Refund_ReportsZeroWhenNeverFunded` | I-O14 |
| D99 | `withdrawReturnedDelivery` | falha do token | devolução continua pendente | `test_Withdraw_StaysPendingWhenTokenReverts` | — |

## Satélites e governança

| Requisito | Função | Caminho (nó) | Resultado esperado | Teste previsto | Invariante / ameaça |
| --- | --- | --- | --- | --- | --- |
| D76 | `BrlToken` transferências | `_update` com `from` e `to` ≠ 0 | `TransferDisabled` | `test_RevertWhen_BrlTransfer`, `test_RevertWhen_BrlApprove` | I-C14 |
| D82 | `BrlToken.mint` | não escrow | `NotEscrow` | `test_RevertWhen_MintByNonEscrow` | T39 |
| D26, D104 | `ReceivableNFT` (3 rotas + mint) | KYC do destino | `RecipientNotVerified` | `test_RevertWhen_ReceivableToUnverified` (cada rota) | I-C8 |
| D60 | `ReceivableNFT` | trava de 3 dias | `ReceivableLocked` | `testFuzz_ReceivableLockWindow` | I-C7 |
| D91 | `ReceivableNFT` | pausa | `EnforcedPause` | `test_RevertWhen_ReceivableTransferWhilePaused` | — |
| D72, D104 | `IdentityRegistry` | expiração | `isVerified` falso sem tx | `test_Kyc_ExpiresNaturally` | — |
| D91 | `IdentityRegistry.revokeKyc` | pausa | revogação liberada | `test_RevokeKyc_WorksWhilePaused` | T37 |
| D73, D104 | `AuditAnchor.anchor` | C03 = Não | `NonSequentialAnchor` | `test_RevertWhen_AnchorGap`, `test_RevertWhen_AnchorRepeated` | I-O8, T21 |
| D41, D68 | `pause` / `unpause` | assimetria | pausa imediata; despausa só via timelock | `test_Pause_ByPauserImmediately`, `test_Unpause_OnlyThroughTimelock` | T16 |
| D94 | `unpause` | E01 | `accumulatedPause` cresce | `test_Unpause_AccumulatesPausedTime` | — |
| D69 | `setFeeBps` | C02 = Não | `FeeAboveMax` | `test_RevertWhen_FeeAboveMax` | I-C3 |
| D64 | `setFeeBps` | — | negociação aberta mantém a taxa | `test_FeeChange_DoesNotAffectOpenEscrow` | — |
| D102 | `setDeliveryAssetAllowed` | C02 = Não | `InvalidAsset` | `test_RevertWhen_AllowBrlAsDelivery` | — |
| D101 | `AccessManager` | `grantDelay` | papel concedido só vale depois de 48 h | `test_GrantedRole_InactiveUntilDelay`; `test_RevokeRole_Immediate` | T16 |
| D20, D97 | `upgrade` (Beacon) | C07 = Não | `OwnableUnauthorizedAccount` | `test_RevertWhen_BeaconUpgradeNotTimelock` | T30 |
| D102 | `upgrade` (UUPS) | I08 falha | upgrade inteiro reverte | `test_Upgrade_RevertsWhenReinitializerFails` | — |
| D72 | upgrade | storage layout | layout compatível | checagem de layout no CI | — |
| D93, D96 | `deploy` | C02, C03 | endereços previstos; ninguém com admin | `test_Deploy_AddressesMatchPrediction`, `test_Deploy_BootstrapRenounced` | T25 |

## Invariantes com handler (Foundry)

| Invariante | Handler (ações aleatórias) |
| --- | --- |
| I-C1, I-C2, I-C5, I-C16 | criar, emitir BRL, depositar, atestar, liquidar, disputar, decidir, reembolsar, retirar, avançar o tempo, pausar e despausar |
| I-C7, I-C8 | as anteriores mais cessões do NFT entre contas com e sem KYC |
| I-C14, I-C15 | as anteriores mais tentativas de transferência de BRL |
