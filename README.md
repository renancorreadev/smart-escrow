# Smart Escrow

Escrow tokenizado para banco: o comprador paga por Pix, a plataforma emite o mesmo valor em token BRL restrito no
contrato da negociação e, na liquidação (DvP), o BRL é queimado e o banco paga o detentor do recebível por Pix.

- Arquitetura, decisões e riscos: [`docs/architecture/README.md`](docs/architecture/README.md)
- Apresentação para o time: [`docs/tutoriais/arquitetura-smart-escrow.html`](docs/tutoriais/arquitetura-smart-escrow.html)
- Contratos e oráculos: [`blockchain/README.md`](blockchain/README.md)
- Laboratório: [`stack/README.md`](stack/README.md) (`make help`)

## Meta-repo

Este repositório junta a arquitetura, o laboratório e a integração. Cada serviço é um repositório próprio
`smart-escrow-<x>`, ligado aqui por submódulo e com a própria esteira (ADR 0021). Para trazer tudo:
`git clone --recurse-submodules`.

| Pasta | O que é |
| --- | --- |
| `blockchain/contracts` | contratos Solidity (Foundry), submódulo `smart-escrow-contracts` |
| `blockchain/oracles` | oráculos (futuro), um submódulo por oráculo |
| `services/` | microserviços do backend (futuro), um submódulo por serviço |
| `simulators/` | dublês de sistemas externos (banco) |
| `poc/` | provas de conceito (HSM) |
| `stack/` | infraestrutura do laboratório |
| `besu/` | rede Besu do laboratório |
| `docs/` | arquitetura, decisões, engenharia e tutoriais |
- Regras de engenharia: [`CLAUDE.md`](CLAUDE.md)
- Processo de design reutilizável: [`docs/engineering/processo-de-design.md`](docs/engineering/processo-de-design.md)

Status: desenho fechado e laboratório de pé; contratos e serviços ainda não implementados.
