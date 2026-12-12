# Ambientes

Definição de cada ambiente em `deploy/environments/<ambiente>/environment.yaml` (D152), sem segredos. Os segredos
ficam no Vault do próprio ambiente. Decisões no ADR 0023.

| | **dev** | **homolog** | **prod** |
| --- | --- | --- | --- |
| Status | **ativo** | desenhado | desenhado |
| Para quê | integração contínua e testes de ponta a ponta | validação do release candidato, com dados sintéticos | operação |
| Rede blockchain | Besu QBFT do laboratório (`stack/besu`, chainId 1337) | Besu QBFT dedicada (chainId próprio) | Besu permissionada do banco |
| Contratos | `forge script` com conta de deploy de laboratório | `forge script` + verificação de papéis on-chain (D118) | Safe + Timelock |
| Serviços | `stack/` (Docker no laboratório) | cluster de homolog | cluster de prod |
| Segredos | Vault em modo dev (R4) | Vault com unseal próprio | Vault de produção |
| PKI | CA de laboratório (R1) | Vault PKI | Vault PKI |
| Aprovação (GitHub Environment) | automática | 1 aprovação de outra pessoa | 1 aprovação de outra pessoa |
| De onde vem o artefato | build do release | o mesmo de dev | o mesmo de homolog |

## Regras

- **Promoção, não rebuild:** prod recebe o artefato que passou por homolog, identificado pelo digest da imagem e
  pela versão do pacote de ABI.
- **Contratos por ambiente:** cada ambiente tem os próprios endereços, registrados no manifesto
  `deployments-<chainId>` (ADR 0022). Um serviço descobre os endereços pelo manifesto do ambiente, nunca por
  endereço fixo no código.
- **Sem dado real fora de prod:** dev e homolog só usam dados sintéticos.
- **Anvil não é ambiente:** é ferramenta de teste local (`forge test`, scripts). Fork da rede de homolog é
  permitido para reproduzir um problema.

## Onde roda cada deploy

Os runners do GitHub não alcançam o laboratório. O deploy em dev roda no próprio laboratório (Andromeda) ou num
runner próprio dentro da rede dele. Homolog e prod terão runners dentro das suas redes.

## Validar

`python3 scripts/deploy/validate_environments.py`: confere os campos obrigatórios, que nenhum valor tenha cara de
segredo e as regras de aprovação. Roda no CI.
