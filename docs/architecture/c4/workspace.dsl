/*
 * Smart Escrow - modelo C4 canonico (Structurizr DSL).
 * Status: TO-BE (proposta em construcao; nada implementado ainda).
 * Decisoes (D1..D112), riscos e pendencias: docs/architecture/README.md
 * LLD dos contratos: smart-escrow-contracts, docs/lld/ (D164)
 * Validar: structurizr-cli validate -workspace docs/architecture/c4/workspace.dsl
 */
workspace "Smart Escrow" "Escrow tokenizado EVM: pagamento em BRL (recibo de reais congelados), entrega on-chain ou atestada, liquidacao DvP e recebivel ERC-721" {

    !identifiers hierarchical

    model {
        comprador = person "Comprador" "Parte que paga por Pix. Usa smart account Safe com passkey no celular (D84, D107); cliente com KYC" "TO-BE"
        vendedor = person "Vendedor" "Parte que entrega. Recebe o NFT do recebivel ao abrir a negociacao; smart account Safe com passkey; cliente com KYC" "TO-BE"
        detentor = person "Detentor do recebivel" "Quem tem o NFT recebe o Pix da liquidacao; smart account com KYC" "TO-BE"
        operador = person "Operador da plataforma" "Atesta contrapartidas off-chain e trata excecoes, por alcada (D36) e com passkey validada pela aplicacao (D37)" "TO-BE"
        signatarios = person "Signatarios da governanca" "Donos do Safe multisig 2 de 3: pausa e revogacao imediatas; upgrade, taxa e papeis via timelock" "TO-BE"
        arbitro = person "Arbitro" "Decide disputas pela propria carteira dentro de 24 dias; papel ARBITER (D56, D67)" "TO-BE"
        qualquerConta = person "Qualquer conta" "Pode chamar o reembolso depois que o prazo vence (sem keeper)" "TO-BE"
        soc = person "Equipe de operacoes e seguranca" "SRE e SOC: dashboards, alertas e investigacao; leitura da auditoria sem poder de escrita" "TO-BE"

        smartEscrow = softwareSystem "Smart Escrow" "Orquestra negociacoes, emite o BRL de recibo, atesta contrapartidas off-chain, patrocina o gas das partes e mantem a trilha off-chain/on-chain" "TO-BE" {

            // ------------------------------------------------------------ Off-chain: deployables
            escrowApi = container "escrow-api" "REST (FAPI 2.0), autorizacao fina, alcadas e maker-checker, vouchers EIP-712, patrocinio de gas, conciliacao e payout por Pix; grava estado + outbox + auditoria na mesma transacao" "Java 21 / Spring Boot 4 / Web3j (so leitura)" "TO-BE" {
                // Adapters de entrada
                restController = component "EscrowController" "Endpoints REST; exige Idempotency-Key; erros em Problem Details (RFC 9457); DTOs explicitos" "Spring MVC" "Adapter-In"
                webhookController = component "WebhookController" "Webhooks do Pix (conta bolsao), de evidencias e de KYC; mTLS ou HMAC + timestamp + id unico no inbox (anti-replay)" "Spring MVC" "Adapter-In"
                resultConsumer = component "ChainResultConsumer" "Consome resultados de tx e eventos de dominio; deduplica pelo inbox" "Spring Kafka" "Adapter-In"
                sponsorshipController = component "SponsorshipController" "Recebe a UserOperation montada pelo app e pede a assinatura de patrocinio ao signer (D110)" "Spring MVC" "Adapter-In"
                // Seguranca
                tokenValidator = component "TokenValidator" "Resource server: valida iss, aud, exp e algoritmo; exige token atrelado ao cliente (mTLS ou DPoP)" "Spring Security 7" "Adapter-In,Security"
                walletLink = component "WalletLinkService" "Vincula usuario a smart account por SIWE (EIP-4361, via ERC-1271) com nonce de uso unico" "Java" "Application,Security"
                authzPolicies = component "AuthorizationPolicies" "Autorizacao fina: objeto (parte da negociacao), agencia, alcada, segregacao de funcoes, estado on-chain e contexto" "Java" "Domain,Security"
                approvalWorkflow = component "ApprovalWorkflow" "Alcada: ate R$ 50.000 um operador; acima, maker-checker; tambem para recuperacao de conta (D109)" "Java" "Domain,Security"
                passkeyVerifier = component "PasskeyVerifier" "WebAuthn validado pela aplicacao; a assinatura cobre o hash exato da acao aprovada" "Java / WebAuthn" "Adapter-Out,Security"
                auditRecorder = component "AuditRecorder" "Evento de auditoria tipado gravado no outbox da mesma transacao; sucesso so apos commit" "Java" "Application,Security"
                // Aplicacao e dominio
                useCases = component "Casos de uso da negociacao" "Propor, aceitar, emitir voucher, cancelar, registrar Pix e pedir emissao de BRL, pedir atestacao, aprovar, pedir liquidacao, aplicar resultado" "Java" "Application"
                payoutService = component "PayoutService" "Sobre Settled, HeldPaymentReleased e Refunded indexados: ordena o Pix ao detentor ou de volta ao comprador; idempotente pelo eventId (D77, I-O14)" "Java" "Application"
                domain = component "Dominio Escrow" "Agregado da negociacao com contrapartidas, estados e regras; nao conhece Spring, Web3j nem Kafka" "Java" "Domain"
                // Ports de saida
                escrowRepoPort = component "EscrowRepository" "Port: le e grava o agregado" "Interface Java" "Port"
                idempotencyPort = component "IdempotencyStore" "Port: chave + hash do payload + resposta gravada" "Interface Java" "Port"
                outboxPort = component "Outbox" "Port: grava mensagens (tx e auditoria) na mesma transacao do agregado" "Interface Java" "Port"
                chainReaderPort = component "EscrowChainReader" "Port: le estado on-chain num bloco de referencia" "Interface Java" "Port"
                voucherSignerPort = component "VoucherSigner" "Port: assina o voucher EIP-712 de criacao" "Interface Java" "Port"
                bankPort = component "BankGateway" "Port: prova de conciliacao assinada (D86) e ordens de Pix (payout e devolucao)" "Interface Java" "Port"
                // Adapters de saida
                mongoAdapter = component "Mongo adapters" "Implementa EscrowRepository, IdempotencyStore e Outbox numa sessao transacional" "Spring Data MongoDB" "Adapter-Out"
                outboxPublisher = component "OutboxPublisher" "Agendado: reivindica lote com lease, publica no Kafka e marca como enviado" "Spring Scheduling / Spring Kafka" "Adapter-Out"
                web3jReader = component "Web3jEscrowReader" "Wrapper gerado da ABI; so eth_call; endereco vem do ChainRegistry" "Web3j" "Adapter-Out"
                voucherClient = component "SignerClient" "Cliente mTLS do signer-service: voucher EIP-712 e assinatura de patrocinio" "Spring RestClient" "Adapter-Out"
                bankClient = component "BankClient" "Cliente mTLS do banco: conciliacao e Pix" "Spring RestClient" "Adapter-Out"
            }
            txManager = container "tx-manager" "Consome pedidos de tx por particao (chave = endereco do signer, um por papel); lease de nonce, simulacao, assinatura, envio, receipt, substituicao e reconciliacao" "Java 21 / Spring Boot 4 / Web3j" "TO-BE" {
                txConsumer = component "TxRequestConsumer" "Consome os topicos de pedido; confere papel x topico (D57); guarda as provas junto da intencao; commit do offset so depois de persistir" "Spring Kafka" "Adapter-In"
                reconcileJob = component "ReconciliationJob" "Agendado: revisa tx nao terminais e o nonce da conta contra a rede" "Spring Scheduling" "Adapter-In"
                submitUseCase = component "SubmitTransactionUseCase" "Orquestra RECEIVED ate PENDING: valida, simula, reserva nonce, assina, envia" "Java" "Application"
                reconcileUseCase = component "ReconcileTransactionUseCase" "Decide: avanca, reenvia os mesmos bytes, substitui, cancela (D49) ou pede humano" "Java" "Application"
                txDomain = component "Dominio TransactionIntent" "Maquina de estados da tx, tentativas da linhagem, politica de gas e de substituicao" "Java" "Domain"
                txStorePort = component "TransactionStore" "Port: intencao idempotente, estados e linhagem" "Interface Java" "Port"
                noncePort = component "NonceAllocator" "Port: reserva atomica do proximo nonce por (chain id, signer) com lease" "Interface Java" "Port"
                signerPort = component "TransactionSigner" "Port: assina a tx; nunca expoe a chave" "Interface Java" "Port"
                chainGatewayPort = component "ChainGateway" "Port: simular, enviar, buscar tx e receipt, nonce da conta" "Interface Java" "Port"
                resultPort = component "TxResultPublisher" "Port: publica o resultado da tx" "Interface Java" "Port"
                txMongoAdapter = component "Mongo adapters" "Implementa TransactionStore e NonceAllocator; tx_outbox na mesma transacao" "Spring Data MongoDB" "Adapter-Out"
                signerClient = component "SignerServiceClient" "Cliente mTLS do signer-service" "Spring RestClient" "Adapter-Out"
                web3jGateway = component "Web3jChainGateway" "eth_call, eth_estimateGas, eth_sendRawTransaction, receipts, eth_getTransactionCount" "Web3j" "Adapter-Out"
                kafkaResultAdapter = component "KafkaTxResultPublisher" "Publica tx.result com chave = id da intencao" "Spring Kafka" "Adapter-Out"
            }
            eventIndexer = container "event-indexer" "Le logs por topico, valida o emissor pelo endereco CREATE2 esperado, trata reorg, avanca checkpoint e publica eventos de dominio" "Java 21 / Spring Boot 4 / Web3j" "TO-BE" {
                scanJob = component "LogScanJob" "Agendado: le faixas de blocos ate a cabeca segura (latest - confirmacoes)" "Spring Scheduling" "Adapter-In"
                indexUseCase = component "IndexLogsUseCase" "Decodifica, valida o emissor, deduplica, grava e publica; avanca o checkpoint por ultimo" "Java" "Application"
                reorgHandler = component "ReorgHandler" "Compara hash do bloco do checkpoint; em divergencia recua e reprocessa" "Java" "Domain"
                knownEscrows = component "KnownEscrowRegistry" "Escrows validos: EscrowCreated da factory conferido com o endereco CREATE2 calculado" "Java" "Domain"
                logReaderPort = component "ChainLogReader" "Port: eth_getLogs paginado e cabecalhos de bloco" "Interface Java" "Port"
                checkpointPort = component "CheckpointStore" "Port: ultimo bloco processado (numero + hash)" "Interface Java" "Port"
                eventStorePort = component "ProcessedEventStore" "Port: evento unico por (chain id, tx hash, log index)" "Interface Java" "Port"
                eventPubPort = component "DomainEventPublisher" "Port: publica eventos de dominio" "Interface Java" "Port"
                idxWeb3j = component "Web3jLogReader" "eth_getLogs por topico e faixa; eth_getBlockByNumber" "Web3j" "Adapter-Out"
                idxMongo = component "Mongo adapters" "Implementa CheckpointStore e ProcessedEventStore; indexer_outbox na mesma transacao" "Spring Data MongoDB" "Adapter-Out"
                idxKafka = component "KafkaEventPublisher" "Publica escrow.chain.events com chave = endereco do escrow" "Spring Kafka" "Adapter-Out"
            }
            auditService = container "audit-service" "Consome eventos de auditoria, encadeia por hash, grava na base de auditoria e pede a ancoragem periodica da raiz Merkle on-chain" "Java 21 / Spring Boot 4" "TO-BE,Security" {
                auditConsumer = component "AuditEventConsumer" "Consome audit.events; deduplica pelo id do evento" "Spring Kafka" "Adapter-In"
                hashChain = component "HashChainAppender" "Cada evento guarda o hash do anterior; escrita so por append" "Java" "Domain"
                anchorJob = component "MerkleAnchorJob" "Agendado: calcula a raiz Merkle do lote e pede tx de ancoragem (chave de idempotencia = raiz)" "Spring Scheduling" "Application"
                auditVerifier = component "AuditVerifier" "Recalcula a cadeia e compara com as raizes ancoradas on-chain" "Java" "Application"
            }
            signer = container "signer-service" "Fronteira de confianca: assina tx, typed data e patrocinio so dentro da politica de cada papel (BRL_MINTER, ATTESTOR, SETTLER, TERMS_APPROVER, KYC_REGISTRAR, AUDIT_ANCHOR, PAYMENT_REVERSER, RECOVERY_GUARDIAN, PAYMASTER_SIGNER); chaves nunca saem do HSM" "Java 21 / PKCS#11 / SoftHSM2" "Signer,TO-BE" {
                signController = component "SignController" "Endpoints de tx (cliente mTLS do tx-manager) e de voucher e patrocinio (cliente mTLS da escrow-api)" "Spring MVC" "Adapter-In"
                signingPolicy = component "SigningPolicy" "Chain id, seletor por papel, destino conferido offline por CREATE2, limites de gas e valor = 0; dominio e deadline do voucher; tx de cancelamento (D49)" "Java" "Domain"
                approvalVerifier = component "ApprovalProofVerifier" "Confere as assercoes WebAuthn dos aprovadores: atestacao acima da alcada (D40), recuperacao de conta (D109) e reversao por MED (D135)" "Java / WebAuthn" "Domain,Security"
                conciliationVerifier = component "ConciliationProofVerifier" "Para BRL_MINTER: confere a prova tipada do sistema de conciliacao do banco (dominio, finalidade, escrow, valor, id do Pix, validade; id usado uma vez) (D81, D114). Para PAYMENT_REVERSER: ordem de reversao do banco sobre o mesmo id do Pix (D135)" "Java" "Domain,Security"
                sponsorshipPolicy = component "SponsorshipPolicy" "Para PAYMASTER_SIGNER: conta cadastrada, destino e seletor permitidos, simulacao sem revert, sistema nao pausado, limite por conta, validade de 5 min; conta em recuperacao nao e patrocinada (D110, D119, D120)" "Java" "Domain,Security"
                passkeyRegistry = component "OperatorPasskeyRegistry" "Chaves publicas das passkeys dos operadores; so aceita registro com duas assinaturas do time de seguranca (D59)" "Java" "Security"
                pkcs11Signer = component "Pkcs11Signer" "Assina o hash no HSM (CKM_ECDSA), normaliza low-s e calcula o recovery id (v)" "SunPKCS11 / SoftHSM2" "Adapter-Out"
                signAudit = component "SigningAuditLog" "Registra quem pediu, o que foi assinado e a decisao da politica; nunca o material da chave" "Java" "Adapter-Out"
            }
            bundler = container "Bundler ERC-4337" "Recebe UserOperation das smart accounts, simula conforme as regras do ERC-7562 e envia handleOps ao EntryPoint" "Bundler de terceiro (versao a fixar)" "TO-BE,Terceiro"

            // ------------------------------------------------------------ Off-chain: dados, mensageria e seguranca
            mongo = container "MongoDB" "Negociacoes, intencoes idempotentes, transacoes, nonces, outbox/inbox, checkpoints e payouts; usuario dinamico por servico" "MongoDB replica set" "Database,TO-BE"
            signerStore = container "Base do signer" "Registro de passkeys (escrito so pela ferramenta de cadastro do time de seguranca) e log de decisoes de assinatura" "MongoDB (base e papeis separados)" "Database,Security,TO-BE"
            auditStore = container "Base de auditoria" "Eventos encadeados por hash; servicos so gravam, SOC so le, ninguem apaga antes da retencao" "MongoDB (base e papeis separados)" "Database,Security,TO-BE"
            kafka = container "Kafka" "escrow.tx.requested e audit.anchor.requested (particao por signer), escrow.tx.result, escrow.chain.events e audit.events; mTLS e ACL por topico (D42, D57)" "Apache Kafka (KRaft)" "Queue,TO-BE"
            keycloak = container "Keycloak" "So autentica: realm de clientes e realm de funcionarios separados; admin fora da rede da aplicacao (D32)" "Keycloak / OIDC / FAPI 2.0" "IdP,Security,TO-BE"
            vault = container "Vault" "Credenciais dinamicas do MongoDB por servico, com TTL e revogacao (D27)" "HashiCorp Vault" "Security,TO-BE"

            // ------------------------------------------------------------ Observabilidade
            otelCollector = container "OTel Collector" "Recebe traces, metricas e logs; remove dados sensiveis antes de exportar" "OpenTelemetry Collector" "Observability,TO-BE"
            prometheus = container "Prometheus" "Metricas e alertas (nonce, signer, recusas, indexer, outbox, saldo do paymaster, evento sem Pix)" "Prometheus" "Observability,TO-BE"
            loki = container "Loki" "Logs JSON redigidos" "Grafana Loki" "Observability,TO-BE"
            tempo = container "Tempo" "Traces distribuidos" "Grafana Tempo" "Observability,TO-BE"
            grafana = container "Grafana" "Dashboards e alertas correlacionando metricas, logs e traces" "Grafana" "Observability,TO-BE"

            // ------------------------------------------------------------ On-chain: contratos proprios
            factory = container "EscrowFactory" "Cria negociacoes por CREATE2 no beacon do grupo ativo, com voucher EIP-712 e aceite do vendedor (ERC-1271); grupos de implementacao; pausa global com relogio acumulado; taxa, carencia e allowlist (D68, D74, D94, D122, D133)" "Solidity / UUPS" "Contract,TO-BE"
            escrowInstance = container "Escrow (um por negociacao)" "Contrapartidas, emissao do BRL (fundPayment), atestacao, liquidacao DvP apos a carencia (D133), disputa, reembolso, reversao por MED (D135) e devolucao pull (D99)" "Solidity / BeaconProxy" "Contract,TO-BE"
            brlToken = container "BrlToken" "Recibo BRL 1:1 dos reais congelados; emitido so via escrow, sem transferencia, queimado no desfecho (D75, D76)" "Solidity / ERC-20 restrito / UUPS" "Contract,TO-BE"
            receivableNft = container "ReceivableNFT" "Recebivel condicionado a entrega; so para KYC, travado em disputa e nos 3 dias antes do prazo (D26, D60)" "Solidity / ERC-721 / UUPS" "Contract,TO-BE"
            identityRegistry = container "IdentityRegistry" "Validade de KYC por endereco, sem dado pessoal" "Solidity / UUPS" "Contract,TO-BE"
            auditAnchor = container "AuditAnchor" "Raizes Merkle da auditoria em sequencia continua (D73)" "Solidity / UUPS" "Contract,TO-BE"
            paymaster = container "EscrowPaymaster" "Verifying paymaster: patrocina so UserOperation com assinatura do PAYMASTER_SIGNER, com teto de custo (D110, D111)" "Solidity / imutavel" "Contract,TO-BE"
            bootstrap = container "DeploymentBootstrap" "So no deploy: configura papeis e grantDelay, entrega o admin ao Timelock e renuncia na mesma tx (D96, D101)" "Solidity / uso unico" "Contract,Deploy,TO-BE"

            // ------------------------------------------------------------ On-chain: terceiros
            beacon = container "EscrowBeacon" "Um beacon por grupo de negociacoes, com versao; cada escrow fica preso ao grupo em que nasceu; dono = Timelock (D122)" "OpenZeppelin UpgradeableBeacon" "Contract,Terceiro,TO-BE"
            accessManager = container "AccessManager" "Papeis; admin = Timelock; Safe administra os papeis operacionais com grantDelay de 48 h e revoga na hora (D101)" "OpenZeppelin AccessManager" "Contract,Terceiro,TO-BE"
            timelock = container "TimelockController" "Atraso de 48 h para upgrade, despausa, taxa, allowlist e papeis administrativos; so o Safe executa (D97)" "OpenZeppelin" "Contract,Terceiro,TO-BE"
            safe = container "Safe multisig" "Governanca 2 de 3: proposer e executor do Timelock; pausa e revogacao imediatas" "Safe" "Contract,Terceiro,TO-BE"
            entryPoint = container "EntryPoint ERC-4337" "Valida e executa UserOperation; cobra o gas do deposito do paymaster" "EntryPoint padrao (versao a fixar)" "Contract,Terceiro,TO-BE"
            partyAccounts = container "Smart accounts das partes" "Safe + modulo ERC-4337 + signer de passkey (WebAuthn, ERC-1271) + modulo de recuperacao social com 3 dias cancelavel (D107, D108)" "Safe + modulos auditados" "Contract,Terceiro,TO-BE"
        }

        redeEvm = softwareSystem "Rede EVM" "No RPC que executa os contratos. Laboratorio: Anvil, chain id 31337" "Externo,Blockchain,TO-BE"
        banco = softwareSystem "Banco: conta bolsao e Pix" "Recebe o Pix do comprador, congela os reais, paga o detentor ou devolve ao comprador (D75, D77)" "Externo,TO-BE"
        sistemaConciliacao = softwareSystem "Sistema de conciliacao do banco" "Assina a prova de que o Pix foi recebido e congelado para a negociacao (D86)" "Externo,TO-BE"
        sistemaKyc = softwareSystem "Sistema de KYC do banco" "Fonte de verdade da identidade e do KYC; o Smart Escrow so guarda o status" "Externo,TO-BE"
        fontesEvidencia = softwareSystem "Fontes de evidencia" "Logistica, documentos e comprovantes que embasam a atestacao de entregas off-chain" "Externo,TO-BE"

        // Visao de sistema (C1): declarada antes das relacoes de container para nao gerar seta implicita duplicada
        smartEscrow -> redeEvm "Envia tx dos papeis da plataforma e UserOperation das partes; le estado e eventos" "JSON-RPC"
        smartEscrow -> banco "Ordena Pix de payout e de devolucao" "HTTPS/mTLS"

        // ------------------------------------------------------------ Pessoas
        comprador -> smartEscrow.keycloak "Autentica (OIDC + PKCE + MFA, realm clientes)" "HTTPS"
        vendedor -> smartEscrow.keycloak "Autentica (OIDC + PKCE + MFA, realm clientes)" "HTTPS"
        operador -> smartEscrow.keycloak "Autentica (realm funcionarios)" "HTTPS"
        arbitro -> smartEscrow.keycloak "Autentica (realm funcionarios)" "HTTPS"
        comprador -> smartEscrow.escrowApi "Propoe, obtem voucher, pede patrocinio e acompanha" "HTTPS/JSON"
        vendedor -> smartEscrow.escrowApi "Aceita, pede patrocinio e acompanha" "HTTPS/JSON"
        operador -> smartEscrow.escrowApi "Pede e aprova atestacoes com passkey; trata excecoes" "HTTPS/JSON"
        arbitro -> smartEscrow.escrowApi "Consulta evidencias da disputa" "HTTPS/JSON"
        soc -> smartEscrow.grafana "Acompanha dashboards e alertas" "HTTPS"
        soc -> smartEscrow.auditStore "Investiga (somente leitura)" "MongoDB driver"
        comprador -> banco "Paga por Pix" "Pix"

        comprador -> smartEscrow.bundler "Envia UserOperation assinada com passkey (criar, disputar, reembolsar)" "JSON-RPC"
        vendedor -> smartEscrow.bundler "Envia UserOperation assinada com passkey (depositar, liquidar, retirar devolucao)" "JSON-RPC"
        detentor -> smartEscrow.bundler "Envia UserOperation (ceder o recebivel, liquidar)" "JSON-RPC"
        arbitro -> smartEscrow.escrowInstance "Resolve disputa (carteira propria)" "JSON-RPC"
        qualquerConta -> smartEscrow.escrowInstance "Chama o reembolso apos o prazo" "JSON-RPC"
        signatarios -> smartEscrow.safe "Aprovam propostas de governanca" "JSON-RPC"

        // ------------------------------------------------------------ Externos
        banco -> smartEscrow.escrowApi "Notifica Pix recebido (webhook)" "Webhook HTTPS assinado"
        smartEscrow.escrowApi -> sistemaConciliacao "Pede a prova de conciliacao assinada" "HTTPS/mTLS"
        fontesEvidencia -> smartEscrow.escrowApi "Envia evidencia de entrega" "HTTPS assinado"
        sistemaKyc -> smartEscrow.escrowApi "Informa mudanca de status de KYC" "HTTPS/mTLS"

        // ------------------------------------------------------------ C2 off-chain
        smartEscrow.escrowApi -> smartEscrow.keycloak "Busca chaves publicas (JWKS) para validar tokens" "HTTPS"
        smartEscrow.escrowApi -> smartEscrow.mongo "Grava estado, intencao idempotente, outbox e payouts (mesma transacao)" "MongoDB driver"
        smartEscrow.escrowApi -> smartEscrow.kafka "Publica outbox: pedidos de tx e eventos de auditoria" "Kafka"
        smartEscrow.kafka -> smartEscrow.escrowApi "Entrega resultados de tx e eventos de dominio" "Kafka"
        smartEscrow.escrowApi -> smartEscrow.signer "Pede voucher EIP-712 e assinatura de patrocinio" "HTTPS/mTLS"
        smartEscrow.escrowApi -> redeEvm "Le estado (eth_call)" "JSON-RPC"
        smartEscrow.kafka -> smartEscrow.txManager "Entrega pedidos de tx em ordem por signer" "Kafka"
        smartEscrow.txManager -> smartEscrow.mongo "Lease de nonce, estados da transacao e tx_outbox" "MongoDB driver"
        smartEscrow.txManager -> smartEscrow.signer "Pede assinatura da tx" "HTTPS/mTLS"
        smartEscrow.txManager -> redeEvm "Simula, envia tx assinada e acompanha receipt" "JSON-RPC"
        smartEscrow.txManager -> smartEscrow.kafka "Publica resultado da tx" "Kafka"
        smartEscrow.eventIndexer -> redeEvm "Le logs (eth_getLogs) e blocos" "JSON-RPC"
        smartEscrow.eventIndexer -> smartEscrow.mongo "Grava eventos deduplicados, checkpoint e indexer_outbox" "MongoDB driver"
        smartEscrow.eventIndexer -> smartEscrow.kafka "Publica eventos de dominio" "Kafka"
        smartEscrow.kafka -> smartEscrow.auditService "Entrega audit.events" "Kafka"
        smartEscrow.auditService -> smartEscrow.auditStore "Append de eventos encadeados por hash" "MongoDB driver"
        smartEscrow.auditService -> smartEscrow.kafka "Pede tx de ancoragem da raiz Merkle" "Kafka"
        smartEscrow.auditService -> redeEvm "Le raizes ancoradas para verificar a cadeia" "JSON-RPC"
        smartEscrow.bundler -> smartEscrow.entryPoint "Envia handleOps (tx do bundler)" "JSON-RPC"

        // Vault: credencial dinamica do MongoDB por servico
        smartEscrow.escrowApi -> smartEscrow.vault "Obtem credencial dinamica do MongoDB" "HTTPS/AppRole"
        smartEscrow.txManager -> smartEscrow.vault "Obtem credencial dinamica do MongoDB" "HTTPS/AppRole"
        smartEscrow.eventIndexer -> smartEscrow.vault "Obtem credencial dinamica do MongoDB" "HTTPS/AppRole"
        smartEscrow.auditService -> smartEscrow.vault "Obtem credencial dinamica da base de auditoria" "HTTPS/AppRole"
        smartEscrow.signer -> smartEscrow.vault "Obtem credencial dinamica da base do signer" "HTTPS/AppRole"
        smartEscrow.vault -> smartEscrow.mongo "Cria e revoga usuarios com TTL" "MongoDB driver"
        smartEscrow.vault -> smartEscrow.auditStore "Cria e revoga usuarios so-append com TTL" "MongoDB driver"
        smartEscrow.vault -> smartEscrow.signerStore "Cria e revoga usuarios com TTL (leitura de passkeys, append no log)" "MongoDB driver"

        // Observabilidade
        smartEscrow.escrowApi -> smartEscrow.otelCollector "Envia traces, metricas e logs" "OTLP"
        smartEscrow.txManager -> smartEscrow.otelCollector "Envia traces, metricas e logs" "OTLP"
        smartEscrow.eventIndexer -> smartEscrow.otelCollector "Envia traces, metricas e logs" "OTLP"
        smartEscrow.auditService -> smartEscrow.otelCollector "Envia traces, metricas e logs" "OTLP"
        smartEscrow.signer -> smartEscrow.otelCollector "Envia metricas (inclusive recusas) e logs, sem payload assinado" "OTLP"
        smartEscrow.otelCollector -> smartEscrow.prometheus "Exporta metricas" "Remote write"
        smartEscrow.otelCollector -> smartEscrow.loki "Exporta logs" "OTLP"
        smartEscrow.otelCollector -> smartEscrow.tempo "Exporta traces" "OTLP"
        smartEscrow.grafana -> smartEscrow.prometheus "Consulta metricas" "PromQL"
        smartEscrow.grafana -> smartEscrow.loki "Consulta logs" "LogQL"
        smartEscrow.grafana -> smartEscrow.tempo "Consulta traces" "TraceQL"

        // ------------------------------------------------------------ C3 escrow-api
        comprador -> smartEscrow.escrowApi.tokenValidator "Chama a API com token atrelado (mTLS/DPoP)" "HTTPS/JSON"
        vendedor -> smartEscrow.escrowApi.tokenValidator "Chama a API com token atrelado (mTLS/DPoP)" "HTTPS/JSON"
        operador -> smartEscrow.escrowApi.tokenValidator "Chama a API com token atrelado (mTLS/DPoP)" "HTTPS/JSON"
        arbitro -> smartEscrow.escrowApi.tokenValidator "Chama a API com token atrelado (mTLS/DPoP)" "HTTPS/JSON"
        banco -> smartEscrow.escrowApi.webhookController "Notifica Pix recebido" "Webhook HTTPS assinado"
        fontesEvidencia -> smartEscrow.escrowApi.webhookController "Envia evidencia" "HTTPS assinado"
        sistemaKyc -> smartEscrow.escrowApi.webhookController "Informa status de KYC" "HTTPS/mTLS"
        smartEscrow.kafka -> smartEscrow.escrowApi.resultConsumer "Entrega tx.result e escrow.chain.events" "Kafka"
        smartEscrow.escrowApi.tokenValidator -> smartEscrow.keycloak "Busca JWKS" "HTTPS"
        smartEscrow.escrowApi.tokenValidator -> smartEscrow.escrowApi.restController "Repassa identidade verificada"
        smartEscrow.escrowApi.tokenValidator -> smartEscrow.escrowApi.sponsorshipController "Repassa identidade verificada"
        smartEscrow.escrowApi.restController -> smartEscrow.escrowApi.useCases "Chama"
        smartEscrow.escrowApi.restController -> smartEscrow.escrowApi.walletLink "Vincula smart account (SIWE)"
        smartEscrow.escrowApi.sponsorshipController -> smartEscrow.escrowApi.authzPolicies "Confere a parte e a negociacao"
        smartEscrow.escrowApi.sponsorshipController -> smartEscrow.escrowApi.voucherSignerPort "Pede assinatura de patrocinio"
        smartEscrow.escrowApi.webhookController -> smartEscrow.escrowApi.useCases "Chama"
        smartEscrow.escrowApi.resultConsumer -> smartEscrow.escrowApi.useCases "Aplica resultado"
        smartEscrow.escrowApi.resultConsumer -> smartEscrow.escrowApi.payoutService "Desfechos indexados (Settled, HeldPaymentReleased, Refunded)"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.authzPolicies "Pergunta se pode"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.approvalWorkflow "Aplica alcada e maker-checker"
        smartEscrow.escrowApi.approvalWorkflow -> smartEscrow.escrowApi.passkeyVerifier "Confere a passkey da aprovacao"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.auditRecorder "Registra evento de auditoria"
        smartEscrow.escrowApi.payoutService -> smartEscrow.escrowApi.auditRecorder "Registra evento de auditoria"
        smartEscrow.escrowApi.auditRecorder -> smartEscrow.escrowApi.outboxPort "Grava no outbox da mesma transacao"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.domain "Executa regras"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.escrowRepoPort "Le e grava o agregado"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.idempotencyPort "Registra ou reaproveita a chave"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.outboxPort "Grava pedido de tx"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.chainReaderPort "Confere estado on-chain"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.voucherSignerPort "Pede voucher de criacao"
        smartEscrow.escrowApi.useCases -> smartEscrow.escrowApi.bankPort "Pede prova de conciliacao antes de pedir a emissao de BRL"
        smartEscrow.escrowApi.payoutService -> smartEscrow.escrowApi.bankPort "Ordena Pix (idempotente pelo eventId)"
        smartEscrow.escrowApi.mongoAdapter -> smartEscrow.escrowApi.escrowRepoPort "Implementa"
        smartEscrow.escrowApi.mongoAdapter -> smartEscrow.escrowApi.idempotencyPort "Implementa"
        smartEscrow.escrowApi.mongoAdapter -> smartEscrow.escrowApi.outboxPort "Implementa"
        smartEscrow.escrowApi.web3jReader -> smartEscrow.escrowApi.chainReaderPort "Implementa"
        smartEscrow.escrowApi.voucherClient -> smartEscrow.escrowApi.voucherSignerPort "Implementa"
        smartEscrow.escrowApi.bankClient -> smartEscrow.escrowApi.bankPort "Implementa"
        smartEscrow.escrowApi.mongoAdapter -> smartEscrow.mongo "Transacao multi-documento" "MongoDB driver"
        smartEscrow.escrowApi.outboxPublisher -> smartEscrow.mongo "Reivindica lote do outbox com lease" "MongoDB driver"
        smartEscrow.escrowApi.outboxPublisher -> smartEscrow.kafka "Publica escrow.tx.requested e audit.events" "Kafka"
        smartEscrow.escrowApi.web3jReader -> redeEvm "eth_call" "JSON-RPC"
        smartEscrow.escrowApi.voucherClient -> smartEscrow.signer.signController "Pede voucher e patrocinio" "HTTPS/mTLS"
        smartEscrow.escrowApi.bankClient -> sistemaConciliacao "Pede a prova de conciliacao assinada" "HTTPS/mTLS"
        smartEscrow.escrowApi.bankClient -> banco "Ordena Pix" "HTTPS/mTLS"

        // ------------------------------------------------------------ C3 tx-manager
        smartEscrow.kafka -> smartEscrow.txManager.txConsumer "Entrega pedidos de tx em ordem por signer" "Kafka"
        smartEscrow.txManager.txConsumer -> smartEscrow.txManager.submitUseCase "Chama"
        smartEscrow.txManager.reconcileJob -> smartEscrow.txManager.reconcileUseCase "Chama"
        smartEscrow.txManager.submitUseCase -> smartEscrow.txManager.txDomain "Transita estados"
        smartEscrow.txManager.reconcileUseCase -> smartEscrow.txManager.txDomain "Transita estados"
        smartEscrow.txManager.submitUseCase -> smartEscrow.txManager.txStorePort "Persiste intencao e estados"
        smartEscrow.txManager.submitUseCase -> smartEscrow.txManager.noncePort "Reserva nonce"
        smartEscrow.txManager.submitUseCase -> smartEscrow.txManager.signerPort "Pede assinatura"
        smartEscrow.txManager.submitUseCase -> smartEscrow.txManager.chainGatewayPort "Simula e envia"
        smartEscrow.txManager.submitUseCase -> smartEscrow.txManager.resultPort "Publica resultado"
        smartEscrow.txManager.reconcileUseCase -> smartEscrow.txManager.txStorePort "Le tx nao terminais"
        smartEscrow.txManager.reconcileUseCase -> smartEscrow.txManager.noncePort "Confere e corrige o proximo nonce"
        smartEscrow.txManager.reconcileUseCase -> smartEscrow.txManager.chainGatewayPort "Busca tx, receipt e nonce da conta"
        smartEscrow.txManager.reconcileUseCase -> smartEscrow.txManager.resultPort "Publica resultado"
        smartEscrow.txManager.txMongoAdapter -> smartEscrow.txManager.txStorePort "Implementa"
        smartEscrow.txManager.txMongoAdapter -> smartEscrow.txManager.noncePort "Implementa"
        smartEscrow.txManager.signerClient -> smartEscrow.txManager.signerPort "Implementa"
        smartEscrow.txManager.web3jGateway -> smartEscrow.txManager.chainGatewayPort "Implementa"
        smartEscrow.txManager.kafkaResultAdapter -> smartEscrow.txManager.resultPort "Implementa"
        smartEscrow.txManager.txMongoAdapter -> smartEscrow.mongo "Intencoes, estados, nonces e tx_outbox" "MongoDB driver"
        smartEscrow.txManager.signerClient -> smartEscrow.signer.signController "Pede assinatura" "HTTPS/mTLS"
        smartEscrow.txManager.web3jGateway -> redeEvm "Simula, envia e acompanha" "JSON-RPC"
        smartEscrow.txManager.kafkaResultAdapter -> smartEscrow.kafka "Publica tx.result" "Kafka"

        // ------------------------------------------------------------ C3 event-indexer
        smartEscrow.eventIndexer.scanJob -> smartEscrow.eventIndexer.indexUseCase "Chama por faixa de blocos"
        smartEscrow.eventIndexer.indexUseCase -> smartEscrow.eventIndexer.reorgHandler "Verifica continuidade da cadeia"
        smartEscrow.eventIndexer.indexUseCase -> smartEscrow.eventIndexer.knownEscrows "Valida o emissor"
        smartEscrow.eventIndexer.indexUseCase -> smartEscrow.eventIndexer.logReaderPort "Le logs"
        smartEscrow.eventIndexer.indexUseCase -> smartEscrow.eventIndexer.eventStorePort "Grava evento unico"
        smartEscrow.eventIndexer.indexUseCase -> smartEscrow.eventIndexer.eventPubPort "Publica"
        smartEscrow.eventIndexer.indexUseCase -> smartEscrow.eventIndexer.checkpointPort "Avanca o checkpoint por ultimo"
        smartEscrow.eventIndexer.idxWeb3j -> smartEscrow.eventIndexer.logReaderPort "Implementa"
        smartEscrow.eventIndexer.idxMongo -> smartEscrow.eventIndexer.checkpointPort "Implementa"
        smartEscrow.eventIndexer.idxMongo -> smartEscrow.eventIndexer.eventStorePort "Implementa"
        smartEscrow.eventIndexer.idxKafka -> smartEscrow.eventIndexer.eventPubPort "Implementa"
        smartEscrow.eventIndexer.idxWeb3j -> redeEvm "eth_getLogs e blocos" "JSON-RPC"
        smartEscrow.eventIndexer.idxMongo -> smartEscrow.mongo "Eventos, checkpoint e indexer_outbox" "MongoDB driver"
        smartEscrow.eventIndexer.idxKafka -> smartEscrow.kafka "Publica escrow.chain.events" "Kafka"

        // ------------------------------------------------------------ C3 audit-service
        smartEscrow.kafka -> smartEscrow.auditService.auditConsumer "Entrega audit.events" "Kafka"
        smartEscrow.auditService.auditConsumer -> smartEscrow.auditService.hashChain "Encadeia e grava"
        smartEscrow.auditService.hashChain -> smartEscrow.auditStore "Append" "MongoDB driver"
        smartEscrow.auditService.anchorJob -> smartEscrow.auditStore "Le o lote ainda nao ancorado" "MongoDB driver"
        smartEscrow.auditService.anchorJob -> smartEscrow.kafka "Publica audit.anchor.requested (signer AUDIT_ANCHOR)" "Kafka"
        smartEscrow.auditService.auditVerifier -> smartEscrow.auditStore "Recalcula a cadeia" "MongoDB driver"
        smartEscrow.auditService.auditVerifier -> redeEvm "Le raizes do AuditAnchor (eth_call)" "JSON-RPC"

        // ------------------------------------------------------------ C3 signer-service
        smartEscrow.signer.signController -> smartEscrow.signer.signingPolicy "Valida o pedido"
        smartEscrow.signer.signController -> smartEscrow.signer.sponsorshipPolicy "Valida o patrocinio (PAYMASTER_SIGNER)"
        smartEscrow.signer.signController -> smartEscrow.signer.pkcs11Signer "Assina se a politica aprovar"
        smartEscrow.signer.signController -> smartEscrow.signer.signAudit "Registra a decisao"
        smartEscrow.signer.signingPolicy -> smartEscrow.signer.approvalVerifier "Exige prova de aprovacao (ATTESTOR, RECOVERY_GUARDIAN)"
        smartEscrow.signer.signingPolicy -> smartEscrow.signer.conciliationVerifier "Exige prova de conciliacao (BRL_MINTER)"
        smartEscrow.signer.approvalVerifier -> smartEscrow.signer.passkeyRegistry "Busca as chaves publicas dos aprovadores"
        smartEscrow.signer.passkeyRegistry -> smartEscrow.signerStore "Le signer_passkeys (somente leitura)" "MongoDB driver"
        smartEscrow.signer.signAudit -> smartEscrow.signerStore "Append em signing_log" "MongoDB driver"

        // ------------------------------------------------------------ Rede -> contratos
        redeEvm -> smartEscrow.escrowInstance "Executa (fundPayment, attest, settle do SETTLER)"
        redeEvm -> smartEscrow.identityRegistry "Executa (registrar e revogar KYC)"
        redeEvm -> smartEscrow.auditAnchor "Executa (ancorar raiz)"
        redeEvm -> smartEscrow.factory "Executa (revokeVoucher)"
        redeEvm -> smartEscrow.partyAccounts "Executa recuperacao pelo guardiao (RECOVERY_GUARDIAN)"

        // ------------------------------------------------------------ Account abstraction
        smartEscrow.entryPoint -> smartEscrow.partyAccounts "validateUserOp e execucao" "ERC-4337"
        smartEscrow.entryPoint -> smartEscrow.paymaster "validatePaymasterUserOp e postOp" "ERC-4337"
        smartEscrow.partyAccounts -> smartEscrow.factory "createEscrow com voucher"
        smartEscrow.partyAccounts -> smartEscrow.escrowInstance "depositDelivery, settle, openDispute, refund, withdrawReturnedDelivery"
        smartEscrow.partyAccounts -> smartEscrow.receivableNft "Cessao do recebivel"
        smartEscrow.factory -> smartEscrow.partyAccounts "Confere o aceite do vendedor (isValidSignature, ERC-1271)"

        // ------------------------------------------------------------ On-chain interno
        smartEscrow.factory -> smartEscrow.escrowInstance "Cria BeaconProxy por CREATE2 e inicializa"
        smartEscrow.factory -> smartEscrow.identityRegistry "Confere KYC das partes"
        smartEscrow.factory -> smartEscrow.accessManager "Verifica papeis (TERMS_APPROVER, ARBITER)"
        smartEscrow.escrowInstance -> smartEscrow.beacon "Le a implementacao atual"
        smartEscrow.escrowInstance -> smartEscrow.accessManager "Verifica papel do chamador (hasRole, atraso zero)"
        smartEscrow.escrowInstance -> smartEscrow.factory "Le a pausa global e o tempo pausado"
        smartEscrow.escrowInstance -> smartEscrow.receivableNft "Mint e burn do recebivel"
        smartEscrow.escrowInstance -> smartEscrow.brlToken "Mint no fundPayment; burn na liquidacao e no reembolso"
        smartEscrow.escrowInstance -> smartEscrow.identityRegistry "Confere KYC do detentor no settle"
        smartEscrow.brlToken -> smartEscrow.factory "Confere se quem emite e escrow registrado"
        smartEscrow.receivableNft -> smartEscrow.identityRegistry "Confere KYC do destino"
        smartEscrow.receivableNft -> smartEscrow.escrowInstance "Consulta a trava antes de transferir (D60)"
        smartEscrow.identityRegistry -> smartEscrow.accessManager "Verifica papel do registrador"
        smartEscrow.auditAnchor -> smartEscrow.accessManager "Verifica papel do ancorador"
        smartEscrow.safe -> smartEscrow.timelock "Agenda e executa operacoes"
        smartEscrow.safe -> smartEscrow.accessManager "Pausa via PAUSER; revoga e concede papeis operacionais (grantDelay 48 h)"
        smartEscrow.safe -> smartEscrow.factory "Pausa imediata"
        smartEscrow.timelock -> smartEscrow.accessManager "Administra papeis"
        smartEscrow.timelock -> smartEscrow.beacon "Upgrade da implementacao dos escrows"
        smartEscrow.timelock -> smartEscrow.factory "Upgrade (UUPS), despausa, taxa e allowlist"
        smartEscrow.timelock -> smartEscrow.receivableNft "Upgrade (UUPS)"
        smartEscrow.timelock -> smartEscrow.brlToken "Upgrade (UUPS)"
        smartEscrow.timelock -> smartEscrow.identityRegistry "Upgrade (UUPS)"
        smartEscrow.timelock -> smartEscrow.auditAnchor "Upgrade (UUPS)"
        smartEscrow.timelock -> smartEscrow.escrowInstance "reassignArbiter (D71)"
        smartEscrow.timelock -> smartEscrow.paymaster "Troca signer, teto e saques do deposito"
        smartEscrow.bootstrap -> smartEscrow.accessManager "So no deploy: configura papeis, entrega ao Timelock e renuncia"
    }

    views {
        systemContext smartEscrow "C1-Contexto" "C1 - Contexto do Smart Escrow (TO-BE)" {
            include *
            autoLayout lr
            description "Atores, sistemas externos e fronteira do Smart Escrow. Borda tracejada = externo."
        }

        container smartEscrow "C2-OffChain" "C2 - Containers off-chain (TO-BE)" {
            include comprador vendedor operador arbitro banco sistemaConciliacao fontesEvidencia sistemaKyc redeEvm
            include smartEscrow.escrowApi smartEscrow.txManager smartEscrow.eventIndexer smartEscrow.auditService smartEscrow.signer smartEscrow.mongo smartEscrow.kafka
            autoLayout lr
            description "Backend hexagonal: API (com conciliacao e payout por Pix), tx-manager (escritor unico de nonce por signer), indexer, auditoria e signer com HSM."
        }

        container smartEscrow "C2-AccountAbstraction" "C2 - Smart accounts, bundler e paymaster (TO-BE)" {
            include comprador vendedor detentor
            include smartEscrow.escrowApi smartEscrow.signer smartEscrow.bundler smartEscrow.entryPoint smartEscrow.partyAccounts smartEscrow.paymaster smartEscrow.factory smartEscrow.escrowInstance smartEscrow.receivableNft
            autoLayout lr
            description "Partes assinam com passkey; o app pede patrocinio a API, o signer aplica a politica; o bundler entrega ao EntryPoint, que cobra o paymaster."
        }

        container smartEscrow "C2-Seguranca" "C2 - Identidade, segredos e auditoria (TO-BE)" {
            include comprador operador soc
            include smartEscrow.keycloak smartEscrow.vault smartEscrow.escrowApi smartEscrow.txManager smartEscrow.eventIndexer smartEscrow.auditService smartEscrow.signer smartEscrow.mongo smartEscrow.auditStore smartEscrow.signerStore
            autoLayout lr
            description "IdP so autentica (realms separados); Vault emite credencial dinamica por servico; auditoria encadeada por hash com leitura segregada."
        }

        container smartEscrow "C2-Observabilidade" "C2 - Observabilidade (TO-BE)" {
            include soc
            include smartEscrow.escrowApi smartEscrow.txManager smartEscrow.eventIndexer smartEscrow.auditService smartEscrow.signer smartEscrow.otelCollector smartEscrow.prometheus smartEscrow.loki smartEscrow.tempo smartEscrow.grafana
            autoLayout lr
            description "Servicos enviam OTLP ao Collector, que redige dados sensiveis e exporta para Prometheus, Loki e Tempo."
        }

        container smartEscrow "C2-OnChain" "C2 - Contratos on-chain (TO-BE)" {
            include arbitro qualquerConta signatarios redeEvm
            include smartEscrow.accessManager smartEscrow.factory smartEscrow.beacon smartEscrow.escrowInstance smartEscrow.brlToken smartEscrow.receivableNft smartEscrow.identityRegistry smartEscrow.auditAnchor smartEscrow.timelock smartEscrow.safe smartEscrow.bootstrap
            autoLayout tb
            description "Factory CREATE2 com voucher, BeaconProxy por negociacao, BRL de recibo, recebivel ERC-721 com KYC, ancora de auditoria, governanca Safe + Timelock e bootstrap do deploy."
        }

        component smartEscrow.escrowApi "C3-EscrowApi" "C3 - escrow-api: nucleo hexagonal (TO-BE)" {
            include comprador vendedor banco sistemaConciliacao fontesEvidencia smartEscrow.kafka smartEscrow.mongo redeEvm smartEscrow.signer
            include smartEscrow.escrowApi.restController smartEscrow.escrowApi.webhookController smartEscrow.escrowApi.resultConsumer smartEscrow.escrowApi.sponsorshipController smartEscrow.escrowApi.useCases smartEscrow.escrowApi.payoutService smartEscrow.escrowApi.domain
            include smartEscrow.escrowApi.escrowRepoPort smartEscrow.escrowApi.idempotencyPort smartEscrow.escrowApi.outboxPort smartEscrow.escrowApi.chainReaderPort smartEscrow.escrowApi.voucherSignerPort smartEscrow.escrowApi.bankPort
            include smartEscrow.escrowApi.mongoAdapter smartEscrow.escrowApi.outboxPublisher smartEscrow.escrowApi.web3jReader smartEscrow.escrowApi.voucherClient smartEscrow.escrowApi.bankClient
            autoLayout lr
            description "Adapters de entrada -> casos de uso -> dominio; ports de saida implementados por adapters Mongo, Kafka, Web3j, signer e banco."
        }

        component smartEscrow.escrowApi "C3-EscrowApi-Seguranca" "C3 - escrow-api: autenticacao, autorizacao e auditoria (TO-BE)" {
            include comprador operador smartEscrow.keycloak
            include smartEscrow.escrowApi.tokenValidator smartEscrow.escrowApi.restController smartEscrow.escrowApi.sponsorshipController smartEscrow.escrowApi.walletLink smartEscrow.escrowApi.useCases
            include smartEscrow.escrowApi.authzPolicies smartEscrow.escrowApi.approvalWorkflow smartEscrow.escrowApi.passkeyVerifier smartEscrow.escrowApi.auditRecorder smartEscrow.escrowApi.outboxPort
            autoLayout lr
            description "Token atrelado validado; SIWE; politicas de autorizacao fina; alcada e maker-checker com passkey; auditoria pelo outbox."
        }

        component smartEscrow.txManager "C3-TxManager" "C3 - tx-manager em hexagonal (TO-BE)" {
            include *
            autoLayout lr
            description "Escritor unico de nonce por signer: consumo por particao, lease de nonce, assinatura externa, envio e reconciliacao."
        }

        component smartEscrow.eventIndexer "C3-EventIndexer" "C3 - event-indexer em hexagonal (TO-BE)" {
            include *
            autoLayout lr
            description "Logs por faixa ate a cabeca segura, emissor validado por CREATE2, deduplicacao, reorg e checkpoint por ultimo."
        }

        component smartEscrow.auditService "C3-AuditService" "C3 - audit-service (TO-BE)" {
            include *
            autoLayout lr
            description "Cadeia de hashes so-append, ancoragem Merkle periodica on-chain e verificacao independente."
        }

        component smartEscrow.signer "C3-Signer" "C3 - signer-service (TO-BE)" {
            include *
            autoLayout lr
            description "Uma politica por papel antes da assinatura: aprovacoes humanas, prova de conciliacao e politica de patrocinio; chave so dentro do HSM."
        }

        styles {
            element "Port" {
                shape RoundedBox
                border dashed
            }
            element "Domain" {
                shape Ellipse
            }
            element "Security" {
                stroke #b00020
                strokeWidth 3
            }
            element "Person" {
                shape Person
            }
            element "Database" {
                shape Cylinder
            }
            element "Queue" {
                shape Pipe
            }
            element "Blockchain" {
                shape Hexagon
            }
            element "Contract" {
                shape Component
            }
            element "Signer" {
                border dashed
            }
            element "Terceiro" {
                border dotted
            }
            element "Externo" {
                border dashed
            }
        }
    }
}
