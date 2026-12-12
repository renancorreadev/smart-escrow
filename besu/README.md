# Rede Besu QBFT (laboratório)

Criada pelo Andromeda: Besu 26.11.3, consenso QBFT, 4 validadores, chainId 1337, um bloco a cada 2 s.
**Recriada em 2026-12-12 em Osaka, com chaves novas (D138)**: `rotate-network.sh` gera chaves, genesis e
static-nodes; `check-evm.sh` confere `PUSH0`, `MCOPY` e o precompile P-256.

- `genesis.json`: hard forks até Osaka; `extraData` do QBFT com os validadores atuais.
- `node-N/static-nodes.json`: enodes dos outros nós (o bootnode do compose do Andromeda ainda aponta para a chave
  antiga do node-1 e é ignorado).
- `node-N/config.toml`: configuração de cada nó. Depois de editar, aplique com `docker restart andromeda-besu-smartescrow-node-N`.
- `node-N/key`: chave privada do nó (só laboratório). **Nunca no Git** (`.gitignore`; o gitleaks barra).
- Conta de teste com saldo (pública, da documentação do Besu): `0xfe3b557e8fb62b89f4916b721be55ceb828dbd73`.

RPC no Mac:
- node-1: http://127.0.0.1:18545
- node-2: http://127.0.0.1:18546
- node-3: http://127.0.0.1:18547
- node-4: http://127.0.0.1:18548

No sandbox: `http://node-N:8545` (ex.: `cast block-number --rpc-url http://node-1:8545`).

O QBFT tolera f = (N - 1) / 3 validadores com falha: com 4 nós, 1. Derrube 2 e a rede para.
