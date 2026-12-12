# 0003: Signer próprio com HSM via PKCS#11, uma chave por papel e prova de aprovação

- Status: aceito; **complementado** em 2026-12-12 por três papéis novos, cada um com política própria:
  `BRL_MINTER` com prova de conciliação assinada pelo banco (ADR 0009, D81, D86), `RECOVERY_GUARDIAN` com
  maker-checker (ADR 0010, D109) e `PAYMASTER_SIGNER` com política de patrocínio (ADR 0010, D110). O
  `TERMS_APPROVER` passa a enviar também a tx `revokeVoucher` (D66). Passkeys do registro exigem duas assinaturas do
  time de segurança (D59)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D4, D25, D39, D40, D48, D49, D50; ameaças T12, T13, T15, T16

## Contexto e problema

A plataforma assina transações como atestadora, liquidante, registradora de KYC e ancoradora de auditoria, e assina
vouchers como aprovadora de termos. O HashiCorp Vault Transit não suporta secp256k1, a curva do Ethereum. Além disso,
se o signer assinar tudo o que o tx-manager pede, qualquer serviço comprometido atesta contrapartidas sem aprovação
humana.

## Drivers da decisão

- A chave nunca sai do HSM.
- O mesmo código funciona com HSM real em produção.
- Menor privilégio por papel.
- O signer não confia em quem pede a assinatura.

## Opções consideradas

1. Web3Signer com a chave no Vault KV (a chave sai do Vault para a memória do Web3Signer).
2. Vault com plugin Ethereum da comunidade.
3. Signer próprio em Java com PKCS#11 sobre SoftHSM2 no laboratório e HSM real em produção.

## Decisão

Escolhida a opção 3, com estas regras:

- **Uma chave e um endereço por papel:** `ATTESTOR`, `SETTLER`, `TERMS_APPROVER` (só typed data), `KYC_REGISTRAR` e
  `AUDIT_ANCHOR`.
- **Política antes de assinar:** `chainId`, seletor por papel, destino conferido offline por CREATE2, valor 0 e
  limites de gas.
- **Prova de aprovação para `ATTESTOR`:** o signer confere as asserções WebAuthn do maker e, acima da alçada, do
  checker sobre o payload final. O valor conferido é o `declaredAmount`, que o contrato garante ser o valor
  registrado da contrapartida.
- **Registro de passkeys próprio do signer:** alimentado só por um processo separado, com maker-checker do time de
  segurança. A escrow-api não escreve nele.
- **Cancelamento de nonce:** para qualquer papel, o signer aceita uma tx de valor 0 para o próprio endereço.

## Consequências

- Boas: escrow-api, tx-manager ou Kafka comprometidos não atestam sozinhos; um papel travado não bloqueia os outros;
  a troca por HSM real é de configuração.
- Ruins / riscos aceitos: precisamos implementar a conversão DER → (r, s, v) com low-s e recovery id e testá-la
  recuperando o endereço; o signer passa a conhecer WebAuthn; o SoftHSM2 não protege a chave contra quem acessa o
  host (aceito só no laboratório).
- Impacto em diagramas, testes e operação: invariante I-O6; teste de recuperação de endereço; teste de pedido sem
  prova; runbook de rotação de chave por papel.

## Links

View `C3-Signer` em `../c4/workspace.dsl`, `../uml/sequence/02-atestacao-com-alcada.mmd`,
`../security/threat-model.md`, ADR 0004 e ADR 0005.
