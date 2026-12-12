# Stack do laboratório

Infraestrutura local do Smart Escrow, aplicada pelo Andromeda a partir de `stack/compose.yaml`. Tudo com tag fixa,
portas só em `127.0.0.1` do Mac e **mTLS com a CA do laboratório** entre os serviços.

Cada serviço tem uma pasta com o próprio `compose.yaml`, a configuração, os scripts e os testes dele. O
`stack/compose.yaml` só junta as partes com `include` (D132). Os caminhos de cada arquivo são relativos à pasta dele:
`.` dentro de `stack/vault/compose.yaml` é `stack/vault/`, e `../pki/out` é a PKI do laboratório. O Andromeda junta os
arquivos e aplica o mesmo filtro de segurança a todos os serviços antes de subir.

> Nada daqui vale fora do laboratório: a CA é estática (R1), o Vault roda em modo dev (R4) e o Keycloak usa o banco
> embutido. Produção segue o ADR 0017.

## Serviços

| Serviço | Imagem | Porta no Mac | Pasta | Papel |
| --- | --- | --- | --- | --- |
| `mongo` | `mongo:8.0.40` | 27017 | `mongo/` | replica set `rs0` de 1 nó; TLS obrigatório com certificado de cliente; papéis por banco |
| `kafka` | `apache/kafka:4.3.2` | — | `kafka/` | KRaft 1 nó; só listener SSL; principal = CN do certificado; ACL por tópico (D57) |
| `vault` | `hashicorp/vault:1.21.4` | 8210 | `vault/` | modo dev + listener mTLS; login por certificado; credenciais dinâmicas do MongoDB (D27) |
| `keycloak` | `quay.io/keycloak/keycloak:26.8.2` | 8443 | `keycloak/` | realms `smartescrow-clientes` e `smartescrow-funcionarios`; só HTTPS; sem papéis (D33) |
| `bank-sim` | build `stack/simulators/bank-sim` | 8445 | `bank-sim/` | dublê do banco: Pix, prova de conciliação EIP-712, payout, MED, KYC |
| `hsm-poc` | build `poc/hsm-secp256k1` | — | `hsm-poc/` | SoftHSM2 com uma chave secp256k1 por papel (P29) |
| `structurizr`, `structurizr-cli` | `structurizr/*:2025.11.x` | 8083 | `docs/` | C4 |

Para acrescentar um serviço, crie `stack/<servico>/compose.yaml` (com os volumes nomeados que ele usa declarados no
próprio arquivo) e inclua a pasta no `stack/compose.yaml`. Um serviço não pode ser definido em dois arquivos.

A rede Besu (4 validadores QBFT) e o Anvil são do módulo blockchain do Andromeda, fora deste compose.

## Identidades (CN do certificado = principal em todo lugar)

`escrow-api`, `tx-manager`, `event-indexer`, `audit-service`, `signer-service` são os serviços. `kafka-admin`,
`mongo-admin` e `vault-admin` são só para scripts de configuração, e `lab-driver` controla o simulador nos testes.

| Quem | MongoDB (via Vault) | Kafka escreve | Kafka lê |
| --- | --- | --- | --- |
| escrow-api | `escrow_api` readWrite | `escrow.tx.requested`, `audit.events` | `escrow.tx.result`, `escrow.chain.events` |
| tx-manager | `tx_manager` readWrite | `escrow.tx.result`, `audit.events` | `escrow.tx.requested`, `audit.anchor.requested` |
| event-indexer | `event_indexer` readWrite | `escrow.chain.events`, `audit.events` | — |
| audit-service | `audit`: só insert/find nos eventos; atualiza âncoras | `audit.anchor.requested` | `escrow.tx.result`, `audit.events` |
| signer-service | `signer`: lê passkeys; só acrescenta no log e nas provas usadas | — | — |

## Subir do zero

```bash
make lab-up      # gera a PKI e as senhas (stack/pki/out, stack/secrets) e sobe tudo
make lab-setup   # replica set, usuários e papéis; Vault; tópicos e ACLs do Kafka (idempotente)
make lab-smoke   # testes de fumaça
make hsm-poc     # chaves por papel no HSM + provas
```

O Vault em modo dev perde o estado ao reiniciar: rode `make lab-setup` de novo.

## Testes de fumaça

| Teste | O que prova |
| --- | --- |
| `tests/vault-mongo.smoke.mjs` | login por certificado; um serviço não lê a credencial de outro nem entra como outro; credencial dinâmica grava só no próprio banco; auditoria não aceita update nem delete; credencial revogada para de funcionar |
| `kafka/smoke.sh` | quem pode publica e consome; publicar no tópico de outro papel e consumir sem ACL são negados |
| `tests/keycloak.smoke.sh` | realms por HTTPS; HTTP fechado; certificado só confiável com a CA; password grant recusado |
| `tests/bank-sim.smoke.mjs` | mTLS; idempotência; autorização por CN; prova EIP-712 verificada pelo endereço; um Pix financia uma negociação; MED trava a conciliação; payout idempotente e falha injetada |

## Achados durante a montagem

- **Vault + MongoDB:** sem `revocation_statements`, o plugin remove o usuário só do banco `admin`. Como o usuário
  dinâmico nasce no banco do serviço, **a credencial revogada continuava funcionando**. Corrigido em
  `vault/setup.sh`; o teste de fumaça cobre o caso.
- **Keycloak 26.8:** o `start-dev` mantém o HTTP ligado mesmo com `--http-enabled=false`. A stack usa o `start`.
- **Kafka 4.3:** o configurador por variáveis da imagem não aceita keystore PEM, então a configuração fica em
  `kafka/server.properties`. Adicionar uma ACL que já existe sai com erro, e o script trata esse caso.
- **Andromeda:** o `exec` é limitado a 30 s e junta os argumentos num `sh -c` (mensagem com espaço chega cortada).
  O `include` e as âncoras YAML passaram a ser aceitos em 2026-12-12; antes disso a stack era um arquivo único. O
  `include` não aceita `project_directory` nem `env_file` no próprio item (o `env_file` dentro do serviço funciona).
