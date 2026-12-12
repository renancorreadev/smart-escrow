# Atalhos do laboratorio do Smart Escrow. Rodam no Mac: os comandos vao para o sandbox (SANDBOX) ou para a
# stack do Andromeda (STACKCTL). Veja stack/README.md.
SANDBOX  ?= docker exec andromeda-sbx-smartescrow bash -lc
STACKCTL ?= $(HOME)/Projetos/Andromeda/backend/data/modules/stack/stackctl smartescrow

.PHONY: help lab-pki lab-up lab-setup lab-smoke lab-ps hsm-poc check secrets-scan sast shellcheck docs-check

help: ## lista os alvos
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk -F':.*## ' '{printf "  %-14s %s\n", $$1, $$2}'

# ---------------------------------------------------------------- laboratorio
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

# ---------------------------------------------------------------- qualidade (os mesmos gates do CI)
check: secrets-scan sast shellcheck docs-check ## todos os gates locais

secrets-scan: ## gitleaks no historico inteiro
	$(SANDBOX) 'cd /workspace && gitleaks git --config .gitleaks.toml --redact --no-banner --exit-code 1 .'

sast: ## semgrep com os mesmos rulesets do CI
	$(SANDBOX) 'cd /workspace && semgrep scan --error --metrics=off --quiet --config p/default --config p/dockerfile --config p/github-actions --config p/secrets'

shellcheck: ## scripts da stack e da PoC
	$(SANDBOX) 'cd /workspace && shellcheck -S warning stack/pki/*.sh stack/mongo/*.sh stack/kafka/*.sh stack/vault/*.sh stack/tests/*.sh poc/hsm-secp256k1/*.sh'

docs-check: ## diagramas Mermaid, DBML e BPMN
	$(SANDBOX) 'cd /workspace && npm --prefix docs/architecture/tooling run check'
