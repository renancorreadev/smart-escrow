# Glossário do Smart Escrow

| Termo | Significado | Exemplo |
| --- | --- | --- |
| **Negociação** | Nome do escrow na linguagem de negócio e na interface: o acordo entre comprador e vendedor. No código, `Escrow` | "Negociação #123: venda do apartamento 12" |
| **Contrapartida** (*counterpart*) | O que cada parte entrega na negociação: a contrapartida de pagamento (comprador) e a contrapartida de entrega (vendedor). No mercado financeiro também se diz *leg* ou "perna" | 10.000 USDC contra 1 token de imóvel |
| **Contrapartida on-chain** | Contrapartida cujo objeto é um token; a parte deposita o token no contrato Escrow pela própria carteira (`approve` + `deposit` em ERC-20) | Comprador deposita 10.000 USDC |
| **Contrapartida off-chain** | Contrapartida cujo objeto não é token (bem físico, serviço, Pix); nada é depositado, a plataforma atesta com base em evidência | Entrega de um carro comprovada pela transportadora |
| **Atestação** | Transação da plataforma (assinada no HSM) que marca uma contrapartida off-chain como cumprida e grava o compromisso da evidência | `attest(counterpartId, evidenceCommitment, declaredAmount)` |
| **DvP** (*Delivery versus Payment*) | Regra de que entrega e pagamento acontecem juntos ou não acontecem | — |
| **Liquidação** (`settle`) | Transação única que move as duas contrapartidas; se algo falha, tudo reverte | Pagamento → detentor do NFT; ativo → comprador |
| **bps** (*basis points*) | Pontos-base: 1 bp = 0,01%; 100 bps = 1%. Taxa = valor × bps / 10.000, só com inteiros | 50 bps sobre 10.000 USDC = 50 USDC |
| **Teto da taxa** | Limite fixo no código que nem a governança ultrapassa | `MAX_FEE_BPS = 100` (1%, D69): a taxa só pode baixar sem upgrade |
| **Recebível (NFT)** | ERC-721 que representa o direito, **condicionado à entrega**, de receber o pagamento na liquidação. Transferível só para endereço com KYC; travado em disputa e nos 3 dias antes do deadline; queimado sem pagamento se a negociação for reembolsada (D60) | Vendedor cede o NFT a um investidor |
| **Conta bolsão** | Conta omnibus fiat (banco/Pix) da operação; on-chain só vai o hash da referência | — |
| **Safe multisig** | Carteira-contrato que exige M de N assinaturas; dona dos poderes administrativos e tesouraria | 2 de 3: CTO, CFO e Compliance |
| **Timelock** | Atraso obrigatório entre aprovar e executar uma ação administrativa, visível on-chain | 48 h antes de um upgrade valer |
| **Beacon / BeaconProxy** | Cada escrow é um proxy que pergunta ao Beacon qual código usar; um upgrade no Beacon vale para todos | — |
| **Container (C4)** | Unidade que roda ou guarda dados no modelo C4; não é necessariamente um container Docker | O Safe é um "container" do tipo contrato |
| **Nonce** | Contador de transações de um endereço; cada tx precisa do próximo número, sem buraco nem repetição | Signer da plataforma: tx 41, 42, 43 |
| **Voucher EIP-712** | Autorização assinada off-chain pelo HSM (papel `TERMS_APPROVER`) que a parte apresenta ao criar o escrow; tem domínio, deadline e uso único | Comprador cria o escrow #123 com o voucher emitido pela API |
| **CREATE2** | Criação de contrato com endereço previsível a partir de factory + salt + código | Signer calcula o endereço do escrow #123 sem consultar a rede |
| **SIWE (EIP-4361)** | *Sign-In with Ethereum*: o usuário assina uma mensagem provando que controla um endereço | Vincular a carteira do João ao login dele |
| **FAPI 2.0** | Perfil de segurança OAuth para finanças (base do Open Finance Brasil): tokens curtos e atrelados ao cliente | Token roubado não funciona em outra máquina |
| **DPoP / token atrelado** | Token que só vale junto com uma chave do cliente (DPoP) ou com o certificado mTLS dele | — |
| **Autorização fina** | Decisão que depende do objeto, de atributos, de relações e do contexto, não só do papel | Operadora da agência 0001 só atesta escrows da 0001 até a alçada dela |
| **Alçada** | Limite de valor que uma pessoa aprova sozinha | Até R$ 50.000 um operador; acima, maker-checker |
| **Maker-checker** | Quatro olhos: quem pede (maker) não pode ser quem aprova (checker) | Ana pede a atestação, Bruno aprova |
| **Passkey (WebAuthn)** | Credencial FIDO2 resistente a phishing, num dispositivo (Face ID, YubiKey); aqui assina o hash da ação | Bruno aprova o escrow #123 com a digital |
| **Cadeia de hashes** | Cada evento de auditoria inclui o hash do anterior; alterar um quebra todos os seguintes | — |
| **Âncora Merkle** | Raiz Merkle de um lote de eventos gravada on-chain; prova que o lote existia e não mudou | Raiz do lote das 14h no contrato AuditAnchor |
