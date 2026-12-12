# Fluxo de trabalho no Git

Vale para o `smart-escrow` e para todo `smart-escrow-<x>` (ADR 0023).

## Branches

Trunk-based: a `main` está sempre liberável e protegida. Todo trabalho acontece numa branch curta, de horas a poucos
dias, aberta a partir da `main` e que volta por PR.

| Prefixo | Uso | Exemplo |
| --- | --- | --- |
| `feat/` | funcionalidade | `feat/identity-registry` |
| `fix/` | correção | `fix/settle-carencia` |
| `chore/`, `ci/`, `docs/`, `refactor/`, `test/` | manutenção, esteira, documentação, refatoração, testes | `ci/release-please` |
| `release/x.y` | só para correção urgente de uma versão já liberada (D153) | `release/1.4` |

Trabalho longo entra aos poucos, atrás de uma flag de configuração, e não numa branch que vive semanas.

## Pull request

- **Título no formato Conventional Commits (D148), conferido no CI:** `tipo(escopo): descrição`. O squash usa o
  título como mensagem do commit, e é dele que sai a versão.
  - tipos: `feat`, `fix`, `perf`, `refactor`, `docs`, `test`, `build`, `ci`, `chore`, `revert`;
  - `!` depois do tipo, ou `BREAKING CHANGE:` no corpo, sinaliza mudança incompatível (versão major). Em contrato,
    vale para ABI incompatível (ADR 0022);
  - exemplos: `feat(escrow): carência no settle (D133)`, `fix(ci): filtro do Slither`,
    `feat(abi)!: remove evento EscrowFunded`.
- **Issue ligada:** o corpo do PR diz `Closes #n` (o template já traz). A entrega nasce como issue no
  GitHub, que é a fonte da verdade da entrega; no merge, a issue fecha e o board a leva para *Done*. Não há PR para
  mudar status (D163, `.issues/README.md`).
- **Quem abre não aprova:** quem faz o último push e abre o PR não aprova. Aprova o outro code owner.
- **Merge:** sempre squash; a branch é apagada no merge.
- **Checks:** todos verdes. Falha de infraestrutura (rede, registro) é reexecutada; falha de código é corrigida
  num commit novo, nunca contornada.

## Versões e release

- **Por repositório:** semver `vX.Y.Z`, calculado pelo release-please a partir dos commits:
  - `feat` → minor;
  - `fix` e `perf` → patch;
  - `!` → major.
  
  O release-please mantém um PR de release aberto; o merge dele cria a tag, o release e o `CHANGELOG.md`.
- **Do sistema (BOM, D149):** a tag `system-vX.Y.Z` no `smart-escrow` fixa o commit de cada submódulo. O workflow
  de BOM publica o release com a lista de materiais: repositório, versão e commit de cada parte.

## Promoção entre ambientes (D150)

Um release gera os artefatos uma vez: imagem assinada e pacote de ABI. O mesmo artefato é promovido de dev para
homolog e de homolog para prod pelos *GitHub Environments*; a aprovação de cada ambiente fica registrada no
GitHub. Detalhes em `environments.md`.

## Correção urgente (D153)

1. Corrija na `main`, por PR, como qualquer mudança.
2. Se a versão em produção não puder receber tudo o que está na `main`: crie `release/x.y` a partir da tag em
   produção, faça cherry-pick da correção e libere `vX.Y.Z+1` dessa branch.
3. A `release/x.y` é protegida como a `main` e apagada quando a versão sair de produção.

## Submódulos (meta-repo)

Uma mudança num serviço é um PR no repositório dele. Depois do merge, um PR no `smart-escrow` move o ponteiro do
submódulo (`chore(deps): contracts → v1.2.0`), e a integração roda de novo com a versão nova.
