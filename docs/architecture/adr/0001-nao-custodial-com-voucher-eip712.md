# 0001: Modelo não custodial com criação por voucher EIP-712

- Status: aceito; **complementado** em 2026-12-12 pelo ADR 0009 (o dinheiro fica sob custódia do banco; o
  pagamento é BRL emitido pela plataforma, não depositado pelo comprador), pelo ADR 0010 (a "carteira" da parte é uma
  smart account com passkey) e pelas D61 (reemissão do voucher), D66 (revogação do voucher) e D74 (o vendedor
  também assina o aceite on-chain)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D2, D24, D43, D46; ameaças T23, T24, T33

## Contexto e problema

A plataforma é corporativa, de banco, e só clientes com KYC podem abrir negociações. Ao mesmo tempo, a plataforma
não quer custodiar as chaves das partes: guardar chaves de clientes aumenta o risco e a carga regulatória. Como
garantir que só negociações aprovadas sejam criadas on-chain sem que a plataforma assine pelas partes?

## Drivers da decisão

- Nenhuma chave de cliente na plataforma.
- Só negociações com KYC e termos aprovados existem on-chain.
- Não aumentar a pressão sobre o nonce das chaves da plataforma.
- Nenhum dado pessoal reversível on-chain.

## Opções consideradas

1. A parte cria livremente pela carteira, e a API ignora as negociações sem termos registrados.
2. A plataforma cria via transação, com um papel `CREATOR` no HSM.
3. A parte cria pela carteira apresentando um **voucher EIP-712** assinado pelo HSM.

## Decisão

Escolhida a opção 3. O voucher é typed data assinado pelo papel `TERMS_APPROVER` e contém `escrowId`, comprador,
vendedor, árbitro, `termsCommitment` (HMAC com sal secreto), token, valor, `chainId`, factory e deadline. A factory
confere a assinatura, o domínio, o deadline, o uso único, se `msg.sender` é o comprador do voucher, se o token está
na allowlist e se o árbitro tem o papel `ARBITER` (D56).

## Consequências

- Boas: modelo não custodial preservado; só cliente aprovado cria negociação; o voucher não é transação, então não
  consome nonce nem passa pelo Kafka; quem copia o voucher do mempool não consegue usá-lo.
- Ruins / riscos aceitos: o contrato passa a verificar assinatura, o que exige testes de replay, deadline e domínio;
  a chave `TERMS_APPROVER` vira um ativo crítico (ver ADR 0003).
- Impacto em diagramas, testes e operação: invariante I-C9; testes Foundry de reuso, outra conta e outra chain.

## Links

`../uml/sequence/01-criacao-com-voucher.mmd`, view `C2-OnChain` em `../c4/workspace.dsl`,
`../security/threat-model.md` (T23, T24, T33), ADR 0002 e ADR 0003.
