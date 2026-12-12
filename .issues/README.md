# Entregas (.issues)

O desenvolvimento é rastreado em dois lugares que não divergem: aqui no repositório e nas issues do GitHub. **O arquivo é a fonte da verdade** (D155, D156); o GitHub é sincronizado a partir dele.

O progresso por marco e por ADR está em [INDEX.md](INDEX.md), que é gerado: não edite à mão. O quadro com status,
responsáveis e linha do tempo está no [board do GitHub Projects](https://github.com/users/renancorreadev/projects/6).

## Título das issues (D159)

No GitHub, toda issue começa pela decisão que ela implementa:

| Tipo | Título publicado | Exemplo |
| --- | --- | --- |
| entrega | `[ADR-NNNN] - <title>` | `[ADR-0009] - BrlToken` |
| épico | `[ROADMAP] - <title>` | `[ROADMAP] - Implementação dos contratos` |
| bug, achado de segurança (abertos no site) | `[BUG] - …`, `[SEC] - …` ou `[ADR-NNNN] - …` | `[SEC] - reentrância no settle` |

O prefixo é **gerado pelo script**, e não escrito no arquivo:
- o `title` do arquivo fica sem prefixo;
- o ADR do título é o **primeiro** da lista `adrs` (o ADR principal); os outros continuam como labels `adr:NNNN`.

O título do PR é outro: segue Conventional Commits (`feat(brl): …`), porque é dele que saem a versão e o changelog.

## Estrutura

```text
.issues/
├── INDEX.md                         gerado: progresso por marco e por ADR
├── smart-escrow-contracts/          um diretório por repositório do GitHub
│   ├── repo.yml                     repositório e marcos (viram milestones e labels marco:Mx)
│   ├── roadmap.md                   épico (a lista de issues é gerada)
│   ├── m1-fundacao/0002-base-compartilhada.md
│   ├── m2-ativos/…
│   └── inbox/                       issues criadas no site, importadas pelo sync
└── smart-escrow/                    issues do próprio meta-repo
```

## Uma issue

```markdown
---
id: contracts/brl-token          # estável; vira o marcador da issue no GitHub
number: 5                        # null até o sync criar a issue
title: "BrlToken"                # sem prefixo; no GitHub vira "[ADR-0009] - BrlToken"
milestone: M2                    # chave do repo.yml; a pasta precisa ser a do marco
labels: [contrato]
adrs: ["0009", "0016"]           # o primeiro é o principal (vai no título); todos viram labels adr:NNNN
depends_on: [contracts/base]     # ids de outras issues
status: todo                     # todo | in-progress | done (o sync atualiza)
pr: null                         # link do PR; obrigatório com status done
---

## Objetivo
…
```

## Ciclo de uma entrega

1. **Planejar:** criar o arquivo na pasta do marco, com `number: null`, e rodar `make issues-index`. O PR no `smart-escrow` passa pelo check `entregas (.issues)`.
2. **Publicar:** no merge, o `issues-sync` cria a issue, as labels e o marco no repositório, e devolve o número por PR (o arquivo é renomeado para `NNNN-slug.md`).
3. **Implementar:** o PR no repositório do serviço diz `Closes #n`. Com o PR aberto, o sync marca `in-progress`.
4. **Entregar:** no merge, a issue fecha, e o board a leva para *Done*. O `issues-notify` do repositório do serviço
   avisa o `smart-escrow` (D161), e em minutos o sync marca `done` com o link do PR, atualiza o épico e o `INDEX.md`,
   e abre o PR `chore(issues): …` com os arquivos.
5. **Fechar o marco:** o release-please gera a versão `vX.Y.Z`, e a BOM do sistema aponta para ela.

Uma issue aberta pelo site (bug, achado de segurança) é importada para `inbox/` no próximo sync. Depois disso ela é editada no arquivo: o que for mudado no site é sobrescrito.

## Comandos

| Comando | O que faz |
| --- | --- |
| `make issues-check` | valida front matter, marcos, ADRs, dependências e se o `INDEX.md` está em dia |
| `make issues-index` | regenera o `INDEX.md` |
| `python3 scripts/issues/issues.py render [pasta]` | grava o corpo publicado e as labels de cada issue (sync manual) |
| `python3 scripts/issues/issues.py sync` | sincroniza nos dois sentidos (precisa de `GH_TOKEN`; é o que o workflow roda) |

## Enquanto o segredo do sync não existe (P36)

O workflow `issues-sync` é pulado sem o segredo `ISSUES_SYNC_TOKEN`. Até lá:
- o `render` gera o corpo de cada issue;
- a issue é atualizada com `gh issue edit <n> --body-file … --add-label …`;
- o status é atualizado à mão no PR de bump do submódulo.

## Segurança

Nada sensível vai para estes arquivos: eles são públicos e viram issues públicas. Falha explorável em código implantado vai por security advisory privado do repositório, nunca por issue (D157).
