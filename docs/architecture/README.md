# Arquitetura do Smart Escrow

Status geral: **TO-BE** (planejamento; nada implementado). Cada decisão abaixo vira um ADR em `adr/` quando o
desenho estabilizar.

## Artefatos

| Artefato | Fonte | Status |
| --- | --- | --- |
| C1 Contexto | `c4/workspace.dsl` (view `C1-Contexto`) | fechado; validado |
| C2 Containers | `c4/workspace.dsl` (views `C2-OffChain`, `C2-AccountAbstraction`, `C2-Seguranca`, `C2-Observabilidade`, `C2-OnChain`) | sincronizado com o LLD em 2026-12-12; validado |
| C3 Componentes (hexagonal) | `c4/workspace.dsl` (views `C3-EscrowApi`, `C3-EscrowApi-Seguranca`, `C3-TxManager`, `C3-EventIndexer`, `C3-AuditService`, `C3-Signer`) | em revisão; validado |
| C4 Code do tx-manager | `uml/class/tx-manager-code.mmd` + regras em `uml/class/tx-manager-code.md` | em revisão; validado |
| Estados | `uml/state/negociacao-on-chain.mmd`, `negociacao-off-chain.mmd`, `atestacao.mmd`, `transacao.mmd` | rascunho; validado |
| Invariantes | `security/invariants.md` (19 on-chain, 19 off-chain, cada uma com o teste) | rascunho |
| Revisão geral | `review/2026-12-11-revisao-geral.md` | 10 achados: 7 corrigidos, 3 decididos (D59–D61) |
| ADRs | `adr/0001` a `adr/0023` (índice em `adr/README.md`) | aceitos; 0016–0019 da revisão externa, 0020 do laboratório, 0021 e 0022 do meta-repo, 0023 do fluxo e ambientes, em 2026-12-12 |
| Revisão externa | decisões D113–D122, riscos R1–R5, pendências P27–P29 | registrada em 2026-12-12 |
| Roteiro do processo | `../engineering/processo-de-design.md` | passo a passo reutilizável em outros projetos |
| Laboratório | `../../stack/README.md`, ADR 0020 (D123–D131) | de pé em 2026-12-12; testes de fumaça PASS |
| Sequências | `uml/sequence/01` criação (smart account, bundler, paymaster), `02` atestação, `03` reconciliação de nonce, `04` Pix, emissão do BRL, entrega, liquidação e payout, `05` disputa, reembolso e devolução *pull* | sincronizado com o LLD em 2026-12-12; validado |
| Modelo de dados | `data/model.dbml` (29 coleções em 5 bancos, com `pix_receipts`, `payouts` e o estado do signer da D131), `data/kafka-topics.md`, `data/README.md` (classificação e DFD de informação) | sincronizado; validado |
| Threat model (STRIDE) | `security/threat-model.md` (DFD + 53 ameaças, 13 ativos) | sincronizado com o LLD e a revisão externa em 2026-12-12; DFD validado |

## Princípio do produto

O Smart Escrow é um **escrow tokenizado**. Toda negociação tem sempre um **vendedor** e um **comprador**, e o
vendedor pode vender **qualquer coisa**, desde que exista um contrato assinado pelas duas partes (D74). O contrato
fica fora da chain (`terms_ref`); on-chain vai só o compromisso dele (`termsCommitment`, D43).

O comprador paga por **Pix** (D79). O banco congela os reais na conta bolsão e a plataforma emite o mesmo valor em
**tokens BRL** direto no escrow (D75, D76): é a contrapartida de pagamento, on-chain. A contrapartida de entrega
pode ser um token custodiado pelo `Escrow` (ERC-20 ou ERC-721) ou algo fora da chain (bem físico, serviço),
confirmado por atestação. Na liquidação, o BRL é queimado e o banco paga por Pix o detentor do recebível (D77).

Exemplo: um PlayStation 5 por R$ 5.000. Pix de R$ 5.000 → 5.000 BRL no escrow → entrega atestada → BRL queimado →
Pix de R$ 4.950 ao vendedor (taxa de 1%).

## Convenções de nomes

- **Documentação em português; tudo que vira código em inglês:** rotas, campos de payload, identificadores, enums de
  estado, eventos de contrato, funções Solidity e tópicos Kafka.
- **Comentários de código também em inglês, escritos corretamente (D160):**
  - NatSpec (`@title`, `@notice`, `@dev`, `@param`, `@return`, `@custom:security`);
  - comentários de linha e de bloco;
  - mensagens de `assert` e de `require`, e strings de teste;
  - comentários de configuração (`foundry.toml`, workflows, scripts).

  Os IDs de decisão (D…, PROP-…, I-C…) continuam como referência. O que é para pessoas lerem fora do código fica em
  português: `docs/`, `.issues/`, corpo de PR e de issue, e textos dos templates de issue.
- **Negociação** é o nome do escrow na linguagem de negócio e na interface ("abrir negociação", "negociação #123").
  No código, o nome continua `Escrow`.
- **Contrapartida** (`counterpart`) é cada lado da negociação: a contrapartida de pagamento (comprador) e a
  contrapartida de entrega (vendedor). Não use "perna", "obrigação", `leg` nem `obligation` (veja o `glossary.md`).
- Rotas no plural, por recurso, em kebab-case. Ações com ciclo de vida próprio viram sub-recurso, e não verbo na URL.

| Rota | Uso |
| --- | --- |
| `POST /wallet-links` | vincula carteira ao usuário por SIWE |
| `POST /escrows` | o comprador propõe a negociação (`PROPOSED`) |
| `POST /escrows/{escrowId}/acceptance` | o vendedor aceita os termos (`ACCEPTED`) |
| `POST /escrows/{escrowId}/voucher` | o comprador obtém o voucher EIP-712 depois do aceite, ou reemite um voucher vencido (D61) |
| `POST /escrows/{escrowId}/cancellation` | comprador cancela ou vendedor recusa, antes da criação on-chain |
| `GET /escrows/{escrowId}` | consulta (autorização por objeto) |
| `POST /escrows/{escrowId}/counterparts/{counterpartId}/attestations` | pede a atestação de uma contrapartida off-chain e devolve o desafio WebAuthn |
| `GET /attestations?status=AWAITING_CHECKER` | fila do checker |
| `GET /attestations/{attestationId}` | detalhe e evidência para revisão |
| `POST /attestations/{attestationId}/approvals` | aprovação do maker ou do checker (asserção da passkey) |
| `GET /transactions/{transactionId}` | acompanha a transação on-chain |
| `POST /sponsorships` | recebe a `UserOperation` montada pelo app e devolve o `paymasterData` assinado pelo signer (D110) |
| `GET /disputes?status=OPEN` | fila do árbitro (só as disputas atribuídas a ele) |
| `GET /disputes/{disputeId}` | evidências das duas partes para a decisão |
| `POST /webhooks/omnibus-account` | movimentação fiat da conta bolsão (mTLS ou HMAC + timestamp + id único) |
| `POST /webhooks/delivery-evidence` | evidência de entrega das fontes externas |
| `POST /webhooks/kyc` | mudança de status de KYC vinda do sistema do banco (mTLS) |

## Decisões tomadas (candidatas a ADR)

| # | Decisão | Motivo resumido |
| --- | --- | --- |
| D1 | Backend Java 21 + Spring Boot + Web3j, arquitetura hexagonal | tipagem forte, ecossistema Kafka/Mongo, PKCS#11 nativo |
| D2 | Modelo não custodial: as partes assinam na própria carteira | menor risco e regulação para a plataforma |
| D3 | A plataforma assina só como **atestador** (contrapartidas off-chain) e **liquidante** (dispara o DvP); papéis ampliados pela D39 | só essas tx passam pela fila e pelo controle de nonce |
| D4 | Signer próprio com SoftHSM2 via PKCS#11 | a chave nunca sai do HSM; mesma API de HSM real em produção |
| D5 | Escrow com **contrapartidas genéricas**: on-chain (token, troca atômica) ou off-chain (atestada) | atende qualquer negociação entre duas partes |
| D6 | Conta bolsão = conta omnibus fiat (banco/Pix); on-chain só vai a referência (hash) | rastreabilidade sem expor dado pessoal ou financeiro |
| D7 | NFT ERC-721 = recebível do vendedor; quem detém recebe na liquidação | permite cessão e antecipação do recebível |
| D8 | Contratos UUPS; upgrade e pausa via Safe multisig + TimelockController | correção sem migração, com atraso e quórum |
| D9 | Laboratório em Anvil (chain id 31337), com Safe implantado no Anvil | rápido; simula reorg e nonce; governança fiel |
| D10 | MongoDB em replica set; outbox transacional para o Kafka | transação multi-documento e change streams |
| D11 | Kafka com chave de partição = endereço do signer; nonce alocado com lease no MongoDB | escritor único por endereço, sem buraco nem colisão de nonce |
| D12 | Diagramas: Structurizr DSL (C4) + Mermaid (o resto) | C4 com fonte única; o resto renderiza na lousa e no Preview |
| D13 | A plataforma atesta contrapartidas off-chain (HSM) com base em evidência registrada off-chain | UX simples e trilha auditável; a plataforma é ponto de confiança declarado |
| D14 | Árbitro decide disputas pela própria carteira; o NFT do recebível fica travado durante a disputa | não se negocia recebível contestado |
| D15 | Escrow expira por prazo; qualquer conta pode chamar o reembolso | sem keeper; fundos nunca ficam presos |
| D16 | **Substituída pela D84.** Sem account abstraction no MVP; o contrato autoriza por `msg.sender`, o que já funciona com smart accounts | MVP enxuto; EIP-1271 só se houver assinatura off-chain das partes |
| D17 | Taxa em bps na contrapartida de pagamento, para a tesouraria (Safe); alteração via timelock, com teto fixo no código | receita sem dar poder ilimitado ao admin |
| D18 | Um repo Maven multi-módulo com 3 deployables (escrow-api, tx-manager, event-indexer) + signer-service; ampliado para 4 deployables pela D38 | escalam separados; o tx-manager é o escritor único de nonce |
| D19 | Outbox publicado por polling com claim/lease no MongoDB | simples, durável e testável; latência baixa o bastante |
| D20 | Um contrato por escrow, criado pela factory como **BeaconProxy**; `UpgradeableBeacon` dono do Timelock | isola fundos por escrow e mantém o upgrade único (D8); clone EIP-1167 não é atualizável |
| D21 | Factory e ReceivableNFT em UUPS, com o mesmo Timelock | regras evoluem sob governança com atraso |
| D22 | Papéis centralizados num `AccessManager` (OpenZeppelin) consultado por todos os escrows | um lugar para conceder e revogar atestador, liquidante, árbitro e pausa |
| D23 | O indexer filtra logs por tópico e valida o emissor contra o registro da factory; refinado pela D25 (endereço CREATE2 calculado) | endereços de escrow são dinâmicos; contrato falso não entra na trilha |
| D24 | Criação do escrow pela parte (carteira) com **voucher EIP-712** assinado pelo HSM (papel `TERMS_APPROVER`: escrowId, partes, hash dos termos, chainId, deadline, uso único) | não custodial, só cliente aprovado (KYC) cria escrow, e o voucher não consome nonce da plataforma |
| D25 | Escrows criados com **CREATE2** (salt = escrowId; BeaconProxy sem dados de init + `initialize` na mesma tx); o signer calcula o endereço offline e recusa destino divergente | política do signer pura, sem confiar em RPC nem no tx-manager |
| D26 | Transferência do NFT do recebível só para endereços com KYC (registro de identidade on-chain) | cessão de recebível só entre clientes conhecidos |
| D27 | Vault no laboratório: credenciais dinâmicas do MongoDB | senha de banco com TTL e revogação automática |
| D28 | Auditoria com cadeia de hashes + **raiz Merkle ancorada on-chain** periodicamente (papel `AUDIT_ANCHOR` no HSM, endereço próprio) | prova de não adulteração verificável por terceiros, inclusive contra admin do banco |
| D29 | Observabilidade: OTel Collector + Prometheus + Grafana + Loki + Tempo | métricas, logs e traces correlacionados; alertas de nonce, signer, indexer e outbox |
| D30 | Supply chain no MVP: SBOM CycloneDX + SCA (OSV-Scanner / Dependency-Check) | saber o que roda e o que está vulnerável |
| D31 | Spring Boot 4 (Spring Security 7) com Java 21 | versão atual, alvo das skills de segurança e observabilidade |
| D32 | Keycloak endurecido: admin console/API fora da rede da aplicação, realm master sem uso, sem Dynamic Client Registration, sem impersonation, sem admin delegado (FGAP), patch com prazo | os CVEs de 2026 atacam o plano de administração do IdP |
| D33 | Realms separados: clientes × funcionários | comprometer um realm não dá acesso ao outro |
| D34 | O IdP só **autentica**; a autorização fina fica na aplicação, em políticas Java versionadas e testadas | IdP comprometido não decide o que alguém pode fazer |
| D35 | A aplicação depende só de OIDC/JWT padrão (port de autenticação) | trocar o IdP é configuração, não reescrita |
| D36 | Ações de operador por **alçada**: até R$ 50.000, um operador com passkey; acima, maker-checker (checker ≠ maker, sem conflito de interesse). Valor ajustável por configuração auditada | simples no dia a dia, com duas pessoas onde o prejuízo é grande |
| D37 | Passkeys (WebAuthn) cadastradas e validadas **pela aplicação**; a assinatura cobre o hash exato da ação aprovada | IdP comprometido não forja aprovação; o usuário aprova o que vê |
| D38 | Quarto deployable **audit-service** (ajusta D18): consome `audit.events`, encadeia por hash numa base de auditoria separada e pede a ancoragem Merkle | só ele tem credencial de escrita na auditoria; segregação de quem opera e quem registra |
| D39 | Uma chave e um endereço por papel no HSM: `ATTESTOR`, `SETTLER`, `TERMS_APPROVER` (só typed data), `KYC_REGISTRAR`, `AUDIT_ANCHOR` | menor privilégio; cada endereço é uma partição Kafka independente, então um papel travado não bloqueia os outros |
| D40 | (N1) Para assinar como `ATTESTOR`, o signer confere a asserção WebAuthn do operador (e do checker, acima da alçada) sobre o payload final, com as chaves públicas do **registro de passkeys do próprio signer** | escrow-api, tx-manager ou Kafka comprometidos não atestam sozinhos; o maker-checker vale até a assinatura |
| D41 | (N2) Pausa emergencial e revogação de papel imediatas pelo Safe (sem timelock); despausar, upgrade, taxa e concessão de papel continuam com timelock de 48 h | contém chave vazada em minutos; o poder imediato só serve para parar, nunca para mover fundos |
| D42 | (N3) Kafka com mTLS e ACL por tópico desde o laboratório; só a escrow-api produz pedidos de atestação e liquidação, e só o audit-service produz pedidos de ancoragem | produtor falso não injeta pedido de tx; o teste de ACL existe desde o início |
| D43 | (N4) On-chain só vão compromissos com sal secreto (HMAC), nunca hash simples de dado previsível | hash de CPF ou de termos não é revertido por força bruta |
| D44 | (N6) KYC do detentor revogado com escrow aberto: a contrapartida de pagamento fica retida até regularizar | nunca paga a quem perdeu o KYC; prazo e rito de regularização a definir com compliance |
| D45 | Duas aprovações + CODEOWNERS nas pastas do signer, dos contratos e das políticas de autorização (reduz R3) | um desenvolvedor ou conta comprometida não muda sozinho o que assina ou o que custodia |
| D46 | (N5) O voucher fixa o endereço do comprador; a factory exige `msg.sender` igual a ele | quem copia o voucher do mempool não cria o escrow |
| D47 | (N7) Allowlist de tokens aceitos nas contrapartidas on-chain, mantida pela governança (Safe + timelock) | token com taxa, rebase ou hook não quebra a contabilidade |
| D48 | Passkeys de operador entram no registro do signer só por um processo separado, com maker-checker do time de segurança; a escrow-api não escreve nesse registro | API comprometida não cadastra passkey falsa e não anula a D40 |
| D49 | (P15) Tx de cancelamento: o signer aceita, para qualquer papel, uma tx de valor 0 para o próprio endereço com o nonce de uma intenção cancelada | um nonce abandonado não trava as tx seguintes do papel; a operação não move valor |
| D50 | (P16) `attest(counterpartId, evidenceCommitment, declaredAmount)` reverte se `declaredAmount` divergir do valor registrado da contrapartida | o signer aplica a alçada sobre um valor garantido on-chain, sem confiar na escrow-api nem no RPC |
| D51 | (P21) O deadline é o prazo para **cumprir**: `refund` só em `Active` depois do deadline; em `Ready`, só `settle`, a qualquer momento | nunca se desfaz uma negociação em que as duas partes já cumpriram |
| D52 | (P17) O vendedor aceita os termos na API (`ACCEPTED`) antes de o voucher ser emitido | ninguém cria negociação on-chain contra um vendedor que não concordou |
| D53 | (P20) Em `Ready`, `settle` pode ser chamado pelo `SETTLER`, pelo comprador, pelo vendedor ou pelo detentor do NFT | se a plataforma parar, as partes liquidam sozinhas |
| D54 | (P18) Prazo de arbitragem de **24 dias** a partir da abertura da disputa; vencido sem decisão, qualquer conta pode chamar o reembolso | fundos nunca ficam presos numa disputa |
| D55 | (P19) Com o sistema pausado, o `refund` continua liberado (após o deadline em `Active`, ou após o prazo de arbitragem em `Disputed`) | a pausa contém o incidente sem prender o dinheiro do cliente |
| D56 | (P22) O árbitro de cada negociação é fixado no voucher na criação, escolhido de uma lista aprovada (papel `ARBITER` no AccessManager, concedido via timelock); a factory confere o papel | as partes sabem quem decide desde o início; nenhum papel novo no HSM |
| D57 | Pedidos de tx em dois tópicos: `escrow.tx.requested` (só a escrow-api produz) e `audit.anchor.requested` (só o audit-service produz); o tx-manager confere o papel do signer contra o tópico de origem (refina D42) | a ACL do Kafka é por tópico, não por partição; com um tópico só, a escrow-api poderia pedir tx de ancoragem |
| D58 | (P23) Registro de passkeys do signer em base própria no MongoDB (`signer_passkeys`): o signer só lê; só a ferramenta de cadastro do time de segurança escreve | revogação imediata, com a mesma operação (Vault, backup) dos outros bancos |
| D59 | (R-08) Cada passkey do registro do signer leva a assinatura de **dois membros do time de segurança** (chaves de cadastro); o signer ignora passkey sem as duas assinaturas válidas | escrever no banco não basta: um admin do MongoDB não anula a D40 |
| D60 | (R-09) O recebível é um direito **condicionado à entrega**: se a negociação for reembolsada, o NFT é queimado sem pagamento. A transferência do NFT fica travada nos **3 dias** antes do deadline enquanto a negociação estiver `Active` (e sempre em `Disputed`) | risco explícito para quem compra o recebível; ninguém compra um recebível na véspera do reembolso |
| D61 | (R-10) Voucher vencido sem criação pode ser reemitido (mesmo `escrowId`, novo deadline), sem refazer o aceite do vendedor; a negociação só expira de vez se o próprio prazo dela vencer antes da criação | o CREATE2 e o uso único se referem ao `escrowId`, então reemitir não abre brecha |
| D62 | (LLD CONFLICT-02) As instâncias de `Escrow` consultam `accessManager.hasRole(roleId, msg.sender)` e exigem atraso de execução zero; o modificador `restricted` fica só nos contratos de endereço fixo | nenhuma configuração no `AccessManager` por negociação; a factory não vira admin |
| D63 | (LLD OPEN-03, decidido pelo assistente a pedido do usuário) Contrapartidas on-chain aceitam **ERC-20 e ERC-721** da allowlist; ERC-1155 fica de fora | pagamentos (stablecoins, tokens regulados ERC-3643) são ERC-20; ativo único é ERC-721; ERC-1155 traria callback obrigatório e um terceiro caminho de custódia |
| D64 | (LLD OPEN-04) A taxa é **fotografada na criação** da negociação | as partes sabem a taxa desde o início; mudança de taxa só vale para negociações novas |
| D65 | (LLD OPEN-05, parcial) Taxa inicial de **1% (100 bps)**; o valor do teto `MAX_FEE_BPS` continua em aberto | — |
| D66 | (LLD OPEN-06) `EscrowFactory.revokeVoucher(escrowId)` pelo `TERMS_APPROVER` quando a negociação é cancelada off-chain com voucher emitido; o papel passa a enviar tx além de assinar typed data (ajusta D39) | negociação cancelada na API não pode mais ser criada on-chain |
| D67 | (LLD OPEN-08) `resolveDispute` também exige o papel `ARBITER`: árbitro revogado não decide | árbitro comprometido ou afastado não decide; substituição pela D71 |
| D68 | (LLD CONFLICT-01) Pausa global num único flag da `EscrowFactory`, consultado por `Escrow`, `ReceivableNFT` e `IdentityRegistry`; uma tx do Safe pausa tudo | `Pausable` por instância exigiria uma tx por negociação aberta durante o incidente |
| D69 | (LLD OPEN-05) `MAX_FEE_BPS = 100` (1%), igual à taxa inicial: a taxa só pode **baixar** sem upgrade | garantia máxima ao cliente; subir a taxa exige nova implementação, com timelock |
| D70 | **Aposentada pela D85.** (LLD OPEN-07) Negociação com as duas contrapartidas off-chain é permitida: o contrato é a fonte da verdade de **quando** e **para quem** (detentor do NFT) o banco libera o dinheiro da conta bolsão, sem DvP atômico | cobre a venda de qualquer coisa (bem físico, serviço) paga por Pix |
| D71 | (LLD OPEN-09) Árbitro revogado com disputa aberta: a governança nomeia um substituto via timelock e o prazo de 24 dias continua contando | revogar não basta para decidir a disputa; a troca fica pública 48 h antes de valer |
| D72 | (LLD) Aprovadas as propostas PROP-01/02 (storage ERC-7201; uma negociação por `Escrow`, contrapartidas em campos fixos), PROP-06 (fronteiras de tempo) e PROP-07/08/10 (`escrowId` `bytes32` = salt = `tokenId`; KYC com `validUntil`; KYC checado na criação, na transferência do NFT e no settle) | — |
| D73 | (LLD) Aprovadas PROP-09 (âncora sequencial), PROP-11 (`releaseHeldPayment` por qualquer conta) e PROP-12 (taxa à tesouraria já no settle); o `AuditAnchor` passa a ser **UUPS** (substitui PROP-13), com o mesmo timelock | o endereço da âncora é permanente para quem verifica a auditoria |
| D74 | O vendedor assina on-chain (EIP-712, na própria carteira) o aceite do `termsCommitment`; a factory confere essa assinatura, além do voucher, na criação | prova on-chain de que as duas partes aceitaram o mesmo contrato |
| D75 | **Token de recibo BRL:** o comprador paga por Pix na conta bolsão; o banco congela os reais vinculados à negociação e a plataforma emite tokens **BRL** 1:1 direto no escrow. **Muda o sentido da D2:** as partes continuam sem entregar chaves, mas o dinheiro fica sob custódia do banco | sem parceiro de on-ramp, sem câmbio, sem stablecoin; o escrow funciona igual com a contrapartida de pagamento on-chain |
| D76 | O token BRL é **restrito**: só a plataforma emite, só um escrow registrado recebe, nunca sai do escrow, e é queimado no desfecho | não circula, então não vira stablecoin: é o lançamento contábil on-chain do saldo congelado |
| D77 | **Liquidação:** o escrow queima o BRL (valor líquido e taxa) e emite o evento; o banco faz o Pix ao detentor do NFT, menos a taxa, e lança a taxa para a tesouraria fora da chain. **Reembolso:** queima e Pix de volta ao comprador. Ajusta a D73 (PROP-12): para o BRL, a taxa não é transferência on-chain | o vendedor recebe reais sem precisar de cripto |
| D78 | Controles da emissão **no contrato:** só para escrow `Active`, com a contrapartida de pagamento pendente, no valor exato e uma única vez | uma chave de emissão roubada não cria dinheiro solto nem paga em dobro |
| D79 | MVP **só com Pix**; cartão de crédito numa fase seguinte | sem chargeback de cartão. **Motivo corrigido pela D113:** o Pix tem devolução por fraude (MED) e bloqueio cautelar; o valor congelado não é definitivo |
| D80 | Nome e símbolo do token: **BRL** (no código, contrato `BrlToken`); novo papel `BRL_MINTER` no HSM, com endereço e partição Kafka próprios (amplia D39) | — |
| D81 | (LLD OPEN-17) BRL só é emitido depois de **Pix confirmado** (webhook do Pix, com mTLS e anti-replay) **e conciliado**; o signer confere a prova de conciliação antes de assinar como `BRL_MINTER` | todo BRL tem real congelado por trás; reduz T39 |
| D82 | (LLD) Aprovadas PROP-14 (emissão via `Escrow.fundPayment`), PROP-15 (`BrlToken` ERC-20 restrito e UUPS) e PROP-16 (pagamento sempre em BRL; entrega em ERC-20 ou ERC-721, depositada pelo vendedor) | — |
| D83 | (LLD OPEN-18) O BRL tem **6 casas decimais** | precisão para a taxa em bps; o Pix paga em centavos, então o arredondamento ao centavo fica em aberto (PROP-17) |
| D84 | (LLD OPEN-15) Cada parte usa uma **smart account com passkey** criada para ela. **Antecipa a account abstraction da fase 2 e substitui a D16** | a parte assina com o celular, sem conhecer cripto, e continua sendo ela quem assina (não custodial) |
| D85 | (LLD OPEN-16) **A D70 está aposentada:** o pagamento é sempre BRL on-chain | um modelo só; nenhum caso do MVP usa as duas contrapartidas off-chain |
| D86 | (LLD OPEN-19) A prova de conciliação é uma mensagem **assinada pelo sistema de conciliação do banco** sobre (`escrowId`, valor, id do Pix); o signer confere a assinatura com a chave pública desse sistema antes de assinar como `BRL_MINTER`. **Formato da mensagem substituído pela D114** | uma escrow-api comprometida não inventa conciliação; T39 cai para Baixo |
| D87 | (LLD OPEN-20) Smart accounts no padrão **ERC-4337** (EntryPoint padrão + bundler + paymaster) | padrão de mercado; contas auditadas disponíveis; trocar de bundler não muda contrato |
| D88 | (LLD OPEN-22) **Paymaster da plataforma** patrocina o gás das partes, só para chamadas aos contratos do Smart Escrow | a parte nunca precisa de ETH; o patrocínio não serve para outra coisa |
| D89 | **Atraso ajustado pela D108 (3 dias).** (LLD OPEN-23) Recuperação de passkey perdida pela plataforma, após KYC, com **atraso de 48 h** que a própria conta pode cancelar | o cliente nunca perde tudo; uma troca indevida pode ser cancelada pelo dono durante o atraso |
| D90 | (LLD) Aprovadas PROP-17 (valores em BRL múltiplos de R$ 0,01; taxa arredondada para baixo ao centavo) e PROP-18 (assinaturas das partes verificadas por ERC-1271) | todo valor de liquidação é pagável por Pix; funciona com smart accounts |
| D91 | (LLD) Aprovadas PROP-19 (sem tesouraria on-chain: a taxa é queimada com o BRL e lançada pelo banco; a D17 passa a valer fora da chain) e PROP-21 (a pausa bloqueia o que move valor ou cria compromisso; `refund`, `revokeKyc`, `revokeVoucher` e `anchor` continuam liberados) | menos parâmetro de governança; a pausa contém o incidente sem prender ninguém |
| D92 | (LLD) Aprovadas PROP-20/25 (ERC-721 entra e sai do escrow por `transferFrom`, sem callback), PROP-22 (endereços fixos imutáveis na implementação), PROP-23 (decisão pela entrega exige o pagamento cumprido) e PROP-24 (`openDispute` em `Active` só antes do deadline) | sem callback de NFT no escrow; sem liquidação sem dinheiro; sem corrida entre disputa e reembolso |
| D93 | (LLD OPEN-25) Ciclo do deploy resolvido calculando antes os endereços pelo nonce de uma conta de deploy dedicada; o script confere cada endereço criado contra o previsto e aborta se divergir | tudo imutável, sem função de configuração extra |
| D94 | (LLD OPEN-26) O tempo em que o sistema ficou pausado é **descontado** do prazo de 24 dias da arbitragem | uma pausa não decide disputas |
| D95 | (LLD `createEscrow`) Partes não nulas e distintas, com o árbitro fora das partes (C04); prazo da negociação posterior à validade do voucher (C06); o escrow é registrado em `isEscrow` antes do `initialize` (E02) | ninguém arbitra a própria negociação; nenhuma negociação nasce vencida; o NFT aceita o mint na mesma tx |
| D96 | (LLD OPEN-27) Papéis configurados por um **contrato de bootstrap**: o `AccessManager` nasce com o bootstrap como admin; no constructor, numa única tx, o bootstrap registra as funções, concede os papéis, entrega o admin ao Timelock e renuncia. Nenhuma conta comum tem poder de admin em momento algum | ou tudo é configurado e devolvido, ou nada acontece |
| D97 | (LLD OPEN-28) Só o Safe executa operações maduras do Timelock | ninguém de fora escolhe o momento de uma operação de governança |
| D98 | (LLD) Compromissos (`pixRefCommitment`, `evidenceCommitment`, `reasonCommitment`) nunca podem ser zero; erro `DeliveryNotReceived` no depósito de ERC-721; em `PaymentHeld`, a entrega vai ao comprador mesmo assim | toda ação deixa referência auditável; o comprador não paga pelo problema de KYC do detentor |
| D99 | (LLD OPEN-29) Devolução da entrega on-chain no reembolso em padrão **pull**: o `refund` registra a devolução pendente e o vendedor a retira depois com `withdrawReturnedDelivery()`, liberada também durante a pausa | um token que bloqueia a devolução não trava o reembolso do comprador |
| D100 | (LLD) Aprovados: detentor do NFT que não é parte não abre disputa; decidir pela entrega on-chain exige o ativo depositado; a decisão do árbitro dá a entrega off-chain por cumprida; `Refunded` com valor pago = 0 quando o BRL nunca foi emitido; `fundPayment` confere o saldo de BRL recebido | quem disputa é quem negociou; nunca se paga sem o ativo ir ao comprador; o banco sabe quando não há Pix a devolver |
| D101 | (LLD OPEN-30) O Safe administra os papéis operacionais no `AccessManager`, com `grantDelay` de 48 h em cada um: revogação imediata, concessão efetiva só 48 h depois (`hasRole` devolve falso até lá). O Timelock continua com o `ADMIN_ROLE` | cumpre a D41 com o próprio mecanismo do `AccessManager` |
| D102 | (LLD) Aprovadas PROP-26 (reemissão só de voucher vencido, nunca de revogado), PROP-28 (allowlist recusa ativo nulo, sem código ou igual ao `BrlToken`) e PROP-29 (migração de upgrade UUPS por `reinitializer` na mesma tx) | negociação cancelada não volta; configuração inválida não entra; migração com falha desfaz o upgrade |
| D103 | (LLD OPEN-31) Se a versão fixada do `AccessManager` aplicar o `minSetback` às mudanças de `grantDelay`, a janela inicial (concessão ainda imediata por alguns dias após o deploy) é aceita e documentada no runbook do deploy. **Substituída pela D118** | evita modificar contrato de terceiros; o Safe já exige 2 de 3 |
| D104 | (LLD) Aprovados: KYC do destino conferido também no mint do NFT; `approve` e `setApprovalForAll` do NFT sem restrição; `InvalidAccount` para endereço nulo e `revokeKyc` idempotente no `IdentityRegistry`; `AuditAnchor` começa a sequência em 1; `BrlToken` recusa mint de zero | regras explícitas e testáveis; a restrição do NFT fica toda na transferência |
| D105 | (LLD PROP-27, **rejeitada**, decidido pelo assistente a pedido do usuário) A devolução da entrega vai sempre para o próprio vendedor: `withdrawReturnedDelivery()` sem parâmetro de destino | se o bloqueio do token for sanção ou ordem judicial, redirecionar o ativo para outro endereço contornaria o congelamento do emissor |
| D106 | (LLD) Em `reassignArbiter`, o substituto precisa ser diferente do árbitro atual | troca que não troca nada é recusada |
| D107 | (LLD OPEN-24) Smart account das partes: **Safe** com módulo ERC-4337, signer de passkey (WebAuthn, ERC-1271) e módulo de recuperação social auditado. Versões e EntryPoint a fixar na configuração | mesmo stack da governança (D9); maior histórico de auditoria; os três módulos de que precisamos já existem |
| D108 | Recuperação de conta com atraso de **3 dias** cancelável pelo dono, usando o módulo de recuperação auditado (ajusta a D89) | módulo pronto e auditado; mais tempo para o dono perceber e cancelar |
| D109 | Papel `RECOVERY_GUARDIAN` no HSM (guardião de recuperação de cada conta), com maker-checker e passkeys dos aprovadores conferidas pelo signer, como na D40 | a escrow-api comprometida não toma contas de clientes |
| D110 | `EscrowPaymaster` no modelo **verifying**: só patrocina `UserOperation` com assinatura de patrocínio do papel `PAYMASTER_SIGNER` no HSM; o signer aplica a política (destino, seletor, simulação, limites por conta, pausa) | independe do formato de chamada da conta; política testável no signer |
| D111 | (LLD PROP-30) `EscrowPaymaster` **imutável**; troca do signer de patrocínio, teto de custo e saques do depósito via Timelock | lógica mínima, sem proxy para proteger |
| D112 | Assinatura de patrocínio do paymaster vale por **30 minutos**. **Substituída pela D119** | folga para o usuário concluir a operação; a janela depois de uma pausa ou de vazamento da chave fica registrada na T41 |
| D113 | (Revisão externa) **Carência entre o Pix de entrada e o settle:** a negociação só liquida depois de N dias contados da confirmação do Pix que financiou o BRL. O valor de N e o tratamento de um MED ou bloqueio cautelar que chegue **durante** a carência estão na P27. Contestação que chegue **depois** do payout é perda da plataforma, coberta por provisão | o MED pode devolver o Pix de entrada; sem carência, o banco já teria pago o vendedor quando a contestação chegar |
| D114 | (Revisão externa) A prova de conciliação passa a ser uma mensagem tipada no estilo EIP-712: domínio (nome, versão, `chainId`, endereço do `BrlToken`), finalidade (`FUND_PAYMENT`), `escrow`, valor, id end-to-end do Pix, emissão e validade. O signer recusa prova vencida, de outro domínio ou com id de Pix já usado. Substitui o formato da D86 | uma prova não vale em outra rede, para outro escrow ou depois de vencida |
| D115 | (Revisão externa) **Job diário de lastro:** `totalSupply` do BRL num bloco de referência + payouts ainda não confirmados = saldo congelado na conta bolsão. Divergência gera alerta crítico e o signer suspende o papel `BRL_MINTER` até a reconciliação | transforma a I-O13 numa checagem que roda sozinha (nova I-O15) |
| D116 | (Revisão externa) **Fencing token no lease do nonce:** cada claim do lease (D11) recebe uma época crescente. Gravações do tx-manager são condicionais à época atual, e o signer recusa pedido com época menor que a maior já vista para aquele endereço | um tx-manager travado que perdeu o lease não assina nem grava com nonce velho (nova I-O16) |
| D117 | (Revisão externa) **Ledger de partidas dobradas** na fase do núcleo financeiro, com contas para conta bolsão congelada, obrigações de payout, taxa, devoluções e provisão de fraude. Até lá, `pix_receipts` e `payouts` são a fonte | contabilidade auditável do BRL como ativo contábil, não só como ERC-20 |
| D118 | (Revisão externa) A `EscrowFactory` **nasce pausada** no bootstrap. O unpause só é agendado no Timelock depois que um script de verificação on-chain passar: `grantDelay`, papéis, admin de cada alvo e ausência de poder do deployer. Substitui a D103 | não existe janela operacional com concessão imediata; o unpause de 48 h já passa do `minSetback` |
| D119 | (Revisão externa) Assinatura de patrocínio do paymaster vale por **5 minutos**, renovada pelo app. Teto global on-chain: o depósito do paymaster no `EntryPoint` fica pequeno e é recarregado uma vez por dia; os limites por conta e por operação continuam no signer. Substitui a D112 | uma operação que reverte (por pausa, por exemplo) ainda consome gás do paymaster; a perda máxima por dia fica limitada pelo depósito |
| D120 | (Revisão externa) **Recuperação de conta:** aviso ao cliente em pelo menos dois canais quando a recuperação começa; enquanto ela está pendente, o signer não patrocina operações nem emite voucher para a conta. O modelo de confiança passa a dizer que **o uso da conta é não custodial, mas a recuperação é controlada pelo banco**. Limite de recuperações por período não foi adotado | o dono percebe e cancela; o atacante não aproveita a janela, porque a conta não tem ETH para operar sem patrocínio |
| D121 | (Revisão externa) **DevSecOps:** Gitleaks, Semgrep, Slither e assinatura de imagem com cosign desde o primeiro commit, em CI/CD no GitHub Actions com actions fixadas por SHA. Vault PKI antes da homologação; Vault Transit nos campos classificados como CONFIDENCIAL antes da homologação; unseal de produção antes da produção. Fecha o R3 | o maior risco do threat model é perder o controle do software |
| D122 | (Revisão externa) **Beacon versionado por grupo já no MVP:** a factory mantém um registro de grupos, cada um com o seu `UpgradeableBeacon` e uma versão. Cada escrow nasce no grupo ativo e fica preso a ele; upgrade, criação de grupo e troca do grupo ativo passam pelo Timelock. O desenho detalhado volta ao LLD (P28). Complementa a D20 e o ADR 0002 | um upgrade com defeito atinge um grupo, e não todas as negociações; a versão de cada escrow fica rastreável |
| D123 | (Infra) Laboratório com **MongoDB replica set de 1 nó** e **Kafka KRaft de 1 nó**; topologia de produção (3+ nós, `min.insync.replicas=2`) na fase de hardening | transações e ordem por partição funcionam; cabe na memória do Mac |
| D124 | (Infra) **mTLS em tudo** com uma CA de laboratório gerada por script (`stack/pki/gen-lab-pki.sh`). O CN do certificado é a identidade no Kafka (principal e ACL), no Vault (login) e no simulador do banco | a ACL por tópico (D57) e o privilégio mínimo ficam testáveis desde o laboratório, como em produção |
| D125 | (Infra) Vault em modo dev com um listener mTLS; serviços entram pelo próprio certificado (auth `cert`). Credencial dinâmica do MongoDB nasce no banco do serviço, com `revocation_statements` no mesmo banco | sem segredo de bootstrap nos serviços; a revogação funciona de verdade (achado do teste de fumaça) |
| D126 | (Infra) Configuração como **scripts idempotentes** (mongosh, vault, kafka-acls) e um único `stack/compose.yaml` em seções, com uma pasta por serviço. **Organização do compose substituída pela D132** | o Andromeda não aceitava `include` nem âncoras; rodar de novo nunca quebra o ambiente |
| D127 | (Infra) Keycloak em modo `start` (só HTTPS), realms sem papéis (D33), clientes confidenciais com `private_key_jwt`, PKCE S256, PAR e DPoP; o perfil FAPI 2.0 é aplicado junto com os BFFs (P32) | o `start-dev` mantém o HTTP aberto; autenticação forte sem misturar autorização no IdP |
| D128 | (PoC P29) O signer usa o **SunPKCS11 do JDK** para assinar com secp256k1 no HSM; chaves `sensitive`, não extraíveis e só para assinar; low-s e recovery id calculados na aplicação com o web3j | provado com 200 assinaturas e verificação independente pelo `cast`; nenhuma dependência PKCS#11 de terceiros no componente mais crítico |
| D129 | (Infra) **Simulador do banco** em Node + viem, fora de produção: Pix, prova de conciliação EIP-712 (D114), payout idempotente, MED e KYC com webhooks | permite testar o fluxo financeiro de ponta a ponta sem o banco |
| D130 | (Infra) CI no GitHub Actions com actions fixadas por SHA: gitleaks com regras do projeto (chave de nó Besu, keyfile), semgrep, shellcheck, validação dos diagramas e do compose, build e PoC do HSM; o job de contratos liga quando houver `foundry.toml` | os gates da D121 rodam desde o primeiro commit |
| D131 | (Infra) A base do signer ganha `used_conciliation_proofs` (id do Pix usado uma vez, D114) e `lease_epochs` (maior época por endereço, D116), com papel de banco só-acréscimo | as invariantes I-O16 e I-O17 precisam de estado durável no signer |
| D133 | (P27) **Carência on-chain no `settle`:** a negociação só liquida `settlementHold` segundos depois da emissão do BRL (`paymentFundedAt`); o valor é **fotografado na criação**, como a taxa, e governável pelo Timelock para as próximas negociações. **5 dias** no laboratório; compliance confirma antes de produção. Detalha a D113 | contrato e banco nunca divergem: se o contrato diz `Settled`, a carência já passou |
| D134 | (Infra) Keycloak do laboratório com o banco embutido num **volume nomeado** | usuários, OTP e passkeys sobrevivem a `down` + `up`; Postgres fica para o hardening |
| D135 | (P27) **MED durante a negociação:** `Escrow.reversePayment` desfaz **só uma negociação ainda não liquidada** (`Active`, `Ready` ou `Disputed`, com BRL emitido), pelo papel novo `PAYMENT_REVERSER` no HSM. O signer exige ordem de reversão assinada pelo banco e **maker-checker**. O BRL é queimado e o Pix volta **à conta de origem** do Pix de entrada, nunca a uma conta informada pelo comprador. Reabre, de forma restrita, o papel de reversão recusado na revisão externa | devolve à vítima dentro do prazo do MED sem dar à plataforma poder sobre negociação liquidada |
| D136 | (LLD) Aprovadas PROP-31 a PROP-38: carência também na decisão do árbitro pela entrega; carência em tempo real, sem descontar pausa, com limites de 1 a 30 dias; `groupId` assinado no voucher e igual ao grupo ativo; `reversePayment` bloqueada na pausa; ordem do banco amarrada ao Pix que financiou a negociação; beacons criados só pela factory, com dono Timelock e `VERSION()` na implementação; NFT do recebível travado durante a carência | detalhes que o LLD precisou fixar para a D122, a D133 e a D135 |
| D137 | (P33) O app **orienta o vendedor a enviar o bem só depois da carência** (mostra `settlementReleaseAt`), e o aceite dos termos deixa explícito que quem envia antes assume o risco de reversão por MED | protege o vendedor sem custo de seguro nem perda direta para a plataforma |
| D138 | (Infra) Rede Besu do laboratório **recriada em Osaka** (estava em London), com chaves novas dos 4 validadores, `static-nodes.json` e `data-path` novo (`stack/besu/rotate-network.sh`); Anvil também em Osaka. `PUSH0`, `MCOPY` e o precompile P-256 conferidos por `stack/besu/check-evm.sh`. Resolve a OPEN-21 e a rotação da P30 | passkey verificada on-chain a custo baixo; a mesma EVM no compilador, no Anvil e no Besu |
| D139 | (Base Foundry) solc **0.8.39**, `evm_version` **osaka**, pipeline legado com otimizador e **sem via-IR**, otimizador Yul desligado, OpenZeppelin **5.7.0** (Contracts e Upgradeable), forge-std 1.17.0, Foundry 1.10.1; EntryPoint fixado na **v0.7.0** pela compatibilidade com o módulo ERC-4337 do Safe. Resolve a OPEN-01 ([`docs/setup-report.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/setup-report.md) do smart-escrow-contracts) | versões estáveis e conferidas na lista de bugs; o único bug aberto relevante fica mitigado |
| D141 | (Meta-repo) Cada serviço é um **repositório próprio** `smart-escrow-<x>`, ligado ao `smart-escrow` por submódulo: os contratos (`smart-escrow-contracts`, extraído com histórico), cada oráculo e cada microserviço. As esteiras vêm de workflows reutilizáveis do `smart-escrow`, fixados por SHA (ADR 0021). Substitui a parte da D140 em que os contratos eram pasta do repositório principal | cada serviço com a própria esteira e as próprias aprovações, e um padrão único de gates |
| D142 | (Meta-repo) A esteira do `smart-escrow` faz documentação, laboratório e **integração**: valida os submódulos no commit em que estão fixados (contratos hoje; e2e quando houver serviços) | pega quebra entre serviços antes de produção |
| D143 | (ABI) ABI e endereços como **artefatos versionados** publicados pela esteira do `smart-escrow-contracts` a cada tag (`contracts-abi` e `deployments-<chainId>`), no GitHub Packages (Maven e npm), migrável para o Nexus do banco; quebra de ABI exige versão major, conferida no CI (ADR 0022) | fonte única no código compilado; o serviço não depende do código Solidity |
| D147 | (Fluxo) **Trunk-based**: `main` sempre liberável, branches curtas por tipo (`feat/`, `fix/`, `chore/`…), PR com squash e branch apagada no merge (ADR 0023) | combina com CI forte, squash e submódulos; evita os merges dobrados do GitFlow |
| D148 | (Fluxo) **Conventional Commits** no título do PR, conferido no CI (`reusable-pr-title.yml`); versão e changelog automáticos com release-please | o squash usa o título; versão e trilha de auditoria saem do histórico |
| D149 | (Release) Semver por repositório + **release do sistema como BOM**: a tag `system-vX.Y.Z` do `smart-escrow` fixa o commit de cada submódulo e o release publica a lista de materiais (`scripts/release/bom.sh`) | uma tag diz exatamente qual versão de cada parte roda junto |
| D150 | (Release) **Build uma vez, promover o artefato** (imagem assinada, pacote de ABI) de dev para homolog e prod pelos GitHub Environments | o que foi testado em homolog é o que vai para prod |
| D151 | (Ambientes) **dev**: Besu QBFT do laboratório (ativo, aprovação automática) · **homolog**: Besu QBFT dedicada (1 aprovação) · **prod**: Besu permissionada do banco (1 aprovação; contratos por Safe + Timelock). O Anvil é ferramenta de teste local, não ambiente | mesma tecnologia de prod desde dev; só dev existe por enquanto |
| D152 | (Ambientes) Definição em `deploy/environments/{dev,homolog,prod}/environment.yaml` no `smart-escrow`, sem segredos (Vault de cada ambiente), validada no CI (`scripts/deploy/validate_environments.py`) | revisada no mesmo fluxo da BOM; regra de promoção e aprovação conferida por máquina |
| D153 | (Fluxo) Correção urgente: na `main` primeiro; `release/x.y` criada a partir da tag só quando prod não pode receber a `main`, com cherry-pick | a `main` continua sendo a fonte da verdade |
| D154 | (Entregas) Contratos implementados **por dependência** (base → satélites → ativos → núcleo → deploy dev), **um PR por contrato** (o `Escrow` em dois: fluxos de valor; disputa e reembolso) e o paymaster depois do núcleo. Cada PR: BTT + fuzz, gates verdes e revisão de segurança do diff; o núcleo ganha invariantes com handler e auditoria independente no fim do M3 | cada contrato chega ao núcleo testado; revisão focada por PR |
| D155 | (Entregas) **Substituída pela D163.** Entregas rastreadas em `.issues/<repositorio>/<marco>/NNNN-slug.md` no `smart-escrow`: front matter com id, número, marco, labels, **ADRs**, dependências, status e PR; `.issues/INDEX.md` gerado mostra o progresso por marco e por ADR. Validado no CI (`scripts/issues/issues.py check`) | visão das etapas no repositório, revisada em PR como código, ligada às decisões |
| D156 | (Entregas) **Substituída pela D163.** **O arquivo é a fonte da verdade**: o workflow `issues-sync` cria e atualiza issues, marcos e labels (`adr:NNNN`, `marco:Mx`) a partir dele, traz o status do GitHub (fechada → `done`, PR aberto → `in-progress`) e importa para `inbox/` as issues criadas no site, devolvendo tudo por PR | o GitHub e o repositório não divergem; edição pelo site não se perde |
| D157 | (Entregas) Templates de issue (contrato, bug, achado de segurança) e de PR com `Closes #n` nos repositórios; falha explorável em código implantado vai por security advisory privado, nunca por issue pública. Épico fixado por repositório; board do GitHub Projects quando o escopo `project` for liberado (P37) | toda issue e todo PR nascem no mesmo formato, ligados à entrega |
| D158 | (ABI, issue #2) Refinamentos da ABI na base compartilhada, sem mudar regra: views `groupCount`, `deliveryAssets` e `totalPausedDuration` na factory (do catálogo de storage); `FACTORY`, `termsCommitment`, `dispute`, `arbitrationEndsAt` e `deliveryReturnPending` no `Escrow`; `VERSION` como `view`; `ReceivableNFT.mint` devolve o `tokenId`; parâmetro de `setKyc` chamado `expiry`. A ABI só congela na versão que fecha o M3 (`docs/security/reviews/2026-12-12-base-compartilhada.md do smart-escrow-contracts`) | leituras que o backend, o indexer e o app precisam, previstas no storage; nenhuma muda permissão nem fluxo de valor |
| D159 | (Entregas) **Ajustada pela D163: o título é escrito direto no GitHub, e não gerado.** Título das issues no GitHub como **`[ADR-NNNN] - <título>`**, com o ADR principal (o primeiro da lista `adrs`), gerado pelo `issues.py`; épico `[ROADMAP] - …`; bug e achado aberto no site `[BUG] - …` ou `[SEC] - …`. O título do PR continua em Conventional Commits. Board do GitHub Projects ligado aos repositórios, com as automações nativas (auto-add, fechada → Done, PR merged → Done) e a segunda conta com Write | o board e as listas de issues mostram de cara qual decisão cada entrega implementa; o prefixo gerado não diverge do arquivo |
| D160 | (Convenção) **Comentários de código em inglês correto:** NatSpec, comentários de linha, mensagens de `assert`/`require`, strings de teste e comentários de configuração. Português fica em `docs/`, `.issues/`, PRs, issues e templates. Aplicado ao `smart-escrow-contracts` no PR da issue #2; os scripts e workflows existentes são convertidos na P38 | o código é lido por auditores, por ferramentas e pelo time técnico do banco; um idioma só no código evita NatSpec misturado no ABI e na documentação gerada |
| D161 | (Entregas) **Substituída pela D163.** Cada repositório de serviço tem um `issues-notify.yml` que, quando uma issue ou PR dele abre, fecha ou reabre, envia `repository_dispatch` (`issues-sync`) ao `smart-escrow`; o `issues-sync` passa a rodar nesse evento e nas issues do próprio `smart-escrow`. O agendamento de 6 h fica como rede de segurança. O mesmo `ISSUES_SYNC_TOKEN` vira segredo de cada serviço; o workflow não faz checkout nem roda código do PR | o merge de uma entrega aparece no `.issues/` em minutos, e não em até 6 h; sem `pull_request_target`, PR de fork não recebe o segredo |
| D162 | (LLD, issue #3) `IdentityRegistry` com `FACTORY` imutável no constructor (endereço previsto no deploy) e `initialize(accessManager)`, como no fluxo de deploy; o catálogo de funções, que pedia `initialize(accessManager, factory)`, foi corrigido. `EnforcedPause()` declarado na `IIdentityRegistry` (mesmo seletor do OpenZeppelin) e `InvalidAccount` também para `factory` e `accessManager` nulos. `dynamic_test_linking = false` no Foundry, porque os auxiliares `foundry-pp/` derrubam o Slither | o fluxo de deploy é a fonte mais recente; imutável evita SLOAD e só muda por upgrade com Timelock (PROP-22) |
| D163 | (Entregas) **A issue no GitHub é a fonte da verdade:** conteúdo, status, marco, labels e PRs. Criar e mudar entrega é no GitHub; antes de trabalhar numa entrega, o agente lê a issue lá. O `.issues/` vira um **retrato local** gerado por `make issues-pull` (`scripts/issues/issues.py pull`, sem token nos repositórios públicos) e **não é versionado**: no Git ficam só o README e os `repo.yml`. Saem o `issues-sync`, o `issues-notify` dos serviços, o check `entregas (.issues)` do CI e o `ISSUES_SYNC_TOKEN`. Substitui a D155, a D156 e a D161; ajusta a D159 | status é dado vivo e já tem dono; gravá-lo em arquivo versionado exigia até 4 PRs mecânicos por entrega; uma credencial com escrita a menos |
| D164 | (Meta-repo) **Cada repositório leva a própria documentação.** O LLD dos contratos (antes `docs/architecture/solidity/`) vai para `smart-escrow-contracts/docs/lld/`, as revisões de segurança de contrato para `docs/security/reviews/` de lá e o `setup-report.md` para `docs/` de lá; os diagramas são validados no CI dos contratos pelo novo `reusable-docs.yml` (mesmo `validate.mjs`, fixado por SHA). No principal fica a arquitetura do sistema (C4, ADRs, decisões D, threat model, sequências). **Uma entrega é um PR só, no repositório do serviço**; divergência de LLD é corrigida no próprio LLD, e só decisão de sistema vira D aqui. O ponteiro do submódulo é movido no release do sistema ou quando a integração precisa, não a cada entrega. Complementa a ADR 0021 | código, testes, LLD e revisão aprovados juntos; o principal só recebe PR quando muda algo do sistema |
| D146 | (Meta-repo) `blockchain/` guarda **só código que roda na chain** (hoje, os contratos). Oráculos são processos off-chain com chave e assinatura e ficam em `services/oracle-<x>`, ao lado do tx-manager e do event-indexer. Ajusta a D140 e a D141 (que previam `blockchain/oracles`) | o critério de pasta é onde o código executa e como ele muda (C2-OnChain × C2-OffChain), e não "fala com a blockchain" |
| D145 | (Infra) O módulo Besu do Andromeda monta `stack/besu/` direto. A rede foi recriada a partir dela, com os mesmos validadores e recomeçando do bloco 0, e o link `besu` da raiz foi removido. Substitui a parte do link da D144 | sem link no projeto: a rede é recriada a partir da pasta real, e um link para fora do projeto seria montado nos nós |
| D144 | (Meta-repo) Tudo o que é laboratório fica em `stack/`: a rede Besu em `stack/besu` e os dublês em `stack/simulators`. O `besu` da raiz vira link para `stack/besu`, porque o compose da rede é do Andromeda e lê o caminho antigo. `services/` ganha uma pasta por microserviço do C2, com `.gitkeep`, até cada um virar submódulo. **Parte do link substituída pela D145** | a raiz mostra só o que é produto (`blockchain/`, `services/`) e o que apoia (`stack/`, `docs/`, `poc/`) |
| D140 | (Monorepo) Cada projeto numa pasta própria e autocontida: contratos em `blockchain/contracts` (Foundry, com `lib/` própria), oráculos futuros em `blockchain/oracles`, microserviços futuros em `services/<serviço>`. Cada projeto tem um job no CI que roda dentro da sua pasta | os microserviços Java vão ter build, dependências e ciclo próprios; misturar com o Foundry na raiz acoplaria tudo |
| D132 | (Infra) Um `compose.yaml` por pasta de serviço (`stack/<servico>/`), juntados por `include` em `stack/compose.yaml`; caminhos relativos à pasta de cada arquivo. Substitui a parte de organização da D126 | o Andromeda passou a aceitar `include` e âncoras, filtrando todos os serviços juntos; cada serviço fica com compose, configuração, scripts e testes no mesmo lugar |

## Riscos residuais aceitos no MVP (revisar antes de produção)

- **R1** Sem Vault PKI no laboratório: os certificados mTLS são estáticos. Um certificado vazado vale até expirar.
  **Prazo: antes da homologação (D121).**
- **R2** Sem Vault Transit no laboratório: dados pessoais no MongoDB dependem só da criptografia em repouso do banco.
  **Prazo: antes da homologação, nos campos CONFIDENCIAL (D121).**
- ~~**R3** Sem varredura de segredos, SAST nem assinatura de imagem~~ → **fechado pela D121** (ADR 0017): Gitleaks,
  Semgrep, Slither e cosign desde o primeiro commit.
- **R4** Auto-unseal do Vault via HSM (PKCS#11) é recurso Enterprise. O laboratório usa modo dev. **Prazo: antes da
  produção (D121).**
- **R5** Fraude no Pix de entrada contestada **depois** do payout (MED fora da carência): perda da plataforma, coberta
  por provisão (D113).

## Hipóteses a confirmar

- **H1** O árbitro é uma pessoa com carteira própria, e não um papel da plataforma no HSM.
- **H2** A tesouraria é o próprio Safe da governança.

## Pendências

- **P14** Prazo e rito de regularização do KYC na D44 (compliance).
- **P24** Retenção de dados por coleção (auditoria, idempotência, inbox, logs de assinatura), a definir com compliance.
- **P25** Decisões em aberto do LLD dos contratos: [`docs/lld/decisions-open.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/decisions-open.md).
- ~~**P26** Artefatos defasados em relação ao token BRL e às smart accounts~~ → **fechada em 2026-12-12**: sequências
  01, 04 e 05 reescritas; coleções `pix_receipts` e `payouts` no modelo de dados; C4 e threat model sincronizados.
- ~~**P27** Carência e MED~~ → **fechada em 2026-12-12** (D133, D134, D135). O bloqueio cautelar não precisa de
  caminho on-chain: ele acontece no recebimento, antes da conciliação, e o BRL nunca é emitido.
- ~~**P28** Beacon por grupo no LLD~~ → **fechada em 2026-12-12**: [`docs/lld/flows/governance/escrow-groups`](https://github.com/renancorreadev/smart-escrow-contracts/tree/main/docs/lld/flows/governance/escrow-groups),
  `create-escrow`, `deploy` e catálogos; detalhes aprovados na D136.
- ~~**P33** Vendedor que já despachou o bem quando chega o MED~~ → **fechada em 2026-12-12** (D137). O texto do
  aceite dos termos precisa de revisão jurídica antes de produção.
- **P35** GitHub App (ou token dedicado) para o release-please: com o token padrão do Actions, o PR de release não
  dispara os checks obrigatórios e trava na proteção da `main`. Criar o App com `contents` e `pull-requests: write`
  e guardar como segredo `RELEASE_PLEASE_TOKEN` em cada repositório; sem ele, o workflow é pulado.
- ~~**P36** Segredo `ISSUES_SYNC_TOKEN` para o `issues-sync`~~ → **fechada em 2026-12-12** e **obsoleta pela D163**:
  o token deixou de ser usado. Falta revogá-lo no GitHub e apagar o segredo do `smart-escrow` e do
  `smart-escrow-contracts` (P39).
- ~~**P37** Board do GitHub Projects~~ → **fechada em 2026-12-12**: [projeto 6](https://github.com/users/renancorreadev/projects/6)
  criado pelo site, com as automações nativas e o trazorCripto com Write em **Settings → Manage access** (D159). O
  acesso ao projeto vale na hora, sem convite para aceitar. O status "Em andamento" no board é manual: automatizar
  exigiria token clássico com escopo `project`, que dá acesso amplo à conta inteira.
- ~~**P38** Converter para inglês (D160) os comentários dos scripts e workflows que já existem~~ → **fechada em
  2026-12-12**: comentários, docstrings, nomes de passos e descrições de inputs em `.github/`, `scripts/`, `stack/`,
  `poc/`, `.gitleaks.toml`, `.semgrepignore`, `Makefile` e no `smart-escrow-contracts`. Ficam como estão os **nomes dos
  jobs** (são os checks obrigatórios da proteção da `main`), as mensagens impressas pelos scripts, os textos do
  `make help`, os templates de issue e PR e o cabeçalho dos `stack/besu/node-*/config.toml`, que o Andromeda gera.
- **P39** Revogar o fine-grained PAT `smart-escrow-issues-sync` e apagar o segredo `ISSUES_SYNC_TOKEN` dos dois
  repositórios (D163): credencial com escrita que não é mais usada.
- **P34** Simulador e signer para a reversão: o `bank-sim` ainda não emite a `PaymentReversalOrder` EIP-712, e a
  política do signer para `PAYMENT_REVERSER` (D135, PROP-35) entra junto com o signer-service.
- ~~**P29** PoC de assinatura secp256k1 pelo SoftHSM2 via PKCS#11~~ → **fechada em 2026-12-12** (D128):
  `poc/hsm-secp256k1/README.md`.
- **P30** As chaves dos 4 validadores do Besu entraram no commit `a31728d`, que está no GitHub público. Já feito em
  2026-12-12: chaves novas e rede recriada (D138); o commit antigo virou exceção documentada no `.gitleaks.toml`.
  As chaves novas saíram do índice antes do commit (`d240c67`) e ficam fora do Git pelo `.gitignore` da rede, hoje
  em `stack/besu/`. **Fechada em 2026-12-12.**
- **P31** Modo de assinatura das imagens com cosign (sem chave, com log público de transparência, ou com chave fora
  do Git), antes de publicar imagens.
- **P32** Perfil FAPI 2.0 do Keycloak e chaves `private_key_jwt` dos BFFs, junto com a escrow-api.

## Validar e visualizar

Stack de documentação em `stack/compose.yaml` (`structurizr-cli` e Structurizr Lite em 127.0.0.1:8083).

```bash
stackctl smartescrow exec structurizr-cli "/usr/local/structurizr-cli/structurizr.sh validate -workspace /docs/c4/workspace.dsl"
stackctl smartescrow exec structurizr-cli "/usr/local/structurizr-cli/structurizr.sh export -workspace /docs/c4/workspace.dsl -format mermaid -output /docs/generated/c4"
```

Mermaid, DBML e BPMN (dentro do sandbox, depois de `npm install` em `docs/architecture/tooling`):

```bash
npm --prefix docs/architecture/tooling run check   # grava validation/validation-report.md
```

`generated/` contém derivados: não edite. Ainda falta decidir se vai para o Git ou é gerado no CI.
