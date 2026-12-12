# Processo de design de um sistema blockchain corporativo

Roteiro reutilizável, extraído do caminho que fizemos no Smart Escrow entre 2026-12-10 e 2026-12-12. A primeira
parte é o **método**: as etapas em ordem, cada uma com o objetivo, as skills do Andromeda, os artefatos e o critério
para dar a etapa como pronta. A segunda é o **registro do Smart Escrow**: o que aconteceu em cada etapa e as
decisões que saíram dela. A terceira reúne as **lições** que valem para o próximo projeto.

> Status: AS-IS do processo seguido. Nada foi implementado até aqui; todo o produto continua TO-BE.

## Visão geral

```mermaid
flowchart LR
    E0[0 Kickoff] --> E1[1 C1 Contexto]
    E1 --> E2[2 C2 Containers]
    E2 --> E3[3 Segurança e threat model]
    E3 --> E4[4 C3 e C4]
    E4 --> E5[5 Convenções de nomes]
    E5 --> E6[6 Sequências]
    E6 --> E7[7 Estados e invariantes]
    E7 --> E8[8 ADRs]
    E8 --> E9[9 Modelo de dados]
    E9 --> E10[10 Revisão geral]
    E10 --> E11[11 LLD dos contratos]
    E11 --> E12[12 Sincronização]
    E12 --> E13[13 Material para o time]
    E13 --> E14[14 Revisão externa]
    E14 --> E15[15 Base de engenharia]
```

Duas regras valem para todas as etapas:

- **Decisão sempre numerada** (D1, D2, …) na tabela do `docs/architecture/README.md`, com o motivo em uma linha.
  Quando uma decisão muda, a linha antiga ganha "substituída pela Dxx" e a nova entra no fim; nunca se reescreve a
  antiga.
- **Pergunta aberta também numerada:** pendência (P), hipótese (H), risco residual (R), item do LLD (OPEN,
  CONFLICT, PROP). Ninguém precisa lembrar de nada: o que não está decidido está escrito.

## Parte 1: o método

### Etapa 0: kickoff e primeiras decisões

- **Objetivo:** transformar o pedido em requisitos e fixar as escolhas que mudam tudo o que vem depois.
- **Como:** um formulário de decisões com 6 a 8 perguntas (stack, custódia, o que é tokenizado, regra de
  liquidação, onde ficam as chaves, rede, estratégia de upgrade, notação dos diagramas). Cada opção tem vantagem e
  desvantagem concretas e uma recomendada.
- **Skills:** `solidity-architect`, `blockchain-architect`, `architecture-diagrams-as-code`.
- **Artefatos:** `docs/architecture/README.md` com as primeiras decisões e a estrutura de `docs/architecture/`
  (c4, uml, data, security, adr, tooling, validation).
- **Pronto quando:** stack, modelo de custódia e escopo on-chain estão decididos.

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
- **Como:** documentação em português; tudo que vira código (rotas, campos, eventos, enums, funções, tópicos) em
  inglês. Nomes de negócio aprovados pelo usuário, com glossário. Rotas no plural, sub-recurso em vez de verbo.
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
     de estado, grafo de chamadas e rastreabilidade para testes.
  5. Relatório de cobertura com a ordem de implementação.
- **Skills:** `solidity-low-level-design`, `solidity-architect`, `solidity-upgradeability`,
  `architecture-state-machine`.
- **Artefatos:** `solidity/` (README, inventário, `decisions-open.md`, `catalogs/`, `flows/<contrato>/<função>.mmd` +
  `.md`, `validation/coverage-report.md`).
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

### Etapa 15: base de engenharia (próxima)

- **Objetivo:** o projeto pronto para receber código, com qualidade e segurança desde o primeiro commit.
- **Skills:** `solidity-configuration`, `solidity-ci-cd`, `blockchain-quality-ci`, `java-supply-chain-security`.
- **Artefatos:** `CLAUDE.md`, `foundry.toml` com versões fixadas, `Makefile`, `.github/workflows/`, `CODEOWNERS`,
  `docs/engineering/testing-strategy.md`.

Depois dela vem a implementação, na ordem do relatório de cobertura do LLD. As provas de conceito das incógnitas
técnicas (aqui, o HSM) correm em paralelo.

## Parte 2: registro do Smart Escrow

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
| 15 | Este roteiro, antes de qualquer código | este arquivo |

## Parte 3: lições para o próximo projeto

### Sobre o processo

- **Feche a premissa de negócio antes do LLD.** O modelo de pagamento (token BRL) só apareceu no LLD e obrigou a
  reescrever sequências, dados e threat model. No próximo projeto, pergunte na etapa 0: "como o dinheiro entra, onde
  ele fica e como ele sai, inclusive quando dá errado?".
- **Valide premissas regulatórias cedo.** "Pix não tem estorno" estava errado (MED). Toda frase do tipo "X é
  definitivo" ou "X não pode falhar" merece uma checagem explícita.
- **Faça a revisão externa antes do LLD também, e não só no fim.** A dela custa pouco e acha premissas erradas.
- **Formulário de decisões por rodada, com uma recomendada.** Acelera muito e deixa o motivo registrado.
- **Nomes de negócio cedo.** Trocar "perna" por "contrapartida" depois de cinco artefatos custou uma rodada inteira.
- **Separe o "desenho alvo" do "MVP".** O desenho completo continua sendo o alvo; a implementação entra em fases.

### Sobre as ferramentas

- **Mermaid em sequência:** `;` dentro de uma mensagem separa instruções e quebra o parser. Use vírgula.
- **Structurizr:** relações implícitas duplicam setas no C1. Declare a relação no nível do sistema antes das
  relações dos containers.
- **Tabelas grandes de decisões:** acrescente sempre no fim e confira a ordem. Linha fora de ordem ou parágrafo no
  meio da tabela quebram o Markdown.
- **Validação local sempre:** nada de renderizador público. Rode `npm --prefix docs/architecture/tooling run check`
  no sandbox e o `structurizr-cli` pela stack, e registre PASS, FAIL ou NOT RUN.
- **`generated/` é derivado:** não edite à mão.

## Checklist para começar um projeto novo

- [ ] Etapa 0: formulário de decisões e `docs/architecture/README.md` criado
- [ ] Pergunta do dinheiro respondida: entrada, custódia, saída, falha, devolução e fraude
- [ ] Premissas regulatórias listadas e conferidas
- [ ] C1 e C2 validados no Structurizr
- [ ] Threat model com riscos residuais com prazo
- [ ] C3 e C4 Code do componente mais delicado
- [ ] Convenções de nomes e glossário
- [ ] Sequências com caminhos de erro
- [ ] Estados e invariantes com teste previsto
- [ ] ADRs do que estabilizou
- [ ] Modelo de dados com idempotência em índice único
- [ ] Revisão geral
- [ ] Revisão externa (antes e depois do LLD)
- [ ] LLD dos contratos com catálogos e relatório de cobertura
- [ ] Sincronização com todos os validadores passando
- [ ] Material para o time
- [ ] Base de engenharia (CLAUDE.md, versões fixadas, Makefile, CI com gates de segurança)
- [ ] Provas de conceito das incógnitas técnicas
