# bank-sim: dublê do banco

Simula os três sistemas externos do banco do C1: **conta bolsão e Pix**, **sistema de conciliação**, que assina a
prova da D114, e **sistema de KYC**. Ele não vai para produção: existe para a escrow-api e o signer serem testados de
ponta a ponta no laboratório.

Tudo por HTTPS com certificado de cliente obrigatório; a identidade é o CN do certificado. Os erros seguem o RFC 9457
(`application/problem+json`). O estado fica em `/data/state.json` (volume `bank-sim-data`).

## API do banco (CN `escrow-api`)

| Rota | Uso |
| --- | --- |
| `POST /pix/charges` | cria cobrança Pix (`escrowRef`, `amountCents`); exige `Idempotency-Key` |
| `POST /conciliations` | prova de conciliação EIP-712 (`e2eId`, `escrow`, `amountCents`, `chainId`, `brlToken`): recusa Pix com MED ou bloqueio, valor divergente e Pix já usado para outra negociação |
| `GET /conciliations/signer` | endereço da chave de conciliação (o signer-service confere a prova contra ele) |
| `POST /pix/payouts` | Pix de saída; idempotente pelo `payoutId` (= `eventId` do desfecho, I-O14) |
| `GET /pix/payouts/{payoutId}` | estado: `SENT`, `CONFIRMED` ou `FAILED` |
| `GET /omnibus/balance` | reais congelados na conta bolsão, para o job de lastro (D115) |

## Controle do teste (CN `lab-driver`)

| Rota | Uso |
| --- | --- |
| `POST /sim/pix/charges/{chargeId}/pay` | o comprador "paga" o Pix → webhook `PIX_RECEIVED` |
| `POST /sim/pix/receipts/{e2eId}/med` | MED (`{"kind":"MED"}`) ou bloqueio cautelar (`CAUTIONARY_BLOCK`) → webhook |
| `POST /sim/kyc/{customerId}` | muda o KYC (`APPROVED`, `REVOKED`, `EXPIRED`) → webhook |
| `POST /sim/failures` | `{"payout": N}`: os próximos N payouts falham |
| `GET /sim/webhooks` | outbox de webhooks (PENDING, DELIVERED, DEAD) |

Os webhooks vão para `WEBHOOK_BASE_URL` (padrão `https://escrow-api:8443`) por mTLS, com `X-Event-Id` e
`X-Timestamp`. A entrega tem retry com backoff exponencial; depois de 10 tentativas o webhook fica `DEAD`, visível e
nunca descartado em silêncio.

## Prova de conciliação (D114)

- **Domínio:** `{ name: "SmartEscrow Conciliation", version: "1", chainId, verifyingContract: BrlToken }`.
- **Tipo:**
  `ConciliationProof(bytes32 purpose, address escrow, uint256 amount, bytes32 pixId, uint64 issuedAt, uint64 expiresAt)`.
- **Campos:**
  - `purpose = keccak256("FUND_PAYMENT")`;
  - `amount` em unidades do BRL (6 casas);
  - `pixId = keccak256(e2eId)`, para não expor o identificador bancário;
  - validade de 10 minutos.

## Limitações conhecidas

- A chave de conciliação fica num arquivo do volume. No banco real, ela fica no HSM do banco.
- Não há devolução do Pix (MED aceito → dinheiro de volta): o caminho depende da P27.
- Webhooks com mTLS e sem HMAC; a escrow-api ainda não existe para receber.
