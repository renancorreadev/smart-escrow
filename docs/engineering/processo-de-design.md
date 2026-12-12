# Processo de design e engenharia de um sistema blockchain corporativo

Roteiro reutilizável, extraído do caminho que fizemos no Smart Escrow entre 2026-12-10 e 2026-12-12. Ele leva um
pedido de negócio até o primeiro PR de código, com design revisado, laboratório de pé, repositórios com esteira e
cada entrega rastreada.

| Parte | O que tem |
| --- | --- |
| [1. Método](#parte-1-o-método) | as etapas em ordem, cada uma com objetivo, skills do Andromeda, artefatos e critério de pronto |
| [2. Configuração de referência](#parte-2-configuração-de-referência) | o que copiar e configurar num projeto novo: arquivos, GitHub, segredos e ambientes |
| [3. Registro do Smart Escrow](#parte-3-registro-do-smart-escrow) | o que aconteceu em cada etapa e as decisões que saíram dela |
| [4. Lições](#parte-4-lições-para-o-próximo-projeto) | o que evitar e o que repetir |
| [Checklist](#checklist-para-começar-um-projeto-novo) | a lista para abrir um projeto novo |

> Status: AS-IS do processo seguido até o início da implementação dos contratos. Design, laboratório, base de
> engenharia, meta-repo, fluxo Git, ambientes e rastreio das entregas estão prontos; o produto continua TO-BE.

## Visão geral

```mermaid
flowchart LR
    subgraph D[Design]
        E0[0 Kickoff] --> E1[1 C1 Contexto]
        E1 --> E2[2 C2 Containers]
        E2 --> E3[3 Segurança]
        E3 --> E4[4 C3 e C4]
        E4 --> E5[5 Nomes]
        E5 --> E6[6 Sequências]
        E6 --> E7[7 Estados]
        E7 --> E8[8 ADRs]
        E8 --> E9[9 Dados]
        E9 --> E10[10 Revisão geral]
        E10 --> E11[11 LLD]
        E11 --> E12[12 Sincronização]
        E12 --> E13[13 Material do time]
        E13 --> E14[14 Revisão externa]
    end
    subgraph G[Engenharia]
        E15[15 Base de engenharia] --> E16[16 Laboratório]
        E16 --> E17[17 Meta-repo e esteiras]
        E17 --> E18[18 Fluxo Git e ambientes]
        E18 --> E19[19 Plano de entregas]
        E19 --> E20[20 Ciclo de uma entrega]
    end
    E14 --> E15
    E20 -->|próxima issue| E20
```

Três regras valem para todas as etapas:

- **Decisão sempre numerada** (D1, D2, …) na tabela do `docs/architecture/README.md`, com o motivo em uma linha.
  Quando uma decisão muda, a linha antiga ganha "substituída pela Dxx" e a nova entra no fim; nunca se reescreve a
  antiga.
- **Pergunta aberta também numerada:** pendência (P), hipótese (H), risco residual (R), item do LLD (OPEN,
  CONFLICT, PROP). Ninguém precisa lembrar de nada: o que não está decidido está escrito.
- **Escolha com formulário:** cada rodada de decisões vai ao usuário como formulário, com vantagem e desvantagem
  concretas por opção e uma recomendada. A resposta vira D numerada no mesmo dia.

## Parte 1: o método

### Etapa 0: kickoff e primeiras decisões

- **Objetivo:** transformar o pedido em requisitos e fixar as escolhas que mudam tudo o que vem depois.
- **Como:** um formulário de decisões com 6 a 8 perguntas (stack, custódia, o que é tokenizado, regra de
  liquidação, onde ficam as chaves, rede, estratégia de upgrade, notação dos diagramas). Inclua já a **pergunta do
  dinheiro**: como ele entra, onde fica, como sai e o que acontece quando dá errado.
- **Skills:** `solidity-architect`, `blockchain-architect`, `architecture-diagrams-as-code`.
- **Artefatos:** `docs/architecture/README.md` com as primeiras decisões e a estrutura de `docs/architecture/`
  (c4, uml, data, security, adr, tooling, validation).
- **Pronto quando:** stack, modelo de custódia, escopo on-chain e caminho do dinheiro estão decididos.

### Etapa 1: C1 Contexto, desenhado junto

- **Objetivo:** quem usa, quem é externo e onde está a fronteira do sistema.
- **Como:** desenhar em conjunto (lousa ou DSL) e perguntar sobre cada ator: quem assina o quê, quem custodia o quê,
  quem decide uma disputa, quem paga o gás.
- **Skills:** `architecture-c4-model` (ou `c4-model` para construir interativamente).
- **Artefatos:** view `C1-Contexto` em `c4/workspace.dsl`.
- **Pronto quando:** cada ator tem papel e canal, e a validação do Structurizr passa.

### Etapa 2: C2 Containers

- **Objetivo:** os deployables, os bancos, a mensageria e os contratos como containers.
- **Como:** decidir quantos deployables (e por quê), como o outbox publica, como os contratos são criados e
  atualizados. Separar as views por assunto (off-chain, on-chain, segurança, observabilidade, account abstraction),
  em vez de uma view gigante.
- **Skills:** `architecture-c4-model`, `blockchain-architect`.
- **Pronto quando:** toda seta tem protocolo e cada container tem um dono.

### Etapa 3: segurança e threat model

- **Objetivo:** os controles que um banco exige, antes de detalhar componentes.
- **Como:** cobrir OWASP API, ciclo de vida de credenciais, cofre de segredos e HSM, auditoria, logs, métricas e
  cadeia de suprimento. Fazer STRIDE por fronteira de confiança, com ativos, controle, dono, evidência e risco
  residual por ameaça. Discutir maker-checker e alçadas com exemplos concretos.
- **Skills:** `architecture-threat-modeling`, `blockchain-cybersecurity`, `blockchain-key-management`,
  `stride-analysis-patterns`.
- **Artefatos:** `security/threat-model.md` (DFD + tabela), views `C2-Seguranca` e `C2-Observabilidade`, riscos
  residuais R1… no README.
- **Pronto quando:** toda ameaça tem controle ou é risco aceito com prazo.

### Etapa 4: C3 Componentes e C4 Code

- **Objetivo:** a arquitetura hexagonal de cada serviço (ports, adapters, casos de uso) e o código do componente
  mais delicado (aqui, o tx-manager).
- **Skills:** `architecture-c4-model`, `architecture-uml`, `blockchain-transaction-manager`.
- **Pronto quando:** cada port tem um adapter, e o fluxo de nonce e idempotência fecha no diagrama de classes.

### Etapa 5: convenções de nomes

- **Objetivo:** vocabulário único antes de escrever sequências e código.
- **Como:**
  - **Idioma:** documentação em português; tudo que vira código (rotas, campos, eventos, enums, funções, tópicos)
    em inglês.
  - **Comentários de código também em inglês**, escritos corretamente:
    - NatSpec, comentários de linha e de bloco;
    - mensagens de `assert` e `require`;
    - comentários de configuração (`foundry.toml`, workflows, scripts).

    Português fica só no que é lido fora do código: `docs/`, `.issues/`, PRs, issues e templates de issue.
  - **Nomes de negócio** aprovados pelo usuário, com glossário.
  - **Rotas** no plural, com sub-recurso em vez de verbo.
- **Artefatos:** seção "Convenções de nomes" no README, tabela de rotas e `glossary.md`.
- **Pronto quando:** nenhum termo tem dois nomes.

### Etapa 6: diagramas de sequência

- **Objetivo:** os fluxos de ponta a ponta com erro, timeout, retry e reconciliação, e não só o caminho feliz.
- **Skills:** `architecture-sequence-diagrams`.
- **Artefatos:** `uml/sequence/01…` (criação, atestação, reconciliação de nonce, pagamento e liquidação, disputa e
  reembolso).
- **Pronto quando:** cada sequência valida no Mermaid e cada `alt` de erro termina num estado conhecido.

### Etapa 7: máquinas de estados e invariantes

- **Objetivo:** o ciclo de vida das entidades e as propriedades que nunca podem ser quebradas.
- **Como:** um diagrama de estados para a entidade on-chain, outro para a off-chain e um para a transação. Cada
  invariante tem ID, ameaças cobertas e o teste que a prova. As perguntas de regra de negócio que surgirem viram
  decisões (prazo, quem pode reembolsar, o que a pausa bloqueia).
- **Skills:** `architecture-state-machine`, `solidity-architect`.
- **Artefatos:** `uml/state/*.mmd` e `security/invariants.md` (I-C on-chain, I-O off-chain).
- **Pronto quando:** toda transição tem guarda e toda invariante tem teste previsto.

### Etapa 8: ADRs

- **Objetivo:** congelar as decisões estáveis com contexto, alternativas e consequências.
- **Como:** formato MADR, um ADR por tema, e não um por decisão. O índice liga cada ADR às decisões D do README.
  Para mudar uma decisão aceita, escreve-se um ADR novo e o antigo ganha só a linha de status.
- **Skills:** `architecture-decision-records`.
- **Artefatos:** `adr/NNNN-*.md` e `adr/README.md`.

### Etapa 9: modelo de dados

- **Objetivo:** coleções ou tabelas com chave, índice único, classificação de dados e TTL. Separar estado de
  negócio, estado transacional, idempotência, outbox e inbox, checkpoints e auditoria.
- **Skills:** `architecture-data-modeling`, `idempotency-patterns`.
- **Artefatos:** `data/model.dbml`, `data/kafka-topics.md` (chave de partição, ACL, retenção) e `data/README.md`
  (classificação e DFD de informação).
- **Pronto quando:** cada regra de idempotência é um índice único, e não só uma intenção.

### Etapa 10: revisão geral

- **Objetivo:** ler tudo de uma vez procurando contradição entre artefatos.
- **Artefatos:** `review/AAAA-MM-DD-revisao-geral.md` com achados numerados (R-01…), cada um corrigido ou virando
  decisão.
- **Pronto quando:** nenhum achado fica sem destino.

### Etapa 11: LLD dos contratos

- **Objetivo:** especificar cada função antes do Solidity: checks, leituras, escritas, chamadas, eventos e reverts.
- **Como:**
  1. Ler todos os artefatos anteriores e montar o inventário de contratos.
  2. Listar o que não está decidido como CONFLICT (artefatos se contradizem), OPEN (falta decisão) e PROP
     (proposta minha), num formulário de decisões por rodada.
  3. Desenhar por grupo de funções, nesta ordem: deploy e criação; fluxos de valor; caminhos de exceção
     (disputa, reembolso, devolução); governança; contratos satélites; smart account e paymaster.
  4. Fechar os catálogos: funções, storage (ERC-7201), constantes, eventos, erros, controle de acesso, transições
     de estado, grafo de chamadas e **rastreabilidade para testes** (requisito → nó do fluxo → erro → nome do teste
     → invariante). É dessa matriz que saem as issues da etapa 19.
  5. Relatório de cobertura com a ordem de implementação.
- **Skills:** `solidity-low-level-design`, `solidity-architect`, `solidity-upgradeability`,
  `architecture-state-machine`.
- **Artefatos:** `docs/lld/` **no repositório dos contratos** (README, inventário, `decisions-open.md`, `catalogs/`,
  `flows/<contrato>/<função>.mmd` + `.md`, `validation/coverage-report.md`). Antes de existir o repositório dos
  contratos, ele pode nascer no principal; na extração, ele muda junto (D164).
- **Pronto quando:** toda função tem fluxo e especificação, e o que sobrar como OPEN tem dono.
- **Atenção:** o LLD muda o modelo de negócio. Aqui ele trouxe o token BRL, as smart accounts e o paymaster. Isso
  não é desvio: é a etapa em que os detalhes revelam o que o desenho geral escondia.

### Etapa 12: sincronização

- **Objetivo:** levar as mudanças do LLD de volta para C4, sequências, modelo de dados, threat model, invariantes e
  ADRs.
- **Como:** uma pendência única ("artefatos defasados") listando o que mudou. Ela só fecha quando todos os
  validadores passam.
- **Pronto quando:** `npm --prefix docs/architecture/tooling run check` e a validação do Structurizr passam, e o
  README não cita nada que não exista.

### Etapa 13: material para o time

- **Objetivo:** explicar o desenho para quem não participou, inclusive a área de negócio.
- **Como:** uma página interativa no Preview (Kit Andromeda) que segue um caso concreto de ponta a ponta, com
  simulador, cenários de ataque, quiz e o que **ainda não** está coberto.
- **Artefatos:** `docs/tutoriais/arquitetura-<projeto>.html`.

### Etapa 14: revisão externa independente

- **Objetivo:** outro olhar sobre o desenho, de preferência de outro agente ou de outra pessoa, sem o contexto da
  conversa.
- **Como:**
  1. Conferir cada crítica contra os artefatos: parte dela costuma já estar resolvida.
  2. Separar o que muda o desenho, o que está desatualizado e o que é discordância.
  3. Levar as decisões ao usuário num formulário.
  4. Registrar as decisões, os ADRs novos, as invariantes e as ameaças.
- **Pronto quando:** cada ponto da revisão virou decisão, pendência ou discordância justificada.

### Etapa 15: base de engenharia

- **Objetivo:** o projeto pronto para receber código, com qualidade e segurança desde o primeiro commit.
- **Como:**
  1. **Toolchain por formulário, com pesquisa.** Versão do solc conferida no `docs/bugs.json` do Solidity, a última
     estável do OpenZeppelin, o EntryPoint compatível com a smart account escolhida e a `evm_version` **igual à da
     rede-alvo**. Confira o genesis da rede: aqui o Besu estava em London enquanto o compilador ia para Osaka.
  2. **Dependências como submódulos fixados por tag** (`forge install …@vX.Y.Z`), com remappings explícitos.
  3. **`foundry.toml` com perfis** (`default`, `ci`, profundo), relatórios de gás e cobertura.
  4. **`CLAUDE.md`** com as regras do projeto: fluxo, comandos de qualidade, definição de pronto, o que nunca
     fazer (broadcast fora do dev, segredo no Git).
  5. **`Makefile` com os mesmos gates do CI**, todos rodando no sandbox: `make check` local = CI.
  6. **CI desde o primeiro commit:** gitleaks com regras do projeto (chave de nó, keyfile), semgrep, shellcheck,
     validação dos diagramas e do compose, Foundry (fmt, lint, build, test, coverage, Slither). Actions fixadas
     por SHA, permissões mínimas, um summary por job e um resumo consolidado (`.github/scripts/ci_summary.py`).
  7. **Dois code owners e proteção da `main`:** `CODEOWNERS` por área crítica e `branch-protection.json`
     versionado, aplicado por script **depois** do primeiro CI verde, porque o check precisa existir antes de ser
     exigido.
- **Skills:** `solidity-configuration`, `solidity-ci-cd`, `solidity-code-style`, `solidity-security`,
  `blockchain-quality-ci`, `java-supply-chain-security`.
- **Artefatos:** `CLAUDE.md`, `foundry.toml`, `Makefile`, `.github/workflows/ci.yml`, `.github/scripts/`,
  `.github/CODEOWNERS`, `.github/branch-protection.json`, `.gitleaks.toml`, `.semgrepignore` e
  `docs/setup-report.md` no repositório dos contratos (versões, motivos e bugs conhecidos).
- **Pronto quando:** `make check` passa no sandbox, o CI fica verde e a `main` só aceita PR aprovado pelo outro
  code owner.

### Etapa 16: laboratório de infraestrutura

- **Objetivo:** todos os sistemas do C2 rodando localmente com os mesmos controles de produção, para testar de
  ponta a ponta sem depender de ninguém.
- **Como:**
  1. **Uma pasta por serviço em `stack/`** (compose, configuração, scripts e testes), juntadas por `include` em
     `stack/compose.yaml`. Imagens com tag fixa, portas só em `127.0.0.1`.
  2. **mTLS em tudo**, com uma CA de laboratório gerada por script. O CN do certificado é a identidade no Kafka
     (ACL), no Vault (auth `cert`) e nos simuladores.
  3. **Configuração por scripts idempotentes** (mongosh, vault, kafka-acls): rodar de novo nunca quebra.
  4. **Dublês dos sistemas externos** em `stack/simulators/` (aqui, o banco: Pix, conciliação, payout, MED, KYC).
  5. **Rede blockchain do laboratório** com a mesma tecnologia de produção (Besu QBFT, 4 validadores) e um
     script que confere a EVM (`check-evm.sh`: `PUSH0`, `MCOPY`, precompiles).
  6. **Provas de conceito das incógnitas** em `poc/` (aqui, assinatura secp256k1 no HSM via PKCS#11), com
     verificação independente.
  7. **Testes de fumaça** de cada serviço (`stack/tests/`) e um alvo `make lab-smoke`.
- **Skills:** `solidity-enterprise`, `blockchain-besu-enterprise`, `blockchain-key-management`,
  `blockchain-cybersecurity`.
- **Artefatos:** `stack/`, `poc/`, ADR do laboratório e decisões de infraestrutura no README.
- **Pronto quando:** `make lab-smoke` passa, a EVM da rede confere com o compilador e a PoC está provada.

### Etapa 17: meta-repo e esteiras

- **Objetivo:** cada serviço com repositório, esteira e aprovações próprias, sem perder a visão do sistema.
- **Como:**
  1. **Um repositório por serviço** (`<projeto>-<servico>`), ligado ao repositório principal por submódulo. O
     principal guarda a arquitetura **do sistema** (C4, ADRs, decisões D, threat model), o laboratório e a
     integração. **Cada serviço leva a própria documentação** em `docs/` (LLD, revisões de segurança, toolchain),
     para que uma entrega seja um PR só (D164).
  2. **Estrutura do principal pelo critério "onde o código executa":** `blockchain/` só para código on-chain;
     `services/` para tudo que é processo off-chain (microserviços, oráculos), um submódulo por serviço; `stack/`,
     `poc/`, `deploy/`, `scripts/`, `docs/`, `.issues/`.
  3. **Extração com histórico** quando um projeto nasce dentro do principal (`scripts/repos/extract-*.sh`).
  4. **Esteiras como workflows reutilizáveis** no principal (`reusable-security.yml`, `reusable-foundry.yml`,
     `reusable-pr-title.yml`, `reusable-docs.yml` para os diagramas do `docs/` do serviço), chamados pelos serviços **fixados por SHA** e com o mesmo `ci-ref`. Corrigir um gate
     é um bump de SHA, revisado em cada serviço.
  5. **Integração no principal:** o CI valida cada submódulo no commit em que ele está fixado.
  6. **ABI e endereços como pacote versionado** publicado pela esteira dos contratos; o serviço nunca lê o
     código Solidity.
  7. **Ponteiro do submódulo é sempre um commit fixo.** Atualizar é um PR `chore(deps): <servico> -> <sha>`, feito
     no release do sistema ou quando a integração precisa da versão nova; **não a cada entrega** (D164).
- **Skills:** `solidity-ci-cd`, `blockchain-quality-ci`, `architecture-decision-records`.
- **Artefatos:** `.gitmodules`, `services/README.md`, `blockchain/README.md`, workflows reutilizáveis, ADR do
  meta-repo e ADR da distribuição de ABI.
- **Pronto quando:** o repositório do serviço tem CI verde chamando os reutilizáveis, o principal integra o
  submódulo e as duas `main` estão protegidas.

### Etapa 18: fluxo Git, versões e ambientes

- **Objetivo:** um processo profissional de entrega, mesmo antes de existir homologação e produção.
- **Como:**
  1. **Trunk-based:** `main` sempre liberável, branches curtas por tipo, squash e branch apagada no merge.
  2. **Conventional Commits no título do PR**, conferido no CI. O squash usa o título, e dele saem versão e
     changelog (release-please por repositório).
  3. **Release do sistema como BOM:** a tag `system-vX.Y.Z` no principal lista o commit e a tag de cada submódulo.
  4. **Ambientes em arquivo:** `deploy/environments/{dev,homolog,prod}/environment.yaml`, sem segredos e validados
     no CI (regras de promoção, aprovação, dados sintéticos, chainId único).
  5. **GitHub Environments:** dev sem aprovação; homolog e prod com 1 aprovação e `prevent_self_review`.
  6. **Promover o mesmo artefato** de dev para homolog e prod; correção urgente na `main` primeiro e
     `release/x.y` só quando prod não pode receber a `main`.
- **Skills:** `solidity-ci-cd`, `solidity-deployment`, `architecture-decision-records`.
- **Artefatos:** ADR de fluxo e ambientes, `docs/engineering/git-workflow.md`, `docs/engineering/environments.md`,
  `deploy/environments/`, `scripts/deploy/validate_environments.py`, `scripts/release/bom.sh`, workflows
  `release-please.yml`, `release-bom.yml` e `reusable-pr-title.yml`.
- **Pronto quando:** o check de título é obrigatório nos repositórios, os ambientes existem no GitHub e o
  validador passa no CI.

### Etapa 19: plano de entregas e rastreio

- **Objetivo:** ver por etapas o que está sendo entregue, com um PR por entrega e nenhum PR mecânico.
- **Como:**
  1. **Formulário de plano:** estratégia de fatiamento (por dependência ou fatia vertical), o que fica para depois,
     tamanho do PR, profundidade de testes e revisão de segurança.
  2. **Marcos (milestones) por fase** e **uma issue por entrega**, criadas no GitHub, com as funções do LLD, os
     testes previstos da matriz de rastreabilidade (com os nomes exatos) e a definição de pronto.
  3. **A issue no GitHub é a fonte da verdade (D163):** conteúdo, status, marco, labels e PRs. Título
     `[ADR-NNNN] - <entrega>` com o ADR principal; labels `adr:NNNN` para os demais ADRs e `marco:Mx`.
  4. **Retrato local sob demanda:** `make issues-pull` baixa as issues e gera o `.issues/` (um arquivo por issue e o
     `INDEX.md` por marco e por ADR). Esse retrato **não é versionado**: no Git ficam só o README e os `repo.yml`.
  5. **Board do GitHub Projects** com as automações nativas, **épico fixado** por repositório, templates de issue
     (entrega, bug, achado de segurança) e de PR com `Closes #n`. Falha explorável em código implantado vai por
     security advisory privado.
- **Skills:** `solidity-low-level-design` (matriz de rastreabilidade), `solidity-testing`, `btt`.
- **Artefatos:** issues, milestones, labels e board no GitHub; `.issues/README.md` e `repo.yml`;
  `scripts/issues/issues.py`; `.github/ISSUE_TEMPLATE/`, `.github/pull_request_template.md`.
- **Pronto quando:** as issues do primeiro marco existem com título, labels e milestone, e `make issues-pull` gera o
  retrato.
- **Não faça:** gravar status em arquivo versionado. No Smart Escrow isso chegou a exigir cinco PRs por entrega
  (código, documentação, dois de sync e o ponteiro) até virar a D163.

### Etapa 20: ciclo de uma entrega

O laço que se repete para cada issue, do primeiro contrato ao último serviço. **Resultado: um PR só, no repositório
do serviço** (D163, D164).

0. **Ler a issue no GitHub** (`gh issue view <n>`): ela é a fonte da verdade da entrega.
1. **Branch no repositório do serviço** (`feat/<escopo>`), a partir da `main` atualizada.
2. **Carregar só as skills do passo:**
   - contratos: `solidity-development`, `solidity` e `develop-secure-contracts`;
   - testes: `solidity-testing`, `foundry` e `btt`.
3. **Conferir o LLD** da função (`docs/lld/` do serviço). Uma divergência é corrigida no LLD no mesmo PR, com o
   motivo, antes do código. Se ela for de sistema (afeta outro serviço, governança ou um ADR), vira uma D no principal.
4. **Árvore BTT e testes** com os nomes da matriz de rastreabilidade, e fuzz nos parâmetros de valor e de tempo.
5. **Implementar a menor mudança** que faz os testes passarem, com NatSpec e comentários em inglês correto.
6. **Gates no sandbox:** fmt, lint, build, test, coverage e Slither.
7. **Revisão de segurança do diff**, numa etapa separada da implementação:
   - `differential-review` e `solidity-auditor`;
   - `fp-check` para cada suspeita;
   - cada achado confirmado ganha um teste de regressão;
   - o relatório vai em `docs/security/reviews/` do serviço, no mesmo PR.
8. **PR** com título Conventional e `Closes #n`: código, testes, LLD e revisão juntos. O CI passa e o outro code
   owner aprova; merge com squash. A issue fecha sozinha, e o board a leva para *Done*.
9. **Nada mais por entrega:** sem PR de status e sem bump de submódulo. O ponteiro é movido no release do sistema.
10. **Fim do marco:**
    - o release-please gera a versão;
    - no fim do núcleo há uma auditoria independente (`audit-context-building`, `entry-point-analyzer`,
      `spec-to-code-compliance`, `variant-analysis`, `mutation-testing`);
    - deploy só no dev (`solidity-deployment`).

## Parte 2: configuração de referência

O que fazer, nesta ordem, para que um projeto novo nasça com a mesma configuração do Smart Escrow. Os caminhos são
os deste repositório, prontos para copiar e adaptar.

### 2.1 Contas e papéis no GitHub

| Papel | Conta | Faz | Não faz |
| --- | --- | --- | --- |
| Admin e aprovador | dona dos repositórios (aqui `renancorreadev`) | aplica proteção, ambientes e segredos; aprova PRs | aprovar o próprio PR |
| Autor | segunda conta, colaboradora com escrita (aqui `trazorCripto`) | abre branches e PRs | administrar o repositório |

O GitHub não deixa aprovar o próprio PR, e a proteção exige o code owner que não fez o último push. Duas contas
tornam o maker-checker real desde o laboratório. No Andromeda, `ghctl <projeto> --as <conta>` escolhe a conta por
comando.

### 2.2 Configuração de cada repositório

| Item | Valor | Como |
| --- | --- | --- |
| Merge | só squash; título do commit = título do PR; mensagem = corpo do PR; apagar branch no merge | `gh api -X PATCH repos/<dono>/<repo>` com `allow_squash_merge`, `squash_merge_commit_title=PR_TITLE`, `squash_merge_commit_message=PR_BODY`, `delete_branch_on_merge` |
| Proteção da `main` | `.github/branch-protection.json` versionado (abaixo) | `.github/scripts/protect-main.sh`, **depois** do primeiro CI verde |
| Code owners | `.github/CODEOWNERS` com as duas contas por área crítica | arquivo no repositório |
| Ambientes | `dev` (só branches protegidas); `homolog` e `prod` (1 revisor, `prevent_self_review: true`) | `gh api -X PUT repos/<dono>/<repo>/environments/<nome>` |
| Templates | `.github/ISSUE_TEMPLATE/` (entrega, bug, segurança, `config.yml` sem issue em branco) e `pull_request_template.md` | arquivos no repositório |
| Labels | `contrato`, `seguranca`, `deploy`, `epico`, `adr:NNNN`, `marco:Mx` | `gh label create` na criação do repositório |
| Título das issues | `[ADR-NNNN] - <título>` com o ADR principal; `[ROADMAP]`, `[BUG]`, `[SEC]` (D159) | escrito direto no GitHub; os templates já trazem o prefixo |

### 2.3 Board do GitHub Projects (um por projeto)

1. Pelo site, na conta dona: **Projects → New project**, modelo *Team planning* ou *Board*. Ele já traz Status,
   Priority, Size, Iteration e as visões Backlog, Board e Roadmap.
2. Em cada repositório: **Projects → Link a project**.
3. **Add item → Add items from repository** para as issues que já existem.
4. **Workflows** nativos:
   - *Auto-add to project* (repositório principal das entregas; um por projeto no plano gratuito);
   - *Item added* → Todo;
   - *Item closed* → Done;
   - *Pull request merged* → Done;
   - *Item reopened* → In progress.
5. **Settings → Manage access:** a segunda conta com **Write**. O acesso vale na hora, sem convite para aceitar.
6. Visões por Status (board), por Milestone (tabela, com as labels `adr:*`) e Roadmap por Milestone.

Projeto de conta pessoal só aceita automação pela API com token clássico de escopo `project`; o fine-grained e o
GitHub App só servem para projeto de organização. Por isso as automações são as nativas, e "Em andamento" é movido
à mão (o `make issues-pull` mostra 🟡 quando há PR aberto citando a issue).

Campos da proteção (`branch-protection.json`):

```json
{
  "required_status_checks": { "strict": true, "checks": [{ "context": "titulo do PR / conventional commits" }] },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": 1,
    "require_code_owner_reviews": true,
    "dismiss_stale_reviews": true,
    "require_last_push_approval": true
  },
  "required_linear_history": true,
  "required_conversation_resolution": true,
  "allow_force_pushes": false,
  "allow_deletions": false
}
```

A lista `checks` leva **todos** os jobs obrigatórios, pelo nome exato que aparece no PR. No Smart Escrow:

| Repositório | Checks obrigatórios |
| --- | --- |
| principal | título do PR, gitleaks, semgrep, diagramas e documentação, stack do laboratório, simulador do banco, PoC do HSM, contratos (integração) |
| serviço de contratos | título do PR, gitleaks, semgrep, foundry (fmt, lint, build, test, coverage, slither) |

Renomear um job sem atualizar a proteção trava todos os PRs: o check antigo fica esperando para sempre.

### 2.4 Segredos

| Segredo | Onde | Para quê | Permissões |
| --- | --- | --- | --- |
| `RELEASE_PLEASE_TOKEN` | cada repositório | PR de release que dispara os checks | GitHub App com Contents e Pull requests RW |

Não há token para as issues: elas são criadas no GitHub, e o retrato local (`make issues-pull`) lê a API pública
sem credencial (D163). O `GITHUB_TOKEN` do Actions não serve para o release-please: um PR aberto com ele não dispara
os checks obrigatórios. Os workflows que dependem de segredo **pulam com aviso no summary** quando ele
não existe, em vez de falhar. O token nunca é colado no chat nem num arquivo.

### 2.5 Arquivos para copiar num projeto novo

| Arquivo | O que adaptar |
| --- | --- |
| `CLAUDE.md` | nome do projeto, fluxo, comandos de qualidade, definição de pronto |
| `Makefile` | nome do container do sandbox e caminhos dos projetos |
| `.github/workflows/ci.yml` | jobs do que existe no projeto; manter os nomes iguais aos da proteção |
| `.github/workflows/reusable-*.yml` | nada (são genéricos); os serviços chamam por SHA, inclusive o `reusable-docs.yml` para o `docs/` de cada um |
| `docs/README.md` em cada serviço (como o `smart-escrow-contracts/docs/README.md`) | as pastas de documentação do serviço |
| `.github/workflows/{release-please,release-bom}.yml` | nada além do nome do repositório nas mensagens |
| `.github/scripts/{ci_summary.py,protect-main.sh}` | repositório padrão no `protect-main.sh` |
| `.github/{CODEOWNERS,branch-protection.json}` | contas e áreas críticas; lista de checks |
| `.github/ISSUE_TEMPLATE/`, `.github/pull_request_template.md` | links do advisory e do índice |
| `.gitleaks.toml`, `.semgrepignore` | regras específicas (chaves de nó, keyfiles) |
| `release-please-config.json`, `.release-please-manifest.json` | componente e separador da tag |
| `scripts/release/bom.sh`, `scripts/deploy/validate_environments.py`, `scripts/issues/issues.py`, `scripts/ci/test-pr-title.sh` | nada |
| `deploy/environments/*/environment.yaml` | chainId, RPC, aprovações, origem dos artefatos |
| `.issues/README.md`, `.issues/<repo>/repo.yml` e o trecho `/.issues/*` do `.gitignore` | os repositórios do projeto |
| `docs/architecture/` (estrutura e `tooling/`) | conteúdo do projeto; os validadores vêm prontos |
| `docs/engineering/{git-workflow,environments}.md` | nomes dos repositórios e ambientes |

### 2.6 Ordem de configuração de um repositório de serviço

1. Criar o repositório `<projeto>-<servico>` (dono: a conta admin) e dar escrita à conta autora.
2. Ligá-lo como submódulo no principal (`services/<servico>` ou `blockchain/contracts`).
3. CI chamando os workflows reutilizáveis do principal por SHA; templates; `CODEOWNERS`; release-please.
4. Primeiro PR com o CI verde; então aplicar `branch-protection.json` e a configuração de merge.
5. Ambientes, `RELEASE_PLEASE_TOKEN` e o link com o board do projeto.
6. Labels (`adr:*`, `marco:*`, tipos), milestones e as issues do primeiro marco, criadas no GitHub; no principal, um
   `.issues/<projeto>-<servico>/repo.yml` para o `make issues-pull` incluir o repositório.

## Parte 3: registro do Smart Escrow

| Etapa | O que aconteceu | Saídas |
| --- | --- | --- |
| 0 | Pedido: escrow tokenizado para banco, com MongoDB, HSM local, Kafka, hexagonal, mensageria e idempotência sem problema de nonce. Formulário com stack, custódia, tokenização, DVP, HSM, rede, upgrade e notação | Java + Spring Boot + Web3j, não custodial, NFT de posição, SoftHSM2, Anvil, UUPS + timelock, Structurizr + Mermaid |
| 1 | C1 desenhado junto. O HSM assina como settler e attestor; conta bolsão fiat; NFT é o recebível do vendedor; Safe + Timelock; árbitro com NFT travado; qualquer um reembolsa depois do prazo; taxa em bps | view `C1-Contexto` |
| 2 | C2 com multi-módulo, outbox por polling, factory + clone por escrow, NFT UUPS | views C2 |
| 2b | O Andromeda corrigiu a renderização de diagramas; C1, C2 e C3 foram redesenhados e a lousa ficou de lado | `workspace.dsl` como fonte única |
| 3 | Segurança de banco: OWASP API, credenciais, Vault + HSM, auditoria, logs, métricas e supply chain. Voucher EIP-712, CREATE2, Keycloak endurecido em realms separados, autorização fina na aplicação, maker-checker com passkey acima de R$ 50.000, auditoria encadeada com âncora, LGTM, SBOM + SCA, duas aprovações + CODEOWNERS | D27–D45, threat model, R1–R4 |
| 4 | C3 hexagonal de cada serviço e C4 Code do tx-manager | views C3, `uml/class/` |
| 5 | Nomes revistos: "perna" e "obrigação" viraram **Negociação** e **Contrapartida**; rotas e código em inglês | convenções, glossário |
| 6 | Sequências de criação, atestação com alçada, reconciliação de nonce, depósito e liquidação, disputa e reembolso | `uml/sequence/01–05` |
| 7 | Estados e invariantes. Regras: prazo para cumprir, aceite do vendedor, quem liquida, arbitragem de 24 dias, reembolso liberado na pausa, árbitro fixado no voucher | D44, D51–D56, I-C e I-O |
| 8 | ADRs 0001–0008 | `adr/` |
| 9 | Modelo de dados no MongoDB e tópicos Kafka com papel conferido por tópico | D57, `data/` |
| 10 | Revisão geral: 10 achados, 7 corrigidos e 3 decididos (dupla assinatura no registro de passkeys, recebível condicionado com trava de 3 dias, reemissão de voucher) | D59–D61 |
| 11 | LLD com rodadas de CONFLICT, OPEN e PROP. Pausa global na factory, `hasRole` no AccessManager, taxa fixada na criação, teto de 1%, revogação de voucher, árbitro substituto. **Virada do modelo:** Pix → reais congelados → token BRL restrito emitido no escrow → queima e Pix ao detentor. Smart account Safe com passkey, ERC-4337, paymaster verifying, recuperação em 3 dias. Bootstrap de deploy, devolução *pull*, `grantDelay`, catálogos completos | D62–D112, `solidity/` |
| 12 | Sincronização de C4, sequências, dados e threat model (P26 fechada); ADRs 0009–0015 | 15 ADRs |
| 13 | Página de apresentação para o time | `docs/tutoriais/arquitetura-smart-escrow.html` |
| 14 | Revisão externa (nota 8,5/10). Corrigido o erro de premissa do Pix (MED). Entraram carência antes do settle, prova de conciliação tipada, lastro diário, fencing token, ledger na fase financeira, factory nascendo pausada, patrocínio de 5 min com teto diário, controles de recuperação, DevSecOps no 1º commit e beacon por grupo | D113–D122, ADRs 0016–0019, P27–P29 |
| 15 | Base Foundry por formulário: solc 0.8.39, Osaka, pipeline legado, OpenZeppelin 5.7.0, forge-std 1.17.0, EntryPoint v0.7.0. CI com gitleaks, semgrep, Slither e summary por gate; segunda conta GitHub como code owner; `main` protegida | D130, D139, `setup-report.md`, `CLAUDE.md`, `Makefile` |
| 16 | Laboratório com MongoDB, Kafka, Vault, Keycloak, mTLS em tudo, simulador do banco e PoC do HSM provada com 200 assinaturas. A rede Besu estava em London e foi recriada em Osaka com chaves novas, depois que as antigas foram para o repositório público | D123–D129, D132, D134, D138, ADR 0020, P29 e P30 |
| 17 | Monorepo virou meta-repo: contratos extraídos com histórico para `smart-escrow-contracts`, workflows reutilizáveis fixados por SHA, `stack/` com Besu e simuladores, `services/` com uma pasta por serviço, oráculos fora de `blockchain/` | D140–D146, ADRs 0021–0022 |
| 18 | Trunk-based, Conventional Commits conferidos no CI, release-please, BOM do sistema, ambientes dev/homolog/prod em arquivo e no GitHub (1 aprovação em homolog e prod) | D147–D153, ADR 0023 |
| 19 | Plano dos contratos por dependência, um PR por contrato e o paymaster depois do núcleo. Marcos M1–M5, issues #2–#13 e épico #14 fixado, títulos `[ADR-NNNN] - …`, board do Projects. Primeiro com o `.issues/` como fonte e sync nos dois sentidos; ao ver que isso gerava até cinco PRs por entrega, a issue no GitHub virou a fonte e o `.issues/` um retrato local | D154–D163, P36, P37 |

## Parte 4: lições para o próximo projeto

### Sobre o processo

- **Feche a premissa de negócio antes do LLD.** O modelo de pagamento (token BRL) só apareceu no LLD e obrigou a
  reescrever sequências, dados e threat model. No próximo projeto, pergunte na etapa 0: "como o dinheiro entra, onde
  ele fica e como ele sai, inclusive quando dá errado?".
- **Valide premissas regulatórias cedo.** "Pix não tem estorno" estava errado (MED). Toda frase do tipo "X é
  definitivo" ou "X não pode falhar" merece uma checagem explícita.
- **Faça a revisão externa antes do LLD também, e não só no fim.** Ela custa pouco e acha premissas erradas.
- **Formulário de decisões por rodada, com uma recomendada.** Acelera muito e deixa o motivo registrado.
- **Nomes de negócio cedo.** Trocar "perna" por "contrapartida" depois de cinco artefatos custou uma rodada inteira.
- **Separe o "desenho alvo" do "MVP".** O desenho completo continua sendo o alvo; a implementação entra em fases.
- **Decida a estrutura de repositórios antes do primeiro código.** Passar de monorepo para meta-repo depois da
  base pronta custou a extração com histórico, o remapeamento do CI e quatro PRs de reorganização.
- **Defina o idioma dos comentários antes do primeiro código.** No Smart Escrow, a regra dizia "código em inglês",
  mas não falava dos comentários; o primeiro PR de contrato saiu com NatSpec em português e teve de ser refeito.
  Regra: comentários, NatSpec, mensagens de `assert` e comentários de configuração em inglês correto; português só
  em `docs/`, `.issues/`, PRs e issues.
- **A matriz de rastreabilidade do LLD vira o backlog.** Com os nomes dos testes já definidos, cada issue nasce com
  a definição de pronto escrita.
- **Dado vivo tem um dono só.** Status de issue muda sozinho quando um PR abre ou faz merge. Copiá-lo para um
  arquivo versionado com a `main` protegida transforma cada mudança num PR. No Smart Escrow chegou a cinco PRs por
  entrega até a D163. Regra: o GitHub guarda o estado, e o repositório guarda o que só ele tem (código, ADRs, LLD).
  Antes de automatizar uma sincronização, pergunte qual lado é a fonte e se o outro precisa mesmo existir.
- **Separe o que é conteúdo do que é mecânico.** Só conteúdo (código, testes, revisão, decisão) merece PR com
  aprovação humana. O que apenas reflete um merge já aprovado não deveria virar PR.
- **A documentação de um serviço mora no repositório dele.** O LLD dos contratos nasceu no principal e, depois da
  extração, cada contrato passou a exigir um PR de código lá e outro de documentação aqui. Na extração de um serviço,
  leve junto o LLD, as revisões e o relatório da toolchain; no principal fica só o que é do sistema (D164).

### Sobre as ferramentas de design

- **Mermaid em sequência:** `;` dentro de uma mensagem separa instruções e quebra o parser. Use vírgula.
- **Structurizr:** relações implícitas duplicam setas no C1. Declare a relação no nível do sistema antes das
  relações dos containers.
- **Tabelas grandes de decisões:** acrescente sempre no fim e confira a ordem. Linha fora de ordem ou parágrafo no
  meio da tabela quebram o Markdown.
- **Validação local sempre:** nada de renderizador público. Rode `npm --prefix docs/architecture/tooling run check`
  no sandbox e o `structurizr-cli` pela stack, e registre PASS, FAIL ou NOT RUN.
- **`generated/` é derivado:** não edite à mão.

### Sobre engenharia, laboratório e GitHub

- **EVM da rede = EVM do compilador.** Confira o genesis antes de fixar `evm_version`; um contrato com `PUSH0`
  compilado para Osaka não roda numa rede London.
- **Nunca versione chave de nó ou keyfile.** As chaves dos validadores foram para o repositório público e a rede
  teve de ser recriada com chaves novas. Regras do gitleaks para esses formatos desde o primeiro commit.
- **`forge install` com tag:** o índice registra o commit da branch padrão, e só o disco fica na tag. Rode
  `git add lib/<dep>` depois, para o índice gravar o commit da tag.
- **Slither no CI:** a action precisa do `forge` instalado antes, e o build-info antigo confunde a análise
  (`rm -rf out/build-info && forge build --build-info --force`).
- **Volume do Keycloak e revogação no Vault:** permissões do volume nomeado e `revocation_statements` no mesmo
  banco da credencial dinâmica só aparecem no teste de fumaça. Teste a revogação, não só a emissão.
- **Proteção só depois do primeiro CI verde,** e com os nomes exatos dos jobs. Renomear um job exige atualizar o
  `branch-protection.json` no mesmo PR.
- **PR de uma branch antiga cheia de conflitos:** se a branch carrega commits que já entraram por squash, crie uma
  branch nova a partir da `main` com um único commit, em vez de resolver conflito por conflito.
- **Falha de rede no CI** (Maven Central, registro de imagens): reexecute só o job com `--failed`. Se repetir,
  ponha cache e retry no job.
- **Token padrão do Actions:** um PR aberto com ele não dispara os checks obrigatórios e fica travado. Use GitHub
  App ou fine-grained PAT, e faça o workflow pular quando o segredo não existe.
- **Semgrep no Python:** `urllib` com URL dinâmica é achado (aceita `file://`). Use `http.client` com host fixo e
  contexto TLS explícito.
- **Ponteiro de submódulo é commit fixo por desenho:** é isso que permite a BOM dizer o que foi entregue. Seguir a
  `main` automaticamente quebraria a reprodutibilidade.
- **GitHub Projects exige o escopo `project`** no token da conta; sem ele, marcos, issues e épico já dão a visão
  por etapas.
- **`ghctl` no Andromeda:**
  - um comando por chamada, sem pipes nem variáveis;
  - corpo de PR e de issue sempre por `--body-file`;
  - `ghctl <projeto> fetch` no lugar de `git fetch`;
  - no merge, nada de `--delete-branch`: depois do merge, rode `fetch` e `git switch -C main origin/main`;
  - em repositório de outra conta, use `--as <conta>` para administrar e aprovar.

## Checklist para começar um projeto novo

Design:

- [ ] Etapa 0: formulário de decisões e `docs/architecture/README.md` criado
- [ ] Pergunta do dinheiro respondida: entrada, custódia, saída, falha, devolução e fraude
- [ ] Premissas regulatórias listadas e conferidas
- [ ] C1 e C2 validados no Structurizr
- [ ] Threat model com riscos residuais com prazo
- [ ] C3 e C4 Code do componente mais delicado
- [ ] Convenções de nomes e glossário, com o idioma do código **e dos comentários** (inglês) definido
- [ ] Sequências com caminhos de erro
- [ ] Estados e invariantes com teste previsto
- [ ] ADRs do que estabilizou
- [ ] Modelo de dados com idempotência em índice único
- [ ] Revisão geral
- [ ] Revisão externa (antes e depois do LLD)
- [ ] LLD dos contratos com catálogos, matriz de rastreabilidade e relatório de cobertura
- [ ] Sincronização com todos os validadores passando
- [ ] Material para o time

Engenharia:

- [ ] Estrutura de repositórios decidida (meta-repo, um repositório por serviço, critério de pastas)
- [ ] Toolchain por formulário, com `evm_version` igual à da rede-alvo
- [ ] `CLAUDE.md`, `Makefile` com os gates do CI e `setup-report.md`
- [ ] CI com gitleaks (regras do projeto), semgrep, Slither e summary; actions fixadas por SHA
- [ ] Duas contas, `CODEOWNERS`, configuração de merge e proteção da `main` depois do primeiro CI verde
- [ ] Laboratório com mTLS, scripts idempotentes, simuladores, rede igual à de produção e `make lab-smoke`
- [ ] Provas de conceito das incógnitas técnicas
- [ ] Workflows reutilizáveis chamados por SHA nos repositórios dos serviços
- [ ] Fluxo trunk-based, check de título, release-please e BOM
- [ ] Ambientes em `deploy/environments/` validados no CI e GitHub Environments com aprovação
- [ ] Segredo `RELEASE_PLEASE_TOKEN`
- [ ] Plano de entregas por formulário; marcos e issues criados no GitHub com título `[ADR-NNNN] - …`, épico fixado
      e `make issues-pull` gerando o retrato local
- [ ] Board do GitHub Projects ligado aos repositórios, com as automações nativas e a segunda conta com Write
- [ ] Primeira entrega pelo ciclo da etapa 20
