# Smart Escrow

Escrow tokenizado para banco: o comprador paga por Pix, a plataforma emite o mesmo valor em token BRL restrito no
contrato da negociação e, na liquidação (DvP), o BRL é queimado e o banco paga o detentor do recebível por Pix.

- Arquitetura, decisões e riscos: [`docs/architecture/README.md`](docs/architecture/README.md)
- Apresentação para o time: [`docs/tutoriais/arquitetura-smart-escrow.html`](docs/tutoriais/arquitetura-smart-escrow.html)
- Laboratório: [`stack/README.md`](stack/README.md) (`make help`)
- Regras de engenharia: [`CLAUDE.md`](CLAUDE.md)
- Processo de design reutilizável: [`docs/engineering/processo-de-design.md`](docs/engineering/processo-de-design.md)

Status: desenho fechado e laboratório de pé; contratos e serviços ainda não implementados.
