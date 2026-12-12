# Smart Escrow

Escrow tokenizado para banco: o comprador paga por Pix, a plataforma emite o mesmo valor em token BRL restrito no
contrato da negociação e, na liquidação (DvP), o BRL é queimado e o banco paga o detentor do recebível por Pix.

- Arquitetura, decisões e riscos: [`docs/architecture/README.md`](docs/architecture/README.md)
- Apresentação para o time: [`docs/tutoriais/arquitetura-smart-escrow.html`](docs/tutoriais/arquitetura-smart-escrow.html)
- Contratos (código on-chain): [`blockchain/README.md`](blockchain/README.md)
- Microserviços: [`services/README.md`](services/README.md)
- Laboratório: [`stack/README.md`](stack/README.md) (`make help`)
- Regras de engenharia: [`CLAUDE.md`](CLAUDE.md)
- Fluxo no Git e ambientes: [`docs/engineering/git-workflow.md`](docs/engineering/git-workflow.md),
  [`docs/engineering/environments.md`](docs/engineering/environments.md)
- Processo de design reutilizável: [`docs/engineering/processo-de-design.md`](docs/engineering/processo-de-design.md)
- **Entregas e progresso:** [board do projeto](https://github.com/users/renancorreadev/projects/6) e as issues de
  cada repositório (fonte da verdade); `make issues-pull` gera um retrato local em `.issues/`
  ([como funciona](.issues/README.md))

Status: desenho fechado, laboratório de pé e base dos contratos pronta; contratos de produto em implementação
(marcos M1–M5 no board), serviços ainda não implementados.

## Meta-repo

Este repositório junta a arquitetura, o laboratório e a integração. Cada serviço é um repositório próprio
`smart-escrow-<x>`, ligado aqui por submódulo e com a própria esteira (ADR 0021). Para trazer tudo:
`git clone --recurse-submodules`.

```
smart-escrow/
├── blockchain/             só código que roda na chain
│   └── contracts/          submódulo smart-escrow-contracts (Foundry)
├── services/               processos off-chain, um submódulo por serviço
│   ├── escrow-api/
│   ├── tx-manager/
│   ├── event-indexer/
│   ├── audit-service/
│   ├── signer-service/
│   └── oracle-<x>/         oráculos, quando existirem
├── stack/                  laboratório: um compose por serviço
│   ├── besu/               rede Besu QBFT (o Andromeda lê a configuração daqui)
│   ├── simulators/         dublês de sistemas externos (bank-sim)
│   └── mongo/ kafka/ vault/ keycloak/ bank-sim/ hsm-poc/ docs/ pki/ tests/
├── poc/                    provas de conceito (HSM)
├── deploy/environments/    dev (ativo), homolog e prod (desenhados), sem segredos
├── docs/                   arquitetura, decisões, engenharia e tutoriais
├── scripts/                repos (extração), release (BOM), deploy (validação), ci (testes), issues (retrato)
├── .issues/                retrato local das issues do GitHub (make issues-pull; não versionado)
└── .github/                CI, esteiras reutilizáveis, templates de issue e PR, proteção da main
```
