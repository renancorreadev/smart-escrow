# 0021: Meta-repo com submódulos e esteiras reutilizáveis

- Status: aceito
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D140, D141, D142; ADR 0017 (DevSecOps)
- Substitui parcialmente: D140 (contratos como pasta do repositório principal)

## Contexto e problema

O Smart Escrow vai ter vários entregáveis com ciclos próprios:
- contratos;
- microserviços Java (escrow-api, tx-manager, event-indexer, audit-service, signer-service);
- oráculos.

Cada um precisa de esteira, proteção de branch e histórico próprios. Ao mesmo tempo, o time quer trabalhar com
tudo no mesmo workspace, com a arquitetura e o laboratório num lugar só.

## Drivers da decisão

- Cada serviço com a própria esteira e as próprias regras de aprovação.
- Um único padrão de gates de segurança e qualidade, sem cópias divergindo.
- Saber exatamente qual versão de cada serviço foi testada junto com as outras.

## Opções consideradas

- Monorepo único (todo o código no mesmo histórico).
- Repositórios separados sem vínculo.
- Meta-repo com submódulos fixados por commit.

## Decisão

- **Meta-repo:** o `smart-escrow` guarda a arquitetura, o laboratório (`stack/`, com a rede Besu e os simuladores), PoCs, e
  aponta para cada serviço por submódulo em `.gitmodules`.
- **Um repositório por serviço**, com o nome `smart-escrow-<x>`:
  - `blockchain/contracts` → `smart-escrow-contracts`, extraído com histórico;
  - cada oráculo, quando existir;
  - cada microserviço, em `services/<x>`.
- **Esteiras reutilizáveis** no próprio `smart-escrow` (`.github/workflows/reusable-*.yml`), chamadas pelos
  serviços **fixadas por SHA**, junto com o `ci_summary.py` da mesma versão (`ci-ref`). Corrigir um gate é um
  bump de SHA revisado em cada repositório.
- **Esteira do `smart-escrow` (D142):** documentação, laboratório e **integração**. Ela valida os submódulos no
  commit em que estão fixados; os testes e2e entram quando houver serviços.
- **Proteção da `main` em cada repositório**, com o mesmo modelo (`branch-protection.json` +
  `.github/scripts/protect-main.sh`).

## Consequências

- **Boas:**
  - cada serviço com a própria esteira e as próprias aprovações;
  - um lugar só para evoluir os gates;
  - o commit do `smart-escrow` diz exatamente qual versão de cada serviço vai junto.
- **Ruins / riscos aceitos:**
  - mudança que cruza serviços vira vários PRs, mais o bump dos ponteiros no `smart-escrow`;
  - os workflows reutilizáveis precisam estar na `main` antes de um serviço poder usá-los;
  - os nomes dos checks obrigatórios mudam para `<job> / <job reutilizável>`.
- **Impacto:** `scripts/repos/extract-contracts.sh`, `.github/workflows/reusable-foundry.yml`,
  `.github/workflows/reusable-security.yml` e `blockchain/contracts/.github/`.

## Links

ADR 0017, ADR 0022, `../../../blockchain/README.md`.
