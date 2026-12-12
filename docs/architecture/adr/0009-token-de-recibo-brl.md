# 0009: Pagamento por Pix com token de recibo BRL restrito

- Status: aceito; **complementado pelo 0016**: o Pix tem MED, então há carência antes do settle (D113); a prova de
  conciliação ganha domínio e validade (D114, substitui o formato da D86); lastro conferido todo dia (D115)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D75, D76, D77, D78, D79, D80, D81, D82, D83, D85, D86, D90, D91, D100; ameaças T39, T40, T43, T44;
  invariantes I-C14, I-C15, I-C16, I-O13, I-O14
- Substitui: a parte da D70 (negociação com as duas contrapartidas off-chain), aposentada pela D85

## Contexto e problema

O comprador típico paga em reais, por Pix, e não tem cripto. O exemplo de referência: um PlayStation 5 vendido por
R$ 5.000. Para o escrow funcionar on-chain, a contrapartida de pagamento precisa estar no contrato. A primeira
alternativa estudada (converter os reais numa stablecoin por um parceiro de on-ramp e reconverter no off-ramp)
trazia parceiro externo, risco de câmbio (USDT), regulação de stablecoin e custódia temporária pela plataforma.

## Drivers da decisão

- O comprador paga por Pix, sem cripto.
- Nenhum risco de câmbio: R$ 5.000 entram e R$ 5.000 saem.
- O dinheiro nunca sai do banco.
- O escrow on-chain continua sendo a fonte da verdade de quando e para quem pagar.
- Nenhuma emissão sem dinheiro real por trás.

## Opções consideradas

1. Stablecoin com on-ramp e off-ramp por parceiro autorizado.
2. Pagamento sempre off-chain, com o contrato só orquestrando a liberação fiat (D70).
3. **Token de recibo BRL:** o Pix congela os reais na conta bolsão e a plataforma emite o mesmo valor em BRL dentro
   do escrow.

## Decisão

Escolhida a opção 3:

- **Fluxo:** Pix na conta bolsão → reais congelados → webhook do Pix → prova de conciliação **assinada pelo sistema
  de conciliação do banco** (D86) → o signer confere a prova (D81) → `Escrow.fundPayment` emite o BRL no próprio
  escrow (D82). Só Pix no MVP (D79).
- **Token restrito (D76):** `BrlToken` é um ERC-20 com 6 casas e símbolo `BRL` (D80, D83). Só escrow registrado emite
  e queima; `transfer`, `transferFrom` e `approve` revertem. Não circula, então não é uma stablecoin: é o
  lançamento contábil on-chain do saldo congelado.
- **Emissão exata e única (D78):** só em `Active`, com o pagamento pendente, no valor exato, uma vez.
- **Desfecho (D77):** na liquidação, o escrow queima o BRL (líquido e taxa) e o banco faz o Pix ao detentor do NFT,
  menos a taxa; no reembolso, queima e Pix de volta ao comprador. A taxa não é transferência on-chain: o banco a lança
  para a tesouraria (D91).
- **Centavos (D90):** valores múltiplos de R$ 0,01; taxa arredondada para baixo ao centavo.
- **Pagamento sempre on-chain (D85):** com todo Pix virando BRL, a D70 deixou de ter caso de uso.

## Consequências

- Boas: sem parceiro, sem câmbio, sem stablecoin; o comprador só faz um Pix; o escrow, o recebível e a disputa
  funcionam como desenhados; a emissão não consegue gerar dinheiro solto nem pagar em dobro.
- Ruins / riscos aceitos:
  - **muda o sentido da D2:** as partes continuam sem entregar chaves, mas **o dinheiro fica sob custódia do
    banco**;
  - a invariante mais importante, `totalSupply` do BRL = reais congelados (I-O13), **só a conciliação do banco
    garante**; nenhum contrato consegue prová-la;
  - o Pix ao detentor é off-chain: se o banco não pagar, o contrato não sabe (T40). O controle é o alerta de evento
    sem Pix;
  - a chave de conciliação do banco passa a ser crítica (T43).
- Impacto em diagramas, testes e operação: `BrlToken` no C2; sequência 04; coleções `pix_receipts` e `payouts`;
  invariantes I-C14 a I-C16, I-O13 e I-O14; conciliação diária com alerta.

## Links

[`docs/lld/flows/escrow/fund-payment.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/escrow/fund-payment.md), [`docs/lld/flows/brl-token/brl-token.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/brl-token/brl-token.md),
[`docs/lld/flows/escrow/settle.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/escrow/settle.md), `../uml/sequence/04-deposito-e-liquidacao.mmd`, `../data/model.dbml`,
ADR 0001, ADR 0003.
