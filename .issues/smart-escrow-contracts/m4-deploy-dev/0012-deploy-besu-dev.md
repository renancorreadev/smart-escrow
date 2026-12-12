---
id: contracts/deploy-dev
number: 12
title: "feat(deploy): bootstrap, script e implantação no Besu dev"
milestone: M4
labels: [deploy]
adrs: ["0007", "0011", "0019", "0022", "0023"]
depends_on: [contracts/core-audit]
status: todo
pr: null
---

## Objetivo

Implantar o sistema no **Besu dev** (chainId 1337, `deploy/environments/dev`). Só em dev, como pede o ADR 0023.

| Peça | O que faz |
| --- | --- |
| `DeploymentBootstrap` | no constructor, numa única transação: registra as funções no `AccessManager`, concede os papéis, dá `ADMIN_ROLE` ao Timelock e renuncia (D96) |
| `script/Deploy.s.sol` | endereços previstos, proxies UUPS, beacon do grupo 1 e a factory **pausada** até a verificação (D118) |
| manifesto | endereços e commits em `deployments/dev.json`, para a BOM e para os serviços |

## Referências (smart-escrow)

- `docs/architecture/solidity/flows/deploy/deploy.md`
- `deploy/environments/dev/environment.yaml`

## Testes previstos (rastreabilidade)

- [ ] `test_Deploy_FactoryStartsPaused`
- [ ] `test_Deploy_AddressesMatchPrediction`, `test_Deploy_BootstrapRenounced`
- [ ] `test_GrantedRole_InactiveUntilDelay`, `test_RevokeRole_Immediate`
- [ ] `test_RevertWhen_BeaconUpgradeNotTimelock`, `test_Upgrade_RevertsWhenReinitializerFails`

## Definição de pronto

- [ ] Simulação do script (sem broadcast) verde.
- [ ] Broadcast no Besu dev; os contratos aparecem no Explorer do Andromeda.
- [ ] Verificação pós-deploy (papéis, donos, pausa), com o resultado anexado.
- [ ] Runbook em `docs/runbooks/deploy-dev.md` (smart-escrow).
