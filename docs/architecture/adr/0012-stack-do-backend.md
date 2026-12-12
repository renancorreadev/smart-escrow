# 0012: Stack do backend: Java 21, Spring Boot 4, Web3j, MongoDB e Kafka

- Status: aceito
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D1, D10, D18, D19, D31, D38; ADR 0004

## Contexto e problema

O backend precisa orquestrar transações on-chain com garantia de idempotência e nonce, integrar com sistemas
bancários (Pix, conciliação, KYC), assinar por PKCS#11 num HSM e ser operado por um time de banco. A escolha da
stack define bibliotecas de blockchain, de segurança e de mensageria, e quem consegue manter o código.

## Drivers da decisão

- Tipagem forte e ecossistema corporativo maduro.
- Acesso nativo a PKCS#11 para o signer.
- Transação multi-documento no banco para o outbox.
- Mensageria com ordem por chave de partição (escritor único de nonce).
- Perfil de segurança de mercado financeiro (FAPI 2.0, Spring Security).

## Opções consideradas

1. Java 21 + Spring Boot + Web3j.
2. Node.js + NestJS + Viem.

## Decisão

Escolhida a opção 1:

- **Java 21 + Spring Boot 4 (Spring Security 7) + Web3j** (D1, D31), arquitetura hexagonal.
- **Um repositório Maven multi-módulo** com quatro deployables (escrow-api, tx-manager, event-indexer, audit-service)
  e o signer-service (D18, D38).
- **MongoDB em replica set**, necessário para transação multi-documento e outbox (D10); um banco lógico por serviço.
- **Kafka (KRaft)** com chave de partição = endereço do signer (D11); outbox publicado por polling com lease (D19).

## Consequências

- Boas: `SunPKCS11` no JDK para o signer; Spring Security com suporte a OAuth2, DPoP e mTLS; Web3j com wrappers
  gerados da ABI; time de banco familiarizado com a stack.
- Ruins / riscos aceitos: mais verboso que Node; JVM mais pesada no laboratório; o Web3j precisa ser conferido na
  versão fixada para EIP-712, ERC-4337 e o tipo de transação usado (OPEN-01). Spring Boot 4 é recente: as APIs de
  segurança e observabilidade precisam ser conferidas na versão fixada.
- Impacto em diagramas, testes e operação: views C2 e C3 em `../c4/workspace.dsl`; versões fixadas no `pom.xml` com
  BOM do Spring Boot; testes de integração contra o Anvil do laboratório.

## Links

`../c4/workspace.dsl`, `../data/model.dbml`, `../data/kafka-topics.md`, ADR 0004.
