# Threat model: Smart Escrow

> Status: **TO-BE**. Nada foi implementado, então toda ameaça é hipótese e toda evidência é um teste a escrever.
> Base: `../c4/workspace.dsl` e as decisões D1–D112 de `../README.md` (sincronizado com o LLD dos contratos em
> 2026-12-12). Método: DFD + STRIDE por elemento e por fluxo que cruza fronteira de confiança.

## Escopo, ativos e atores

**Dentro do escopo:** escrow-api (com conciliação e payout por Pix), tx-manager, event-indexer, audit-service,
signer-service + SoftHSM2, bundler ERC-4337, MongoDB, base de auditoria, base do signer, Kafka, Keycloak, Vault, a
stack de observabilidade e os contratos (`EscrowFactory`, `Escrow`, `BrlToken`, `ReceivableNFT`, `IdentityRegistry`,
`AuditAnchor`, `EscrowPaymaster`, `DeploymentBootstrap`, Beacon, `AccessManager`, Timelock, Safe, `EntryPoint` e as
smart accounts das partes).

**Fora do escopo:** os sistemas internos do banco (Pix, conciliação, KYC), os dispositivos das partes e a
infraestrutura física. A integridade deles é premissa; as interfaces com eles estão no escopo.

| ID | Ativo | Por que importa |
| --- | --- | --- |
| A1 | Fundos custodiados nos escrows (contrapartidas on-chain) | perda financeira direta |
| A2 | Chaves secp256k1 por papel no HSM (D39) | quem assina como `ATTESTOR` libera contrapartidas off-chain |
| A3 | Vouchers EIP-712 e passkeys de operadores | controlam quem cria escrow e quem aprova atestação |
| A4 | Integridade e completude da auditoria | prova regulatória; base de qualquer investigação |
| A5 | Dados pessoais e de KYC (off-chain) | LGPD e sigilo bancário |
| A6 | Ordem e unicidade das tx da plataforma (nonce) | travamento ou tx duplicada |
| A7 | Governança: upgrade, pausa, taxa e papéis | controla todos os contratos de uma vez |
| A8 | Credenciais: tokens OIDC, usuários dinâmicos do Mongo, certificados mTLS | porta de entrada para os demais ativos |
| A9 | NFT do recebível | direito de receber o pagamento |
| A10 | Disponibilidade da liquidação | escrow parado é dinheiro parado |
| A11 | Lastro do BRL: reais congelados na conta bolsão (D75) | BRL sem lastro faz a plataforma "pagar" o que não recebeu |
| A12 | Smart accounts das partes (D107) | quem controla a conta decide pela parte e recebe o recebível |
| A13 | Depósito de gás do paymaster no `EntryPoint` (D88) | sem gás patrocinado, as partes não operam |

| Ator | Confiança |
| --- | --- |
| Cliente (comprador, vendedor, detentor) | não confiável; autenticado e com KYC |
| Operador | parcialmente confiável; limitado por alçada e maker-checker (D36) |
| Árbitro | confiável só para as disputas atribuídas a ele |
| Signatários do Safe | confiáveis em quórum (2/3), nunca individualmente |
| Parceiros (bolsão, fontes de evidência) | não confiáveis; mensagem autenticada e conciliada |
| Equipe SOC | só leitura de auditoria e observabilidade |
| Atacante externo, insider e dependência comprometida | adversários considerados |

## Fronteiras de confiança

| ID | Fronteira | O que a atravessa |
| --- | --- | --- |
| TB1 | Internet → aplicação | chamadas REST de clientes e operadores; `UserOperation` das smart accounts para o bundler |
| TB2 | Parceiros → aplicação | webhook do Pix, prova de conciliação, evidências, status de KYC; ordens de Pix para o banco |
| TB3 | Aplicação → dados e mensageria | Mongo, base de auditoria, Kafka |
| TB4 | Aplicação → assinatura | pedidos ao signer-service (tx e typed data) |
| TB5 | Aplicação → identidade e segredos | JWKS do Keycloak, credenciais do Vault |
| TB6 | Plano de administração | admin do Keycloak, root/admin do Vault, admin do Mongo e do Kafka |
| TB7 | Off-chain → on-chain | RPC, contratos e eventos |
| TB8 | Governança | Safe → Timelock → contratos |
| TB9 | Cadeia de suprimento | dependências, build, imagens |

## DFD

```mermaid
flowchart LR
  subgraph TB1["TB1 Internet"]
    CLI(("Cliente: app + passkey"))
    OPE(("Operador + passkey"))
    BND["Bundler ERC-4337"]
  end
  subgraph TB2["TB2 Banco e parceiros"]
    BOL["Banco: conta bolsao e Pix"]
    CNC["Sistema de conciliacao"]
    EVD["Fontes de evidencia"]
    KYC["Sistema de KYC do banco"]
  end
  subgraph IDS["TB5 Identidade e segredos"]
    KC["Keycloak - 2 realms"]
    VLT["Vault"]
  end
  subgraph APP["Zona de aplicacao"]
    API["escrow-api"]
    TXM["tx-manager"]
    IDX["event-indexer"]
    AUD["audit-service"]
  end
  subgraph DATA["TB3 Dados e mensageria"]
    MDB[("MongoDB")]
    ADB[("Base de auditoria")]
    KFK[["Kafka"]]
  end
  subgraph SIGN["TB4 Assinatura"]
    SIG["signer-service"]
    HSM[("SoftHSM2 - chaves por papel")]
    SDB[("Base do signer: passkeys e log")]
  end
  SECTOOL(("Ferramenta de cadastro - time de seguranca"))
  subgraph CHAIN["TB7 Rede EVM"]
    RPC["No RPC"]
    EP["EntryPoint"]
    ACC["Smart accounts das partes"]
    PM["EscrowPaymaster"]
    CTR["Contratos do Smart Escrow"]
  end
  subgraph GOV["TB8 Governanca"]
    SAFE(("Signatarios do Safe"))
  end
  CLI -->|"OIDC + PKCE + MFA"| KC
  CLI -->|"HTTPS + token DPoP ou mTLS"| API
  OPE -->|"HTTPS + token + assercao WebAuthn"| API
  CLI -->|"UserOperation assinada com passkey"| BND
  CLI -->|"pede patrocinio"| API
  BND -->|"handleOps"| EP
  EP -->|"validateUserOp e execucao"| ACC
  EP -->|"validatePaymasterUserOp"| PM
  ACC -->|"chamadas das partes"| CTR
  API -->|"mTLS: assinatura de patrocinio"| SIG
  BOL -->|"webhook Pix: mTLS ou HMAC"| API
  API -->|"mTLS: prova de conciliacao"| CNC
  API -->|"mTLS: ordem de Pix"| BOL
  EVD -->|"HTTPS assinado"| API
  API -->|"JWKS"| KC
  API -->|"AppRole"| VLT
  TXM -->|"AppRole"| VLT
  API -->|"estado + outbox, usuario dinamico"| MDB
  API -->|"outbox: tx.requested, audit.events"| KFK
  KFK -->|"tx.requested por signer"| TXM
  TXM -->|"nonce e estados"| MDB
  TXM -->|"mTLS: tx a assinar"| SIG
  API -->|"mTLS: voucher EIP-712"| SIG
  SIG -->|"PKCS11"| HSM
  SIG -->|"le passkeys, append no log"| SDB
  SECTOOL -->|"cadastro com maker-checker"| SDB
  KYC -->|"mTLS: status de KYC"| API
  TXM -->|"eth_sendRawTransaction"| RPC
  IDX -->|"eth_getLogs"| RPC
  IDX -->|"escrow.events"| KFK
  KFK -->|"audit.events"| AUD
  AUD -->|"append encadeado"| ADB
  AUD -->|"pedido de ancoragem"| KFK
  RPC --> CTR
  SAFE -->|"proposta 2 de 3 + timelock 48 h"| RPC
```

## Escalas

- **Probabilidade:** Baixa (exige várias falhas ou acesso privilegiado), Média (um passo de um atacante motivado)
  ou Alta (ataque comum e automatizável).
- **Severidade:** combinação de impacto e probabilidade, em quatro níveis: **Crítica**, **Alta**, **Média** e **Baixa**.
- **Status:** `Proposto` (controle desenhado, sem teste) até que um teste comprove. A partir daí, `Mitigado`.

## Ameaças

Responsáveis: **BE** = time de backend, **SC** = time de contratos, **SEC** = segurança e plataforma,
**NEG** = área de negócio e compliance. A coluna Evidência é o teste que transforma `Proposto` em `Mitigado`.

### TB1 e TB5: identidade e API

| ID | STRIDE | Ameaça | Ativo | Fronteira | Pré-condição | Impacto | Prob. | Severidade | Controle | Responsável | Evidência | Risco residual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T01 | S | Token de acesso roubado (XSS, malware) e reutilizado | A8 | TB1 | token exfiltrado | atacante age como o cliente | Média | Alta | FAPI 2.0: token atrelado (DPoP ou mTLS), TTL ~5 min, PKCE (D32) | BE | token sem prova DPoP retorna 401 | Baixo | Proposto |
| T02 | E | Escalada no Keycloak (CVE-2026-9797, -17526, -94215, -18571, -15572) cria operador falso | A8, A1 | TB6 | acesso ao plano de admin ou papel admin parcial | atestação indevida e leitura de dados | Média | Crítica | D32 (admin fora da rede, sem DCR, impersonation e FGAP); D34 (autorização na app); D37 (passkey cadastrada na app) | SEC | operador válido no IdP, mas sem passkey na app, não aprova | Médio: leitura de dados | Proposto |
| T03 | I, E | BOLA: cliente lê ou altera escrow de terceiros trocando o id | A5, A1 | TB1 | id de escrow conhecido | vazamento e ação indevida | Alta | Alta | `AuthorizationPolicies` por objeto: só partes vinculadas por SIWE, árbitro atribuído ou detentor atual | BE | acesso cruzado entre dois clientes retorna 404 | Baixo | Proposto |
| T04 | S | Replay de mensagem SIWE para vincular carteira alheia | A9, A5 | TB1 | mensagem SIWE capturada | escrows em nome de outro endereço | Média | Alta | nonce SIWE de uso único, domínio, `chainId` e expiração | BE | reenviar a mesma mensagem falha | Baixo | Proposto |
| T05 | T | Mass assignment ou BOPLA altera campo protegido (taxa, partes, alçada) | A1 | TB1 | DTO aceita campos extras | termos adulterados | Média | Alta | DTOs explícitos por operação; rejeitar campos desconhecidos | BE | payload com `feeBps` extra retorna 400 | Baixo | Proposto |
| T06 | D | Flood de criação de escrows e vouchers | A10 | TB1 | cliente autenticado abusivo | custo e indisponibilidade | Alta | Média | rate limit e cota por cliente; limite de vouchers abertos; tamanho máximo de payload | BE | teste de carga com limites | Baixo | Proposto |
| T07 | S | Phishing ou cadastro fraudulento de passkey de operador | A3 | TB1, TB6 | processo de cadastro fraco | aprovações forjadas | Baixa | Alta | cadastro de passkey com maker-checker do time de segurança; revogação imediata; passkeys resistentes a phishing | SEC | cadastro sem segunda aprovação é recusado | Baixo | Proposto |

### TB2: parceiros e evidências

| ID | STRIDE | Ameaça | Ativo | Fronteira | Pré-condição | Impacto | Prob. | Severidade | Controle | Responsável | Evidência | Risco residual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T08 | S, T | Webhook do bolsão forjado ou reenviado (pagamento fiat falso) | A1 | TB2 | endpoint conhecido | contrapartida de pagamento dada como cumprida sem dinheiro | Média | Crítica | mTLS ou HMAC + timestamp + id único (inbox); conciliação com o extrato antes de atestar | BE | replay e assinatura inválida rejeitados | Baixo | Proposto |
| T09 | T | Evidência falsa de entrega (fonte comprometida ou operador desonesto) | A1 | TB2 | evidência aceita sem checagem | liberação indevida | Média | Alta | alçada + maker-checker acima de R$ 50.000 (D36); hash da evidência on-chain; auditoria ancorada (D28) | NEG, BE | atestação acima da alçada sem checker é recusada | Médio: conluio ou valor abaixo da alçada | Proposto |
| T10 | R | Operador nega ter pedido ou aprovado a atestação | A4 | TB1 | — | disputa sem prova | Baixa | Média | assinatura WebAuthn sobre o hash da ação (D37); evento de auditoria com ator verificado | BE | evento contém id da credencial e hash da ação | Baixo | Proposto |
| T37 | S, T | Status de KYC forjado (mensagem falsa ou sistema de KYC comprometido) registra endereço do atacante como KYC válido | A9, A1 | TB2 | canal de KYC sem autenticação forte | atacante recebe o NFT do recebível e o pagamento | Baixa | Alta | mTLS com o sistema de KYC; inbox anti-replay; registro on-chain pelo `KYC_REGISTRAR` só a partir de mensagem autenticada; conciliação periódica com a fonte | BE, SEC | mensagem sem mTLS ou repetida é rejeitada | Médio: depende da integridade do sistema de KYC | Proposto |
| T11 | T, E | Insider altera o limite da alçada para fugir do maker-checker | A1 | TB6 | acesso à configuração | atestações grandes sem segunda pessoa | Baixa | Alta | mudança de alçada é ela mesma uma ação com maker-checker e auditada; valor lido de fonte versionada | BE, SEC | alterar a alçada sem checker é recusado | Baixo | Proposto |

### TB3 e TB4: mensageria, dados e assinatura

| ID | STRIDE | Ameaça | Ativo | Fronteira | Pré-condição | Impacto | Prob. | Severidade | Controle | Responsável | Evidência | Risco residual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T12 | S, T | Produtor falso publica `tx.requested` na partição do `ATTESTOR` | A1, A2 | TB3 | Kafka sem autenticação ou credencial vazada | signer assina atestação que ninguém aprovou | Média | Crítica | Kafka com mTLS + ACL por tópico (só a escrow-api produz `tx.requested` de atestação); **N1**: signer exige a prova de aprovação | SEC, BE | produtor sem ACL é recusado; signer recusa atestação sem prova | Médio até N1 | Proposto |
| T13 | E | escrow-api ou tx-manager comprometido pede atestações indevidas ao signer | A1, A2 | TB4 | RCE ou dependência maliciosa | liberação de contrapartidas off-chain | Baixa | Crítica | **N1**: o signer confere a asserção WebAuthn do operador (e do checker, acima da alçada) sobre o payload final antes de assinar como `ATTESTOR` | BE | pedido sem asserção válida é recusado | Baixo com N1; Alto sem | Proposto |
| T14 | E | `SETTLER` comprometido dispara liquidações | A1 | TB4 | chave ou serviço comprometido | nenhuma liquidação indevida: o contrato só liquida com as duas contrapartidas OK | Baixa | Baixa | condições checadas on-chain; `settle` é idempotente | SC | `settle` sem contrapartidas OK reverte | Baixo | Proposto |
| T38 | T, E | Passkey falsa gravada direto em `signer_passkeys` (credencial de escrita vazada ou admin do Mongo) | A3, A1 | TB4, TB6 | acesso de escrita à base do signer | anula a D40: atacante aprova atestações | Baixa | Crítica | só a ferramenta de cadastro escreve (D58); o signer tem só leitura; **cada passkey leva a assinatura de dois membros do time de segurança, conferida pelo signer (D59)**; evento de auditoria por cadastro | SEC | passkey gravada direto no banco, sem as duas assinaturas, é ignorada pelo signer | Baixo: exige o banco **e** duas chaves de cadastro | Proposto |
| T39 | S, E | Chave `BRL_MINTER` roubada emite BRL sem Pix congelado ("paga" negociações sem dinheiro) | A1, A10 | TB4 | chave ou serviço comprometido | o vendedor vê "pago" e entrega o bem; o banco não tem os reais para o Pix | Baixa | Crítica | D78 no contrato (só escrow `Active`, valor exato, uma vez); **conciliação Pix → emissão (OPEN-17)**; alerta de divergência entre `totalSupply` e saldo congelado | SEC, BE | emissão sem Pix conciliado é recusada (D81) | Baixo: a prova de conciliação é assinada pelo sistema de conciliação do banco (D86) | Proposto |
| T41 | D, E | Abuso do paymaster: drenar o depósito de gás com chamadas patrocinadas inúteis ou fora dos nossos contratos | A10 | TB7 | paymaster aceita qualquer chamada | gás da plataforma esgotado; partes sem conseguir operar | Média | Média | paymaster verifying (D110): só patrocina com assinatura do `PAYMASTER_SIGNER`, que confere destino, seletor, simulação, pausa e limite por conta; assinatura válida por 5 min (D119); teto de custo por operação on-chain; depósito no `EntryPoint` pequeno e recarregado uma vez por dia, que limita a perda diária (D119); alerta de saldo | SC, BE | operação sem assinatura de patrocínio é recusada; operação fora da política não recebe assinatura | Baixo; se a chave `PAYMASTER_SIGNER` vazar, a perda fica limitada ao depósito do dia | Proposto |
| T42 | S, E | Recuperação de conta usada para tomar a smart account de um cliente (KYC fraudado ou insider) | A1, A9 | TB1, TB6 | processo de recuperação fraco | atacante controla a conta: recebe o NFT e decide pela parte | Baixa | Alta | atraso de 3 dias cancelável pelo dono (D108); guardião `RECOVERY_GUARDIAN` no HSM com maker-checker e passkeys conferidas pelo signer (D109); aviso ao cliente em dois ou mais canais e conta sem patrocínio durante a recuperação (D120, I-O18); evento de auditoria. Modelo de confiança: **a recuperação é controlada pelo banco** | SEC | recuperação sem aprovação é recusada pelo signer; o dono cancela durante o atraso | Baixo; Médio para cliente que não vê o aviso em 3 dias | Proposto |
| T40 | D, R | O banco não faz o Pix depois de `Settled` ou `Refunded` (falha, atraso ou erro de conciliação) | A1, A10 | TB7 | processo de pagamento off-chain falha | vendedor ou comprador sem o dinheiro, embora o contrato diga que foi pago | Média | Alta | Pix disparado pelo evento indexado, com `eventId` como chave de idempotência; alerta de evento sem Pix (I-O14); trilha ancorada | BE | evento indexado sem Pix dentro do prazo gera alerta | Médio: depende do processo do banco | Proposto |
| T15 | I | Extração de chave do SoftHSM2 (token em disco + PIN) | A2 | TB4 | acesso ao host do signer | chave roubada; atacante assina fora da política | Média (lab) | Crítica | só no laboratório; em produção, HSM FIPS 140-3 nível 3; PIN fora do código; rotação por papel (D39) | SEC | inventário: sem chave ou PIN no git | Alto no lab, aceito; Baixo em produção | Proposto |
| T16 | E | Chave de papel comprometida e o revogar depende de timelock de 48 h | A1, A2 | TB8 | chave vazada | 48 h de uso indevido | Baixa | Crítica | **N2**: pausa emergencial pelo Safe sem timelock e revogação de papel com atraso zero; despausar e upgrade continuam com timelock | SC | pausar sem timelock bloqueia atestar e liquidar | Baixo | Proposto |
| T17 | T | Nonce race entre réplicas (rebalance do Kafka) | A6 | TB3 | duas instâncias na mesma partição | nonce duplicado ou buraco | Média | Alta | partição por signer + lease + índice único `(chainId, signer, nonce)` | BE | teste de concorrência com N réplicas | Baixo | Proposto |
| T18 | D | Tx presa no mempool bloqueia o papel | A6, A10 | TB7 | gas baixo ou rede congestionada | atestações e liquidações paradas | Média | Média | substituição com mesmo nonce e fee maior; alerta de idade da tx; partição por papel (D39) | BE | tx presa é substituída automaticamente | Baixo | Proposto |
| T19 | E | Credencial de banco de um serviço usada para outro fim | A5, A4 | TB3 | credencial vazada | leitura ou escrita indevida | Média | Alta | usuário dinâmico por serviço com TTL (D27) e papel mínimo; usuário só-append na auditoria | SEC | credencial do indexer não grava em `escrows` | Baixo | Proposto |
| T20 | I | Tokens, chaves ou dados pessoais em logs e traces | A5, A8 | TB3 | log sem redação | vazamento | Alta | Alta | logs estruturados com campos tipados; redação no OTel Collector; signer nunca registra payload | BE, SEC | busca automática por padrões de segredo e CPF nos logs de teste | Baixo | Proposto |
| T21 | T | Admin do Mongo reescreve a auditoria | A4 | TB6 | acesso de admin ao banco | trilha falsificada | Baixa | Alta | cadeia de hashes + raiz Merkle ancorada on-chain (D28); `AuditVerifier` periódico | BE | adulterar um evento é detectado na verificação | Baixo: janela entre âncoras | Proposto |
| T22 | R | Evento de auditoria perdido (crash antes de registrar) | A4 | TB3 | auditoria fora da transação | ação sem trilha | Média | Alta | evento gravado no outbox da mesma transação; falha de auditoria bloqueia ação privilegiada | BE | rollback não gera evento de sucesso | Baixo | Proposto |

### TB7 e TB8: on-chain e governança

| ID | STRIDE | Ameaça | Ativo | Fronteira | Pré-condição | Impacto | Prob. | Severidade | Controle | Responsável | Evidência | Risco residual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T23 | T | Replay do voucher em outra chain, outra factory ou duas vezes | A3 | TB7 | voucher capturado | escrow não autorizado | Média | Alta | domínio EIP-712 (`chainId`, `verifyingContract`), deadline, uso único por `escrowId` | SC | teste Foundry de reuso, chain e deadline | Baixo | Proposto |
| T24 | T | Front-running: atacante copia o voucher do mempool e cria o escrow antes | A1, A3 | TB7 | voucher visível no mempool | escrow sequestrado | Média | Alta | **N5**: o voucher fixa o endereço do comprador e a factory exige `msg.sender` igual a ele | SC | outra conta com o mesmo voucher reverte | Baixo | Proposto |
| T25 | E | `initialize` do BeaconProxy chamado por terceiros | A1 | TB7 | proxy criado sem init | escrow com partes falsas | Baixa | Crítica | criar e inicializar na mesma tx pela factory; inicializador restrito à factory; `_disableInitializers` na implementação | SC | chamada externa a `initialize` reverte | Baixo | Proposto |
| T26 | T | Token não padrão na contrapartida (fee-on-transfer, rebase, hooks) quebra a contabilidade | A1 | TB7 | token arbitrário aceito | saldo menor que o devido | Média | Alta | **N7**: allowlist de tokens por governança; checagem de saldo antes e depois; `ReentrancyGuard` e CEI | SC | fuzz com token que cobra taxa | Baixo | Proposto |
| T27 | T | Arredondamento da taxa ou bug deixa o custodiado menor que o devido | A1 | TB7 | bug aritmético | perda de fundos | Baixa | Crítica | invariante: saldo do escrow = soma das contrapartidas depositadas e não liquidadas; taxa arredondada para baixo; `MAX_FEE_BPS` | SC | teste de invariante com handler | Baixo | Proposto |
| T28 | T | Corrida entre `settle` e `refund` perto do prazo | A1 | TB7 | tx no limite do deadline | dois desfechos possíveis | Média | Média | o deadline é o prazo para **cumprir**: `refund` só em `Active` depois do deadline; em `Ready`, só `settle` (I-C6) | SC | teste nos dois lados do deadline, com a última contrapartida cumprida no limite | Baixo | Proposto |
| T29 | D | KYC do detentor do NFT revogado bloqueia a liquidação | A9, A10 | TB7 | KYC expira com o escrow aberto | dinheiro retido | Média | Média | **N6**: política de negócio (reter até regularizar ou pagar ao cedente original) | NEG | — | Pendente | Proposto |
| T30 | E | Upgrade malicioso ou com bug | A7, A1 | TB8 | 2 de 3 signatários comprometidos ou erro de revisão | todos os escrows afetados | Baixa | Crítica | Safe 2/3 + timelock 48 h; monitor de operações agendadas; checagem de storage layout | SC, SEC | alerta quando uma operação é agendada | Médio | Proposto |
| T31 | S | RPC malicioso ou MITM devolve estado ou receipt falso | A6, A1 | TB7 | RPC fora do registro ou sem TLS | estado off-chain errado | Baixa | Alta | RPC só do `ChainRegistry`; checar `chainId` na partida; em produção, comparar mais de um nó | BE | `chainId` divergente impede a partida | Médio no lab | Proposto |
| T32 | T | Reorg ou evento de contrato falso entra na trilha | A4, A1 | TB7 | indexer sem validação | estado off-chain errado | Média | Alta | emissor conferido pelo endereço CREATE2; confirmações; `ReorgHandler` | BE | `anvil_reorg` e contrato impostor | Baixo | Proposto |
| T33 | I | Dado pessoal reversível on-chain (hash de CPF ou de termos de baixa entropia) | A5 | TB7 | hash simples de dado previsível | identificação do cliente | Média | Alta | **N4**: on-chain só compromissos com sal secreto (HMAC) ou hash de documento com nonce | BE, SC | revisão de todos os campos on-chain | Baixo | Proposto |

### TB9: cadeia de suprimento

| ID | STRIDE | Ameaça | Ativo | Fronteira | Pré-condição | Impacto | Prob. | Severidade | Controle | Responsável | Evidência | Risco residual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T34 | T, E | Dependência maliciosa no signer, no tx-manager ou nos contratos | A2, A1 | TB9 | dependência comprometida | assinatura indevida ou backdoor | Média | Crítica | SBOM + SCA (D30); versões fixadas; revisão de mudança de dependência; Gitleaks, Semgrep e Slither no CI; imagens assinadas com cosign e conferidas no deploy (D121) | SEC | SBOM gerado a cada build; SCA sem achado crítico aberto; imagem sem assinatura válida não sobe | Médio: dependência maliciosa ainda desconhecida passa pelos scanners (R3 fechado) | Proposto |
| T35 | T | Desenvolvedor comprometido altera a política do signer | A2 | TB9 | conta de dev tomada | signer assina fora da regra | Baixa | Crítica | hoje, só revisão manual (R3); recomendado: duas aprovações e CODEOWNERS no signer | SEC | — | **Alto** (R3) | Proposto |
| T36 | E | Vault em modo dev ou com root token exposto | A8 | TB6 | laboratório | todas as credenciais | Alta (lab) | Alta | só no laboratório; produção exige ADR de unseal (R4) | SEC | — | Aceito no lab | Proposto |

### Sincronização com o LLD: banco, account abstraction e deploy

| ID | STRIDE | Ameaça | Ativo | Fronteira | Pré-condição | Impacto | Prob. | Severidade | Controle | Responsável | Evidência | Risco residual | Status |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| T43 | S, T | Prova de conciliação forjada (chave do sistema de conciliação do banco comprometida) | A11 | TB2 | chave de conciliação vazada | BRL emitido sem reais congelados | Baixa | Crítica | assinatura da conciliação conferida pelo signer (D86); conciliação diária `totalSupply` × saldo congelado (I-O13) com alerta | SEC, NEG | prova com assinatura de chave desconhecida é recusada; divergência de conciliação gera alerta | Médio: depende da segurança da chave do banco | Proposto |
| T44 | T, R | Pix de payout para o destinatário errado (vínculo detentor → conta bancária adulterado) | A1, A9 | TB2 | dados de recebimento alteráveis sem controle | dinheiro pago a terceiro | Baixa | Alta | destino do Pix só da conta do cliente com KYC no banco; troca de conta com maker-checker e atraso; `eventId` como chave de idempotência do Pix (I-O14) | BE, NEG | troca de conta sem aprovação é recusada; mesmo evento não gera dois Pix | Médio: depende do processo do banco | Proposto |
| T45 | D | Bundler malicioso ou fora do ar censura ou atrasa `UserOperation` das partes | A10, A13 | TB1 | um único bundler | partes sem conseguir depositar, disputar ou reembolsar a tempo | Média | Média | bundler próprio no laboratório; em produção, mais de um bundler; `refund` e `settle` também por conta comum (`qualquerConta`, `SETTLER`) | BE, SEC | queda do bundler não impede reembolso por outra via | Médio | Proposto |
| T46 | E | Módulo de terceiro da smart account vulnerável (passkey, 4337 ou recuperação) | A12 | TB9 | defeito no módulo ou versão errada | tomada de contas das partes | Baixa | Crítica | módulos auditados do Safe (D107); versões fixadas e bytecode conferido no deploy; acompanhamento de avisos de segurança | SEC | inventário de versões e endereços dos módulos conferido no CI | Médio: risco de terceiro | Proposto |
| T47 | E | Verificação P-256 sem precompile usa verificador em Solidity com defeito ou gás alto | A12, A13 | TB7 | rede sem o precompile (OPEN-21) | assinatura aceita indevidamente ou operações caras | Baixa | Alta | verificador auditado do próprio módulo do Safe; teste na rede do laboratório (OPEN-21) | SC | assinatura P-256 inválida é recusada nos testes | Baixo | Proposto |
| T48 | E | Bootstrap do deploy deixa poder administrativo para trás | A7 | TB8 | erro no script ou no constructor | alguém além do Timelock administra papéis | Baixa | Crítica | bootstrap configura e renuncia na mesma tx (D96); verificações finais do deploy (C03) | SC | `test_Deploy_BootstrapRenounced`, `test_Deploy_DeployerHasNoRoles` | Baixo | Proposto |
| T49 | E | Janela inicial do `grantDelay` (se confirmado o `minSetback`) | A2, A7 | TB8 | primeiros dias após o deploy | Safe concede papel operacional na hora | Baixa | Média | factory nasce pausada e o unpause só é agendado depois do script de verificação dos delays on-chain (D118, substitui a D103); o unpause de 48 h termina depois do `minSetback` | SEC, SC | `test_Deploy_FactoryStartsPaused`; script de verificação PASS antes do agendamento do unpause | Baixo | Proposto |
| T50 | T, R | Pix de entrada vindo de conta fraudada é devolvido pelo MED ou sofre bloqueio cautelar | A1, A10 | TB2 | fraude no pagador | BRL sem lastro ou vendedor pago com dinheiro que precisa voltar | Média | Alta | carência on-chain de 5 dias entre a emissão do BRL e o settle, fotografada na criação e válida também na decisão do árbitro (D133, I-C17); NFT travado na carência (PROP-38); MED antes da liquidação desfeito por `reversePayment`, com o Pix de volta à conta de origem (D135); provisão para contestação depois do payout (R5); conciliação diária (D115) | NEG, BE, SC | settle antes do fim da carência é recusado; reversão devolve o BRL queimado | Baixo antes da liquidação; **Médio** depois (R5). Vendedor orientado a enviar só depois da carência (D137) | Proposto |
| T53 | E, T | Abuso do `reversePayment`: insider ou signer comprometido cancela negociações abertas | A1, A2 | TB4 | chave `PAYMENT_REVERSER` ou fluxo de aprovação comprometido | vendedor perde a venda; negociações legítimas desfeitas | Baixa | Alta | signer exige ordem EIP-712 do banco sobre o mesmo `pixId` e maker-checker (I-O19, PROP-35); só negociação não liquidada (I-C18); bloqueada na pausa (PROP-34); Safe revoga o papel na hora; o dinheiro volta ao pagador original, nunca ao atacante; SOC alerta em todo `PaymentReversed` | SEC, SC | reversão sem ordem ou com uma aprovação é recusada pelo signer; alerta por evento | Baixo | Proposto |
| T51 | T | tx-manager travado (GC, rede) perde o lease, volta e assina ou grava com nonce velho | A2 | TB4 | lease vencido sem fencing | dois envios concorrentes, nonce queimado ou tx substituída | Média | Alta | fencing token: época crescente no lease, gravações condicionais e signer que recusa época menor (D116, I-O16) | BE | teste com réplica pausada além do lease | Baixo | Proposto |
| T52 | T, E | Upgrade com defeito numa implementação do `Escrow` atinge negociações abertas | A1, A7 | TB8 | upgrade de beacon | fundos presos ou regra alterada nas negociações que usam a implementação | Baixa | Crítica | beacon por grupo com versão (D122, I-C19): o defeito fica restrito a um grupo; beacons criados só pela factory, com dono Timelock (PROP-36); grupo novo corrigido sem tocar nas negociações abertas; Timelock de 48 h; pausa global; validação do layout de storage | SC, SEC | upgrade de um grupo não muda a implementação dos outros | Baixo | Proposto |

## Controles novos pedidos pelo threat model

| ID | Controle | Ameaças | Decisão |
| --- | --- | --- | --- |
| N1 | O signer exige, para assinar como `ATTESTOR`, a asserção WebAuthn do operador (e do checker, acima da alçada) sobre o payload final | T12, T13 | **Aceito: D40** |
| N2 | Pausa emergencial e revogação de papel imediatas pelo Safe; despausar e upgrade com timelock | T16 | **Aceito: D41** |
| N3 | Kafka com mTLS e ACL por tópico já no laboratório | T12 | **Aceito: D42** |
| N4 | Referências on-chain como compromisso com sal secreto (HMAC) | T33 | **Aceito: D43** |
| N5 | Voucher fixa o endereço do comprador; a factory exige `msg.sender` igual a ele | T24 | **Aceito: D46** |
| N6 | Pagamento retido até regularizar o KYC do detentor | T29 | **Aceito: D44** (prazo em P14) |
| N7 | Allowlist de tokens aceitos nas contrapartidas on-chain, gerida pela governança | T26 | **Aceito: D47** |

Também foi aceito, sobre o R3: duas aprovações + CODEOWNERS no signer, nos contratos e nas políticas (**D45**).

## Efeito das decisões no risco residual

| ID | Antes | Depois | Motivo |
| --- | --- | --- | --- |
| T12 | Médio | Baixo | ACL no Kafka (D42) e o signer exige a prova de aprovação (D40) |
| T13 | Alto sem N1 | Baixo | D40 |
| T16 | 48 h de exposição | Baixo | D41 |
| T29 | Pendente | Baixo | D44; falta prazo (P14) |
| T35 | Alto | Médio | D45; um dev comprometido precisa de um segundo aprovador |
| T24 | — | Baixo | D46 |
| T26 | — | Baixo | D47 |

O próprio D40 cria uma ameaça nova: **o registro de passkeys do signer vira um alvo**. Se a escrow-api pudesse
cadastrar chaves nele, quem compromete a API cadastraria uma passkey falsa e o controle se anularia. A D48 fecha isso:
o cadastro é um processo separado, com maker-checker do time de segurança (T07).

## Maiores riscos residuais

1. **Supply chain (T34):** as duas aprovações (D45) cobrem a mudança de código, mas uma **dependência** comprometida
   no signer ainda passa só pelo SCA. É o maior risco residual do desenho, e é exatamente o cenário de "perder o
   controle do software".
2. **Atestação off-chain (T09):** conluio entre operadores, ou valores abaixo da alçada, continuam possíveis. A
   mitigação é detectiva: auditoria ancorada e revisão por amostragem.
3. **Laboratório (T15, T36):** SoftHSM2 e Vault em modo dev não protegem chave nem segredo. É aceito porque os dados
   são sintéticos, e precisa de ADR antes de qualquer ambiente real.
