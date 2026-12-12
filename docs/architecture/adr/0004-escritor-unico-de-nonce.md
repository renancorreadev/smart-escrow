# 0004: Escritor único de nonce por signer, com outbox e idempotência

- Status: aceito; **complementado** em 2026-12-12: pedidos de tx em dois tópicos com o papel conferido contra o
  tópico de origem (D57); tx-manager e event-indexer também têm outbox próprio na mesma transação (revisão geral
  R-02, I-O12). **Complementado pelo 0016**: fencing token no lease do nonce (D116, I-O16)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D10, D11, D18, D19, D38, D39, D49; ameaças T17, T18, T22

## Contexto e problema

A blockchain é assíncrona: uma transação pode ficar pendente, sumir do mempool ou ter a resposta perdida. Com
várias réplicas e reenvios, o risco é nonce duplicado (uma tx anula a outra), buraco de nonce (todas as seguintes
travam) ou transação de negócio duplicada.

## Drivers da decisão

- Nenhum nonce duplicado nem buraco.
- Nenhuma mensagem perdida entre o banco e a fila.
- Reprocessar é sempre seguro.
- Um papel com problema não trava os outros.

## Opções consideradas

1. Lock distribuído em memória ou em Redis em torno do envio.
2. Nonce pedido ao nó (`pending`) a cada envio.
3. Partição Kafka por endereço do signer + nonce reservado com lease no MongoDB + outbox transacional.

## Decisão

Escolhida a opção 3:

- A escrow-api grava estado e outbox na mesma transação do MongoDB (replica set), e um publisher por polling com
  lease leva o outbox ao Kafka.
- A chave de partição é o endereço do signer. Como há um endereço por papel, cada papel é uma fila ordenada e
  independente.
- O tx-manager persiste a intenção (`insertIfAbsent` pela `idempotencyKey`) antes de confirmar o offset.
- O nonce é reservado depois da simulação, com índice único `(chainId, signer, nonce)`, e amarrado à intenção.
- Bytes e hash são gravados antes do envio. A reconciliação reenvia os mesmos bytes, substitui com o mesmo nonce ou
  cancela com tx de valor 0.

## Consequências

- Boas: concorrência resolvida pela partição e garantida pelo índice único; crash em qualquer ponto é recuperável;
  um papel travado não para os outros.
- Ruins / riscos aceitos: o throughput por papel é sequencial; o MongoDB precisa de replica set mesmo no
  laboratório; o publisher por polling adiciona latência de frações de segundo.
- Impacto em diagramas, testes e operação: invariantes I-O1 a I-O4 e I-O10; testes de concorrência com N réplicas,
  crash entre assinar e enviar, timeout no envio e reorg no Anvil; alertas de idade da tx e de divergência de
  nonce.

## Links

View `C3-TxManager` em `../c4/workspace.dsl`, `../uml/class/tx-manager-code.md`,
`../uml/state/transacao.mmd`, `../uml/sequence/03-reconciliacao-de-nonce.mmd`.
