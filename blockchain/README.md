# blockchain/

Tudo que roda na chain ou fala diretamente com ela por conta própria, separado dos microserviços do backend
(`services/`, futuro). Cada pasta é um **repositório próprio** ligado aqui por submódulo, com esteira e proteção
próprias (D141, ADR 0021).

| Pasta | Repositório | Conteúdo | Status |
| --- | --- | --- | --- |
| `contracts/` | [`smart-escrow-contracts`](https://github.com/renancorreadev/smart-escrow-contracts) | contratos Solidity (Foundry): `src`, `test`, `script`, `lib` | submódulo; base pronta, implementação começando |
| `oracles/<x>` | `smart-escrow-<x>` | oráculos que levam dados de fora para a chain | futuro |

## Contratos

Clonar com os submódulos: `git clone --recurse-submodules` (ou `git submodule update --init --recursive`).

```bash
make build | test | fmt | fmt-check | lint | coverage | slither | contracts-check   # na raiz do repositório
```

Ou, no sandbox: `cd blockchain/contracts && forge test`. Mudança de contrato é um PR no `smart-escrow-contracts`;
depois, um PR aqui move o ponteiro do submódulo (e a integração roda de novo com a versão nova). Versões e motivos em `docs/engineering/setup-report.md`;
desenho de cada função em `docs/architecture/solidity/`.
