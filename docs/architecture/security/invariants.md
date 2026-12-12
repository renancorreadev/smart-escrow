# Invariantes do Smart Escrow

> Status: **TO-BE**. São as propriedades que precisam valer **sempre**, em qualquer sequência de chamadas. Cada uma
> vira um teste: invariante com handler no Foundry (on-chain) ou teste de propriedade e concorrência (off-chain).
> Estados: `../uml/state/`. Ameaças relacionadas: `threat-model.md`.

## On-chain (contratos)

| ID | Invariante | Ameaças | Teste |
| --- | --- | --- | --- |
| I-C1 | **Solvência:** para cada escrow e token, `balanceOf(escrow)` ≥ soma das contrapartidas depositadas e ainda não liquidadas nem reembolsadas | T26, T27 | invariante Foundry com handler (deposit, attest, settle, refund, dispute) e tokens da allowlist |
| I-C2 | **Conservação na liquidação:** pagamento ao detentor + taxa = valor da contrapartida de pagamento; taxa = valor × `feeBps` / 10.000, arredondada para baixo | T27 | fuzz de valor e `feeBps`; soma exata em todas as execuções |
| I-C3 | **Teto da taxa:** `feeBps` ≤ `MAX_FEE_BPS` em qualquer momento, inclusive depois de proposta da governança | T27, T30 | invariante + teste de `setFee` acima do teto revertendo |
| I-C4 | **Terminal é final:** `Settled` e `Refunded` nunca mudam de estado e não movem mais nenhum token | T28 | invariante: após terminal, toda chamada reverte e os saldos não mudam |
| I-C5 | **Desfecho único:** um escrow é liquidado **ou** reembolsado, nunca os dois; cada contrapartida on-chain é transferida para fora no máximo uma vez | T28 | invariante sobre contadores de saída por escrow |
| I-C6 | **Guardas de transição:** `settle` só em `Ready` (ou por decisão do árbitro), chamado por `SETTLER`, comprador, vendedor ou detentor (D53); `refund` só em `Active` depois do deadline (D51), por decisão do árbitro, ou em `Disputed` depois de 24 dias sem decisão (D54) | T14, T28 | teste dos dois lados do deadline e do prazo de arbitragem; `settle` fora de `Ready` reverte; `settle` por terceiro reverte |
| I-C7 | **Recebível:** existe exatamente um NFT por escrow não terminal; ele é queimado no desfecho; a transferência reverte em `Disputed` e em `Active` nos 3 dias antes do deadline (D60) | T29 | invariante: `ownerOf(tokenId)` existe se e só se o escrow não é terminal; fuzz de transferência ao redor de `deadline - 3 dias` |
| I-C8 | **KYC do recebível:** o NFT só é transferido para endereço com KYC, e o pagamento só sai para detentor com KYC (senão `PaymentHeld`) | T29, D26, D44 | fuzz de transferências com endereços com e sem KYC |
| I-C9 | **Criação única e determinística:** cada `escrowId` é criado no máximo uma vez, no endereço `CREATE2(factory, escrowId)`, só por `msg.sender` = comprador do voucher | T23, T24, T25 | reuso do voucher, outra conta e outra chain revertem |
| I-C10 | **Natureza da contrapartida:** contrapartida off-chain nunca tem saldo; contrapartida on-chain nunca é atestada | T09 | invariante sobre o tipo da contrapartida |
| I-C11 | **Valor declarado:** `attest` só passa se `declaredAmount` = valor registrado da contrapartida (D50) | T13 | fuzz de `declaredAmount` divergente |
| I-C12 | **Papéis:** só `ATTESTOR` atesta, só o árbitro atribuído resolve disputa, só o Safe pausa sem timelock | T02, T16 | teste de acesso por função e papel (AccessManager) |
| I-C14 | **BRL não circula:** todo BRL existente está no saldo de um escrow registrado; `transfer`, `transferFrom` e `approve` sempre revertem (D76) | T39 | invariante: soma dos saldos dos escrows = `totalSupply`; tentativa de transferência reverte |
| I-C15 | **Emissão exata e única:** cada escrow recebe BRL no máximo uma vez, só em `Active`, com a contrapartida de pagamento pendente e no valor exato dela (D78) | T39 | segunda emissão, valor divergente e estado errado revertem |
| I-C16 | **Desfecho queima tudo:** em `Settled` ou `Refunded`, o saldo de BRL do escrow é zero | T39 | invariante sobre o saldo após o desfecho |
| I-C17 | **Nada liquida antes da carência:** `Settled` ou `PaymentHeld` só acontece com `block.timestamp >= paymentFundedAt + settlementHold` (D133), por `settle` ou por decisão do árbitro | T50 | handler com carência curta e longa; `test_RevertWhen_SettleDuringHold` |
| I-C18 | **Reversão nunca desfaz liquidação:** `reversePayment` só sai de `Active`, `Ready` ou `Disputed` com pagamento emitido; `Settled` e `PaymentHeld` nunca viram `Refunded` (D135) | T50, T53 | handler que mistura `settle`, `refund` e `reversePayment` |
| I-C19 | **Negociação presa ao grupo:** a implementação de um escrow só muda por upgrade do beacon do **seu** grupo; criar grupo, trocar o ativo ou fazer upgrade de outro grupo não a altera (D122) | T52 | `test_UpgradeGroup_DoesNotAffectOtherGroups`; handler de grupos |
| I-C13 | **Saída sempre disponível:** com o sistema pausado, `refund` continua funcionando quando suas guardas valem (D55) | T16 | pausar e reembolsar no mesmo teste, em `Active` após o deadline e em `Disputed` após 24 dias |

## Off-chain (backend)

| ID | Invariante | Ameaças | Teste |
| --- | --- | --- | --- |
| I-O1 | **Nonce único:** nunca duas intenções diferentes com o mesmo `(chainId, signer, nonce)`; tentativas com o mesmo nonce só dentro da mesma linhagem | T17 | N réplicas do tx-manager no mesmo signer; índice único |
| I-O2 | **Sem buraco:** todo nonce abaixo do próximo nonce local está minerado, pendente ou cancelado (D49) | T18 | crash entre reservar e assinar; intenção cancelada |
| I-O3 | **Idempotência:** a mesma `idempotencyKey` sempre corresponde ao mesmo `payloadHash`; repetir nunca gera nova intenção | T06 | mesma chave com payload igual e diferente |
| I-O4 | **Sem perda de pedido:** o offset do Kafka só é confirmado depois de a intenção estar persistida | T17 | derrubar o consumer entre o consumo e o commit |
| I-O5 | **Off-chain nunca à frente da chain:** `CREATED`, `ATTESTED`, `SETTLED`, `REFUNDED` só são gravados a partir de evento indexado | T32 | estado não avança só com `tx.result` |
| I-O6 | **Atestação aprovada:** o signer só assina como `ATTESTOR` com asserção válida do maker e, acima da alçada, também de um checker diferente (D40) | T12, T13 | pedido sem prova, com prova de outra ação e com maker = checker |
| I-O7 | **Auditoria completa:** toda ação privilegiada tem evento de auditoria no mesmo commit; rollback não gera evento de sucesso | T22 | rollback forçado |
| I-O8 | **Auditoria íntegra:** a cadeia de hashes é contínua e cada raiz ancorada bate com o lote | T21 | adulterar um evento e rodar o `AuditVerifier` |
| I-O9 | **Nada sensível on-chain:** todo campo de negócio on-chain é compromisso com sal secreto (D43) | T33 | revisão dos eventos e do calldata dos contratos |
| I-O10 | **Bytes antes do envio:** nenhuma tx é enviada sem que bytes e hash estejam gravados | T17 | crash entre assinar e enviar |
| I-O11 | **Papel compatível com o tópico:** uma intenção só avança se o papel do signer for permitido para o tópico de origem (D57) | T12 | pedido de `AUDIT_ANCHOR` em `escrow.tx.requested` vira `REJECTED` |
| I-O13 | **Lastro do BRL:** `totalSupply` do BRL = reais congelados na conta bolsão para negociações não encerradas. **Só a conciliação do banco garante** (OPEN-17) | T39, T40 | conciliação diária com alerta de divergência; raiz da conciliação ancorada na auditoria |
| I-O14 | **Pagamento em reais segue o desfecho:** todo `Settled` gera exatamente um Pix ao detentor, e todo `Refunded` um Pix de volta ao comprador | T40 | evento indexado sem Pix correspondente após o prazo gera alerta; o `eventId` deduplica o Pix |
| I-O12 | **Auditoria de todos os serviços no mesmo commit:** escrow-api, tx-manager e event-indexer gravam eventos de auditoria no próprio outbox | T22 | crash entre mudar o estado e publicar não perde o evento |
| I-O15 | **Lastro global conferido todo dia:** `totalSupply` do BRL no bloco de referência + payouts não confirmados = saldo congelado na conta bolsão; divergência suspende o `BRL_MINTER` (D115) | T39, T40, T43 | divergência simulada gera alerta e o signer recusa a próxima emissão |
| I-O16 | **Época do lease manda:** nenhuma gravação nem assinatura acontece com época menor que a maior já vista para o endereço (D116) | T17, T51 | tx-manager pausado perde o lease, volta e tem a gravação e a assinatura recusadas |
| I-O17 | **Prova de conciliação usada uma vez, no domínio certo:** o signer só assina `fundPayment` com prova válida, do domínio da rede atual, finalidade `FUND_PAYMENT` e id de Pix nunca usado (D114) | T39, T43 | prova vencida, de outro `chainId`, de outro escrow e repetida são recusadas |
| I-O19 | **Reversão só com ordem do banco e duas pessoas:** o signer só assina como `PAYMENT_REVERSER` com ordem EIP-712 do banco (finalidade `REVERSE_PAYMENT`, válida, sobre o mesmo `pixId` que financiou o escrow) e asserções WebAuthn de maker e checker diferentes; o Pix de volta vai à conta de origem (D135, PROP-35) | T53 | ordem de outro Pix, vencida, sem checker e com maker = checker são recusadas |
| I-O18 | **Conta em recuperação não opera patrocinada:** com recuperação pendente, o signer não assina patrocínio nem voucher para a conta (D120) | T42 | pedido de patrocínio durante a recuperação é recusado |

## Fora do escopo das invariantes

Regras que dependem de decisão humana e não podem ser verificadas por máquina: a veracidade da evidência de
entrega (T09) e o mérito da decisão do árbitro. Elas são cobertas por controles detectivos: auditoria ancorada e
revisão por amostragem.
