# blockchain/

Só **código que roda na chain** (D146): contratos implantados na EVM, com ciclo de vida próprio. Upgrade passa
por Timelock, há auditoria, um erro não tem rollback e a fronteira de confiança é a C2-OnChain. Processos
off-chain que falam com a chain (tx-manager, event-indexer, oráculos) ficam em `services/`.

Cada pasta é um **repositório próprio**, ligado aqui por submódulo, com esteira e proteção próprias (D141,
ADR 0021).

| Pasta | Repositório | Conteúdo | Status |
| --- | --- | --- | --- |
| `contracts/` | [`smart-escrow-contracts`](https://github.com/renancorreadev/smart-escrow-contracts) | contratos Solidity (Foundry): `src`, `test`, `script`, `lib` | submódulo; base pronta, implementação começando |

Se surgirem outros artefatos on-chain com ciclo próprio (por exemplo, o manifesto de deployments ou o pacote de
ABI num repositório separado, ADR 0022), eles também entram aqui.

## Contratos

Clonar com os submódulos: `git clone --recurse-submodules` (ou `git submodule update --init --recursive`).

```bash
make build | test | fmt | fmt-check | lint | coverage | slither | contracts-check   # na raiz do repositório
```

Ou, no sandbox: `cd blockchain/contracts && forge test`. Mudança de contrato é **um PR no `smart-escrow-contracts`**,
com código, testes, LLD e revisão de segurança. O ponteiro do submódulo aqui é movido no release do sistema ou
quando a integração precisa da versão nova (D164).

Toda a documentação dos contratos fica no próprio repositório, em `contracts/docs/`: o LLD (`lld/`), as revisões
de segurança (`security/reviews/`) e a toolchain (`setup-report.md`). Para validar os diagramas no sandbox:
`make contracts-docs-check`.
