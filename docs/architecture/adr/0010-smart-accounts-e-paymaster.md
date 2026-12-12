# 0010: Smart accounts com passkey e gás patrocinado por paymaster

- Status: aceito; **parcialmente substituído pelo 0019**: patrocínio de 5 minutos com teto diário (D119 substitui a
  D112); controles de recuperação (D120)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D84, D87, D88, D89, D90, D107, D108, D109, D110, D111, D112; ameaças T41, T42, T45, T46, T47
- Substitui: D16 (sem account abstraction no MVP)

## Contexto e problema

O modelo não custodial (D2) exige que cada parte assine as próprias ações: criar a negociação, aceitar os termos,
depositar, disputar, liquidar. Mas o cliente que paga por Pix não tem carteira, não sabe guardar frase-semente e não
tem ETH para pagar gás. Sem resolver isso, o produto não chega a quem mais precisa dele.

## Drivers da decisão

- A parte assina com o celular, sem conhecer cripto.
- Continua sendo a parte quem assina (não custodial).
- A parte nunca precisa de ETH.
- Celular perdido não é dinheiro perdido.
- Nada de conta escrita do zero: componentes auditados.

## Opções consideradas

1. Carteira própria (EOA) para cada parte.
2. A plataforma assina em nome das partes.
3. **Smart account com passkey (ERC-4337)**, com paymaster da plataforma.

Para a conta, foram comparados Safe, Coinbase Smart Wallet, OpenZeppelin `Account` e Kernel
([`docs/lld/smart-account-options.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/smart-account-options.md)).

## Decisão

Escolhida a opção 3:

- **Conta (D84, D107):** Safe com módulo ERC-4337, signer de passkey (WebAuthn, curva P-256, ERC-1271) e módulo de
  recuperação social auditado. As assinaturas das partes são verificadas por ERC-1271 (D90).
- **Recuperação (D108, D109):** pela plataforma, depois de KYC, com atraso de **3 dias** que o dono pode cancelar. O
  guardião é o papel `RECOVERY_GUARDIAN` no HSM, com maker-checker e passkeys dos aprovadores conferidas pelo signer.
- **Gás (D88, D110, D111, D112):** `EscrowPaymaster` imutável no modelo verifying. Só patrocina operação com assinatura
  do `PAYMASTER_SIGNER`, válida por 30 minutos, com teto de custo por operação. O signer aplica a política: conta
  cadastrada, destino e seletor permitidos, simulação sem revert, sistema não pausado, limite por conta.
- **Por que a política fica no signer:** as regras de validação do ERC-4337 para bundlers (ERC-7562) não deixam o
  paymaster ler a pausa na factory nem a lista de escrows durante a validação.

## Consequências

- Boas: o cliente usa só o celular e continua assinando; o Safe é o mesmo stack da governança (D9); o paymaster
  independe do formato de chamada da conta; recuperação sem perder tudo.
- Ruins / riscos aceitos:
  - mais infraestrutura: bundler e `EntryPoint`, com versões a fixar na configuração;
  - mais gás por operação (proxy, módulos e verificação P-256, cujo custo depende do precompile da rede, OPEN-21);
  - operação patrocinada que reverte gasta o gás da plataforma: por isso o signer simula antes;
  - a plataforma tem poder de recuperação, limitado pelo atraso de 3 dias e pela possibilidade de o dono cancelar
    (T42);
  - duas chaves críticas novas no HSM: `RECOVERY_GUARDIAN` e `PAYMASTER_SIGNER` (T41).
- Impacto em diagramas, testes e operação: view `C2-AccountAbstraction`; sequência 01; fluxo
  [`docs/lld/flows/paymaster/`](https://github.com/renancorreadev/smart-escrow-contracts/tree/main/docs/lld/flows/paymaster/); bundler na stack do laboratório; alertas de saldo do paymaster e de recuperação em
  curso.

## Links

[`docs/lld/smart-account-options.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/smart-account-options.md), [`docs/lld/flows/paymaster/escrow-paymaster.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/paymaster/escrow-paymaster.md),
`../uml/sequence/01-criacao-com-voucher.mmd`, view `C2-AccountAbstraction` em `../c4/workspace.dsl`, ADR 0001,
ADR 0003, ADR 0005.
