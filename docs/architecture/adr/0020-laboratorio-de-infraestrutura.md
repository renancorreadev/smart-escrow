# 0020: Laboratório de infraestrutura com mTLS em tudo, Vault por certificado e signer via SunPKCS11

- Status: aceito; **complementado** em 2026-12-12: compose dividido por pasta de serviço com `include` (D132), depois
  que o Andromeda passou a aceitar `include` e âncoras
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D123–D131; P29; ADRs 0003, 0012, 0014, 0017; invariantes I-O16, I-O17
- Complementa: ADR 0003 (signer com HSM), ADR 0014 (Vault) e ADR 0017 (DevSecOps)

## Contexto e problema

O desenho estava fechado, mas nada rodava. Antes do código dos serviços, era preciso um laboratório que reproduzisse
os controles de segurança do desenho e respondesse à maior incógnita técnica: assinar secp256k1 dentro de um HSM a
partir do Java. Os controles que precisavam funcionar eram:

- ACL por tópico;
- credencial dinâmica por serviço;
- auditoria só-acréscimo;
- autenticação separada de autorização.

## Drivers da decisão

- Os controles de produção precisam ser testáveis desde o laboratório, inclusive o que deve ser negado.
- Nada de segredo versionado.
- Recriar o ambiente do zero com um comando.
- Caber no Mac e nas restrições do Andromeda (um compose, sem `include`, `exec` de 30 s).

## Opções consideradas

- Topologia: 1 nó ou 3 nós para MongoDB e Kafka.
- Transporte: mTLS, SASL/SCRAM ou sem autenticação.
- Vault: modo dev com script ou servidor com Raft.
- Configuração: scripts ou OpenTofu.
- PKCS#11 no Java: SunPKCS11 do JDK ou wrapper JNA de terceiros.

## Decisão

- MongoDB e Kafka com 1 nó cada (D123).
- mTLS em tudo, com CA de laboratório e o CN como identidade (D124).
- Vault dev com listener mTLS e login por certificado (D125).
- Scripts idempotentes, num compose em seções (D126).
- Keycloak `start` só HTTPS, com realms sem papéis (D127).
- Signer via SunPKCS11 (D128).
- Simulador do banco em Node + viem (D129).
- CI com gates de segurança (D130).
- Estado do signer para provas usadas e épocas (D131).

## Consequências

- Boas:
  - cada controle tem teste de fumaça, e quatro problemas reais apareceram e foram corrigidos durante a montagem
    (revogação do Vault, HTTP do Keycloak, ACL repetida do Kafka, uso amplo das chaves no HSM);
  - a P29 foi fechada sem dependência PKCS#11 de terceiros.
- Ruins / riscos aceitos:
  - sem failover de MongoDB nem de Kafka no laboratório;
  - o Vault perde o estado ao reiniciar;
  - a CA é estática (R1);
  - o simulador não é o banco: o comportamento real do Pix e do MED precisa ser confirmado com o banco.
- Impacto em diagramas, testes e operação: `stack/README.md`, testes em `stack/tests` e `stack/kafka/smoke.sh`,
  coleções novas do signer no modelo de dados, `Makefile` e `.github/workflows/ci.yml`.

## Links

`../../../stack/README.md`, `../../../poc/hsm-secp256k1/README.md`, `../../../stack/simulators/bank-sim/README.md`, ADR 0017.
