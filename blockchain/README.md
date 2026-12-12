# blockchain/

Tudo que roda na chain ou fala diretamente com ela por conta própria, separado dos microserviços do backend
(`services/`, futuro). Cada pasta é um **repositório próprio** ligado aqui por submódulo, com esteira e proteção
próprias (D141, ADR 0021).

| Pasta | Repositório | Conteúdo | Status |
| --- | --- | --- | --- |
| `contracts/` | `smart-escrow-contracts` | contratos Solidity (Foundry): `src`, `test`, `script`, `lib` | base pronta; extração para o repositório próprio em andamento |
| `oracles/<x>` | `smart-escrow-<x>` | oráculos que levam dados de fora para a chain | futuro |

## Contratos

```bash
make build | test | fmt | fmt-check | lint | coverage | slither | contracts-check   # na raiz do repositório
```

Ou, no sandbox: `cd blockchain/contracts && forge test`. Versões e motivos em `docs/engineering/setup-report.md`;
desenho de cada função em `docs/architecture/solidity/`.
