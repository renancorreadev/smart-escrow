# 0023: Trunk-based com promoção de artefatos entre dev, homolog e prod

- Status: aceito (só dev ativo; homolog e prod desenhados)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D147–D153; ADR 0021 (meta-repo), ADR 0022 (ABI e deployments), ADR 0017 (DevSecOps)

## Contexto e problema

O sistema tem vários repositórios (meta-repo com submódulos) e uma parte que não tem rollback: contrato implantado
fica na chain. Cada ambiente tem a sua própria rede, com chainId, endereços e governança próprios. Faltava definir:
- como o código flui até produção;
- como se versiona;
- quais ambientes existem;
- quem libera cada um.

## Drivers da decisão

- O que foi testado em homolog é exatamente o que vai para prod.
- Trilha de auditoria de cada mudança (bancário): quem mudou, quem aprovou e o que foi liberado.
- Funcionar com squash, submódulos e a proteção de duas pessoas que já existe.

## Opções consideradas

- Branching: trunk-based; GitFlow clássico; uma branch por ambiente.
- Release: semver por repositório; mais o release do meta-repo como BOM.
- Promoção: build único e promoção de artefato; rebuild por ambiente.

## Decisão

- **Trunk-based (D147):** `main` sempre liberável; branches curtas (`feat/…`, `fix/…`, `chore/…`); PR com
  squash; o título do PR vira a mensagem do commit.
- **Conventional Commits (D148):** o título do PR segue `tipo(escopo): descrição`, conferido no CI. O
  release-please gera a versão (semver) e o changelog de cada repositório a partir do histórico.
- **Release como BOM (D149):** cada repositório tem a própria versão (`vX.Y.Z`). Uma tag do `smart-escrow`
  (`system-vX.Y.Z`) fixa os commits de todos os submódulos e publica a lista de materiais: qual versão de cada
  serviço vai junto.
- **Promoção de artefato (D150):** o build acontece uma vez; o mesmo artefato (imagem assinada, pacote de ABI) é
  promovido de dev para homolog e de homolog para prod pelos *GitHub Environments*.
- **Ambientes e aprovações (D151):**

  | | dev | homolog | prod |
  | --- | --- | --- | --- |
  | Rede | Besu QBFT do laboratório (`stack/besu`) | Besu QBFT dedicada | Besu permissionada do banco |
  | Aprovação no GitHub Environment | automática | 1 aprovação de outra pessoa | 1 aprovação de outra pessoa |
  | Contratos | deploy por script | deploy por script + verificação pós-deploy | Safe + Timelock (D118) |
  | Status | ativo | desenhado | desenhado |

  O Anvil não é ambiente: é a ferramenta de teste local (`forge test`, scripts).
- **Definição dos ambientes (D152):** em `deploy/environments/{dev,homolog,prod}/environment.yaml` no
  `smart-escrow`, sem segredos. Os segredos ficam no Vault de cada ambiente.
- **Correção urgente (D153):** a correção entra na `main` e vai por cherry-pick para uma `release/x.y`, criada a
  partir da tag só quando for preciso.

## Consequências

- **Boas:**
  - um fluxo só para todos os repositórios;
  - versão e changelog sem trabalho manual;
  - uma tag do `smart-escrow` diz exatamente o que roda em cada ambiente;
  - prod recebe o artefato testado.
- **Ruins / riscos aceitos:**
  - o release-please precisa de um GitHub App (ou token dedicado), porque o PR aberto com o token padrão do
    Actions não dispara os checks obrigatórios (P35);
  - homolog e prod com 1 aprovação, e não 2;
  - os runners do GitHub não alcançam o laboratório, então o deploy em dev roda no lab (ou num runner próprio).
- **Impacto:** `docs/engineering/git-workflow.md`, `docs/engineering/environments.md`, `deploy/environments/`,
  `.github/workflows/` (título de PR, BOM, release-please), Environments e configurações de merge nos repositórios.

## Links

ADR 0021, ADR 0022, ADR 0019 (ativação pausada), `../../engineering/git-workflow.md`,
`../../engineering/environments.md`.
