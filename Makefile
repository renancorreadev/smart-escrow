# Smart Escrow laboratory shortcuts. They run on the Mac: commands go to the sandbox (SANDBOX) or to the Andromeda
# stack (STACKCTL). See stack/README.md. The `## ...` texts are the help shown by `make help`.
SANDBOX  ?= docker exec andromeda-sbx-smartescrow bash -lc
STACKCTL ?= $(HOME)/Projetos/Andromeda/backend/data/modules/stack/stackctl smartescrow

.PHONY: help lab-pki lab-up lab-setup lab-smoke lab-ps hsm-poc besu-check check secrets-scan sast shellcheck \
	docs-check build test fmt fmt-check lint coverage slither contracts-check

help: ## lista os alvos
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

# ---------------------------------------------------------------- laboratory
lab-pki: ## gera CA, certificados mTLS e senhas de laboratorio (idempotente)
	$(SANDBOX) 'cd /workspace && stack/pki/gen-lab-pki.sh'

lab-up: lab-pki ## sobe ou atualiza a stack
	$(STACKCTL) up

lab-setup: ## configura MongoDB, Vault e Kafka (idempotente; Kafka roda em segundo plano)
	$(STACKCTL) exec mongo bash /setup/setup.sh
	$(STACKCTL) exec vault sh /setup/setup.sh
	$(STACKCTL) exec kafka bash /setup/setup-detached.sh

lab-smoke: ## testes de fumaca de toda a stack
	$(SANDBOX) 'cd /workspace/stack/tests && npm ci --no-audit --no-fund >/dev/null && node vault-mongo.smoke.mjs && node bank-sim.smoke.mjs && bash keycloak.smoke.sh'
	$(STACKCTL) exec kafka bash /setup/setup-detached.sh smoke.sh
	@echo "ACLs do Kafka em segundo plano: $(STACKCTL) exec kafka cat /tmp/smoke.log"

lab-ps: ## estado dos servicos
	$(STACKCTL) ps

hsm-poc: ## PoC P29: provisiona as chaves por papel no SoftHSM2 e verifica
	$(STACKCTL) exec hsm-poc bash /poc/run.sh

besu-check: ## confere PUSH0, MCOPY e o precompile P-256 na rede Besu (D138)
	$(SANDBOX) 'cd /workspace && bash stack/besu/check-evm.sh http://node-1:8545'

# ---------------------------------------------------------------- contracts (Foundry in blockchain/contracts)
CONTRACTS := /workspace/blockchain/contracts

build: ## compila os contratos
	$(SANDBOX) 'cd $(CONTRACTS) && forge build --sizes'

test: ## roda os testes
	$(SANDBOX) 'cd $(CONTRACTS) && forge test -vvv'

fmt: ## formata os contratos
	$(SANDBOX) 'cd $(CONTRACTS) && forge fmt'

fmt-check: ## confere a formatacao
	$(SANDBOX) 'cd $(CONTRACTS) && forge fmt --check'

lint: ## forge lint (src, test e script)
	$(SANDBOX) 'cd $(CONTRACTS) && forge lint --deny warnings'

coverage: ## cobertura (resumo)
	$(SANDBOX) 'cd $(CONTRACTS) && forge coverage --report summary'

slither: ## analise estatica, sem dependencias nem testes
	$(SANDBOX) 'cd $(CONTRACTS) && rm -rf out/build-info && forge build --build-info --force >/dev/null && slither . --ignore-compile --fail-low'

contracts-check: fmt-check lint build test slither ## todos os gates de contratos

# ---------------------------------------------------------------- quality (the same gates as the CI)
check: secrets-scan sast shellcheck docs-check contracts-check ## todos os gates locais

secrets-scan: ## gitleaks no historico inteiro
	$(SANDBOX) 'cd /workspace && gitleaks git --config .gitleaks.toml --redact --no-banner --exit-code 1 .'

sast: ## semgrep com os mesmos rulesets do CI
	$(SANDBOX) 'cd /workspace && semgrep scan --error --metrics=off --quiet --config p/default --config p/dockerfile --config p/github-actions --config p/secrets'

shellcheck: ## scripts da stack e da PoC
	$(SANDBOX) 'cd /workspace && shellcheck -S warning stack/pki/*.sh stack/mongo/*.sh stack/kafka/*.sh stack/vault/*.sh stack/tests/*.sh stack/besu/*.sh poc/hsm-secp256k1/*.sh .github/scripts/*.sh scripts/*/*.sh'

docs-check: ## diagramas Mermaid, DBML e BPMN
	$(SANDBOX) 'cd /workspace && npm --prefix docs/architecture/tooling run check'

contracts-docs-check: ## diagramas da documentacao dos contratos (blockchain/contracts/docs, D164)
	$(SANDBOX) 'cd /workspace/docs/architecture/tooling && node validate.mjs /workspace/blockchain/contracts/docs'

# ---------------------------------------------------------------- deliveries (D163)
issues-pull: ## retrato local das issues do GitHub em .issues/ (nao versionado; a fonte e o GitHub)
	$(SANDBOX) 'cd /workspace && python3 scripts/issues/issues.py pull'
