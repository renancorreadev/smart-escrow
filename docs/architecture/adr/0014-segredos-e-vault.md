# 0014: Segredos: Vault com credenciais dinâmicas do MongoDB; chaves de blockchain só no HSM

- Status: aceito; complementado pelo 0017 (R1 e R2 antes da homologação, R4 antes da produção)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D4, D27; riscos residuais R1, R2, R4; ameaças T19, T36

## Contexto e problema

Cada serviço precisa de credenciais para o MongoDB, de certificados para mTLS e, em alguns casos, de chaves de
criptografia. Senhas estáticas em arquivo de configuração vazam e não expiram. Ao mesmo tempo, o HashiCorp Vault
Transit não suporta secp256k1, a curva do Ethereum, então ele não serve para as chaves de assinatura on-chain.

## Drivers da decisão

- Nenhuma senha estática de banco.
- Credencial com prazo de validade e revogável.
- Cada serviço com o mínimo de permissão.
- Chave de assinatura on-chain nunca fora do HSM.

## Opções consideradas

Para o escopo do Vault no MVP, foram avaliados: credenciais dinâmicas do MongoDB; PKI interna para mTLS; Transit
para criptografar dados pessoais; KV para segredos estáticos de parceiros.

## Decisão

- **Vault com credenciais dinâmicas do MongoDB** (D27): um usuário por serviço, com TTL e revogação automática; papel
  só-append na base de auditoria e só-leitura no registro de passkeys do signer.
- **Chaves de blockchain no HSM** (D4, ADR 0003): o Vault não guarda nenhuma chave secp256k1.
- **Fora do MVP, com risco aceito:**
  - **sem Vault PKI (R1):** os certificados mTLS do laboratório são estáticos; um certificado vazado vale até expirar;
  - **sem Vault Transit (R2):** dados pessoais no MongoDB dependem só da criptografia em repouso do banco;
  - **auto-unseal com HSM (R4)** é recurso da edição Enterprise do Vault: o laboratório usa modo dev, e produção
    exige uma decisão nova (Enterprise, alternativa compatível ou unseal por KMS).

## Consequências

- Boas: senha de banco expira sozinha; credencial vazada tem vida curta; cada serviço só faz o que precisa.
- Ruins / riscos aceitos: R1, R2 e R4 acima; os serviços precisam renovar o lease; o Vault em modo dev no laboratório
  não protege nada (T36), aceito porque os dados são sintéticos.
- Impacto em diagramas, testes e operação: view `C2-Seguranca`; teste de que a credencial do indexer não grava na
  coleção de negociações; **antes de produção**, revisar R1, R2 e R4 em ADR próprio.

## Links

View `C2-Seguranca` em `../c4/workspace.dsl`, `../README.md` (riscos residuais), ADR 0003.
