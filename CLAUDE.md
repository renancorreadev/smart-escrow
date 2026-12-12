# CLAUDE.md: regras do projeto Smart Escrow

Escrow tokenizado para banco: Pix → token BRL restrito no escrow → liquidação DvP → Pix ao detentor do recebível.
Status: desenho fechado (ADRs 0001–0023), laboratório de pé, base Foundry pronta (solc 0.8.39, Osaka,
OpenZeppelin 5.7.0); contratos em implementação, por issue, no `smart-escrow-contracts`.

## Onde está cada coisa

| Pasta | Conteúdo |
| --- | --- |
| `docs/architecture/` | arquitetura do **sistema**: README com todas as decisões (D), riscos (R) e pendências (P); C4, sequências, estados, dados, threat model, invariantes, ADRs |
| `blockchain/contracts/docs/` | tudo que é específico dos contratos (D164): LLD (`lld/`), revisões de segurança de cada entrega (`security/reviews/`) e toolchain (`setup-report.md`). Mudam no mesmo PR do código |
| `docs/engineering/processo-de-design.md` | roteiro do processo de design, reutilizável em outros projetos |
| `blockchain/contracts/` | contratos (Foundry): submódulo `smart-escrow-contracts` (D141). Commits e PRs de contrato são feitos lá; aqui só se move o ponteiro |
| `services/<x>/` | microserviços (escrow-api, tx-manager, event-indexer, audit-service, signer-service e, quando houver, `oracle-<x>`): hoje só um `.gitkeep`; cada um vira o submódulo `smart-escrow-<x>`. `blockchain/` guarda só código que roda na chain (D146) |
| `stack/` | laboratório: uma pasta por serviço com o próprio `compose.yaml`, juntadas por `include` em `stack/compose.yaml`; veja `stack/README.md` |
| `stack/besu/` | rede Besu QBFT do Andromeda (chaves dos nós fora do Git); o módulo Besu do Andromeda monta esta pasta direto. Não use link para ela |
| `stack/simulators/bank-sim/` | dublê do banco: Pix, conciliação assinada, payout, MED, KYC |
| `poc/hsm-secp256k1/` | PoC P29 (SunPKCS11 + SoftHSM2 + secp256k1), base do futuro signer-service |
| `.github/workflows/reusable-*.yml` | esteiras reutilizáveis que todos os repositórios chamam fixadas por SHA (ADR 0021) |

**Meta-repo (ADR 0021):** cada serviço é um repositório próprio, com esteira e proteção próprias, e leva a própria
documentação (D164). **Uma entrega é um PR só, no repositório do serviço**: código, testes, documentação do serviço
e revisão de segurança. Aqui só entra PR quando muda algo do sistema (ADR, decisão D, C4, laboratório) ou para mover
o ponteiro do submódulo, o que acontece no release do sistema ou quando a integração precisa da versão nova. Os
serviços recebem o ABI e os endereços por pacote versionado, e não pelo código dos contratos (ADR 0022).

## Regras que não se negociam

- Decisão nova ou mudada vai para a tabela de decisões do `docs/architecture/README.md` (numeração contínua). Decisão
  aceita não se reescreve: a nova a substitui e a antiga ganha "substituída pela Dxx". Tema estável vira ADR.
- Nenhuma chave, senha, PIN, token ou certificado em arquivo versionado. O material do laboratório é gerado por
  `stack/pki/gen-lab-pki.sh` em `stack/pki/out/` e `stack/secrets/` (ignorados). Chave de assinatura on-chain só no HSM.
- Tudo que é código fica em inglês (rotas, campos, eventos, enums, funções, tópicos); documentação em português.
- **Entregas: a issue no GitHub é a fonte da verdade (D163).** Antes de trabalhar numa entrega, leia a issue no
  GitHub (`gh issue view <n> -R <repo>`). Criar e mudar entrega também é no GitHub, com título
  `[ADR-NNNN] - <entrega>`, labels `adr:*` e milestone. O `.issues/` é só um retrato local gerado por
  `make issues-pull`: nunca edite, nunca versione. O PR do serviço diz `Closes #n`; não abra PR só para mudar
  status.
- Comentários de código também em inglês, escritos corretamente: NatSpec, comentários de linha, mensagens de
  `assert`/`require` e comentários de configuração (`foundry.toml`, workflows, scripts) (D160). Português só em
  `docs/`, `.issues/`, PRs, issues e templates de issue.
  Use **Negociação** e **Contrapartida**, nunca "perna" ou "obrigação".
- Imagens com tag fixa; actions do GitHub fixadas por SHA; dependências com versão exata e lockfile.
- Nada de broadcast fora do ambiente **dev** (Besu do laboratório; Anvil só para teste local). homolog e prod
  estão desenhados em `deploy/environments/` e desligados.
- **Fluxo (ADR 0023, `docs/engineering/git-workflow.md`):** trunk-based, branch curta por tipo, PR com título em
  Conventional Commits (`tipo(escopo): descrição`), squash. Quem abre o PR não aprova. Versão e changelog pelo
  release-please; versão do sistema pela tag `system-vX.Y.Z` (BOM).

## Como rodar (Andromeda)

- Comandos rodam no sandbox: `docker exec andromeda-sbx-smartescrow bash -lc '<comando>'`.
- Stack: `stackctl smartescrow up|ps|logs|exec|check`. Aceita `include` e âncoras YAML (cada arquivo com caminhos
  relativos à própria pasta). O `exec` **junta os argumentos** num `sh -c` (mensagens com espaço chegam cortadas) e
  **corta em 30 s** (use `stack/kafka/setup-detached.sh` para scripts longos).
- Alvos prontos no `Makefile` (`make help`): `lab-up`, `lab-setup`, `lab-smoke`, `hsm-poc`, `check`.

## Definição de pronto

1. Teste que prova o comportamento, inclusive o caminho negado (permissão, valor errado, replay).
2. `make check` sem achado: gitleaks, semgrep, shellcheck e validação dos diagramas.
3. Contratos (quando existirem): `forge fmt --check`, `forge build`, `forge test`, cobertura e Slither, com cada
   achado tratado ou justificado.
4. Artefatos de arquitetura afetados atualizados e validados (C4, sequências, dados, threat model, invariantes).
5. Resumo com o que foi rodado e o resultado; nada é declarado "passou" sem a saída.

## Fluxo de engenharia dos contratos

Issue no GitHub → LLD em `blockchain/contracts/docs/lld/` → implementação na ordem do
`lld/validation/coverage-report.md` → testes (BTT, unitários, negativos, fuzz, invariantes) → verificação no sandbox →
NatSpec e LLD atualizados → revisão de segurança do diff em `docs/security/reviews/` do repositório de contratos,
tudo no mesmo PR → auditoria independente no fim do núcleo → deploy só no dev. Projeto Foundry autocontido em `blockchain/contracts` (`src`, `test`,
`script`, `lib`); gates em `make contracts-check`. A EVM é Osaka em todo lugar: mudar o `evm_version` exige recriar a rede Besu.
