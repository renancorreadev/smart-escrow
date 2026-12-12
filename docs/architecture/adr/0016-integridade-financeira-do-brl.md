# 0016: Integridade financeira do BRL: carência contra MED, prova de conciliação com domínio, lastro diário e fencing

- Status: aceito; P27 fechada em 2026-12-12: carência on-chain de 5 dias fotografada na criação (D133) e reversão
  restrita de negociação não liquidada pelo MED (D135)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D113–D117; revisão externa de 2026-12-12; ameaças T39, T40, T43, T50, T51; invariantes I-O13,
  I-O15, I-O16, I-O17
- Complementa: ADR 0009 (token de recibo BRL) e ADR 0004 (escritor único de nonce)

## Contexto e problema

O ADR 0009 tratou o Pix congelado como definitivo. A revisão externa mostrou que isso está errado: o Pix tem
devolução por fraude (MED) e bloqueio cautelar. Se a contestação chegar depois do settle, o banco já pagou o
vendedor. A revisão também apontou três lacunas:

- a prova de conciliação (D86) não tem domínio nem validade;
- o lastro global (I-O13) não tem uma checagem automática;
- o lease do nonce não protege contra um tx-manager que travou e voltou.

## Drivers da decisão

- Todo BRL em circulação tem real congelado por trás, e isso é verificado, não só presumido.
- Uma prova de conciliação vale uma vez, para um escrow, numa rede.
- Falha parcial (Pix de saída, processo travado) não vira prejuízo silencioso.

## Opções consideradas

Para o MED: reembolso sempre à conta de origem com provisão; carência de N dias entre o Pix e o settle; papel
on-chain para reverter o BRL. Para a prova: manter (`escrowId`, valor, id do Pix) ou mensagem tipada com domínio.
Para o lease: lease simples ou lease com fencing token.

## Decisão

- **Carência (D113):** a negociação só liquida N dias depois da confirmação do Pix de entrada. Contestação depois
  do payout é perda da plataforma, com provisão (R5). O papel on-chain de reversão foi rejeitado: seria um poder
  grande demais e quebraria a garantia do escrow.
- **Prova de conciliação tipada (D114):** domínio (nome, versão, `chainId`, `BrlToken`), finalidade
  `FUND_PAYMENT`, escrow, valor, id end-to-end do Pix, emissão e validade. O signer recusa prova vencida, de outro
  domínio ou com id de Pix já usado (I-O17).
- **Lastro diário (D115):** `totalSupply` + payouts não confirmados = saldo congelado. Divergência suspende o
  `BRL_MINTER` (I-O15).
- **Fencing token (D116):** época crescente em cada claim do lease; gravações condicionais à época; o signer
  recusa época menor que a maior já vista (I-O16).
- **Ledger de partidas dobradas (D117)** na fase do núcleo financeiro.

## Consequências

- Boas: o MED dentro da carência é tratável antes de o dinheiro sair; prova de conciliação sem replay; o lastro
  vira um alarme que roda sozinho; o tx-manager zumbi não assina.
- Ruins / riscos aceitos: o vendedor espera N dias a mais pelo dinheiro; **R5** (contestação depois do payout); o
  caminho de devolução **durante** a carência ainda não existe no contrato (P27); o signer passa a guardar a maior
  época por endereço.
- Impacto em diagramas, testes e operação: sequência 04 (carência antes do settle), LLD do `settle` se a carência
  for on-chain (P28), coleção de provas usadas no signer, job de lastro com alerta, testes das invariantes I-O15 a
  I-O17.

## Links

ADR 0009, ADR 0004, `../security/threat-model.md` (T50, T51), `../security/invariants.md`, `../README.md` (P27, R5).
