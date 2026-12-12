# Entregas (.issues)

**A fonte da verdade são as issues no GitHub (D163).** Conteúdo, status, marco, labels e PRs vinculados vivem lá.
Esta pasta guarda só um **retrato local**, gerado sob demanda para acompanhamento, e **não é versionada**: no Git
ficam só este README e o `repo.yml` de cada repositório.

| Onde ver | O quê |
| --- | --- |
| [Board do projeto](https://github.com/users/renancorreadev/projects/6) | status ao vivo, por coluna e por marco |
| Issues de cada repositório | conteúdo, ADRs (labels `adr:NNNN`), marco, PRs vinculados |
| `make issues-pull` → `.issues/INDEX.md` | o mesmo retrato no seu disco, por marco e por ADR |

## Gerar o retrato

```bash
make issues-pull
```

O comando baixa as issues dos repositórios listados em `.issues/*/repo.yml` e grava:

```text
.issues/
├── INDEX.md                                   progresso por marco e por ADR
└── smart-escrow-contracts/
    ├── repo.yml                               versionado: qual repositório baixar
    ├── m1-fundacao/0003-adr-0001-identityregistry.md
    └── …                                      uma pasta por marco, um arquivo por issue
```

O status de cada issue sai do próprio GitHub:

| Status | Quando |
| --- | --- |
| ⬜ a fazer | issue aberta, sem PR aberto que a cite |
| 🟡 PR aberto | issue aberta e um PR aberto a cita (`Closes #n`) |
| ✅ feita | issue fechada como concluída (merge do PR com `Closes #n`) |
| ⛔ fechada sem entrega | issue fechada como *not planned* |

Funciona sem token, porque os repositórios são públicos. Com `GH_TOKEN` no ambiente, o limite de chamadas da API
sobe.

## Criar e mudar uma entrega

Tudo pelo GitHub (site, `gh issue create` ou `gh issue edit`), nunca pelo retrato:

- **Título:** `[ADR-NNNN] - <entrega>`, com o ADR principal (D159). Épico: `[ROADMAP] - …`. Bug e achado de
  segurança: `[BUG] - …` e `[SEC] - …`.
- **Labels:** um `adr:NNNN` para cada ADR que a entrega implementa, o tipo (`contrato`, `seguranca`, `deploy`) e o
  marco (`marco:Mx`), além do milestone.
- **Corpo:** objetivo, funções, testes previstos com os nomes da matriz de rastreabilidade e definição de pronto. O
  template **Entrega de contrato** já traz essa estrutura.
- **Entrega:** o PR do serviço diz `Closes #n`. No merge, a issue fecha e o board a leva para *Done*.

## Segurança

As issues são públicas. Nada de dado pessoal, segredo ou detalhe de vulnerabilidade explorável: falha em código
implantado vai por security advisory privado (D157).
