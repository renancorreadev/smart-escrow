# ADRs do Smart Escrow

Formato MADR. Status possíveis: proposto, aceito, complementado, parcialmente substituído, substituído por NNNN,
rejeitado. Para mudar uma decisão aceita, crie um ADR novo que a substitua; não reescreva o antigo. Um ADR antigo
recebe só a linha de status apontando o que o complementa ou substitui.

| ADR | Decisão | Status | Decisões do README |
| --- | --- | --- | --- |
| [0001](0001-nao-custodial-com-voucher-eip712.md) | Modelo não custodial com criação por voucher EIP-712 | aceito; complementado por 0009 e 0010 | D2, D24, D43, D46 |
| [0002](0002-escrow-por-beaconproxy-com-create2.md) | Um contrato por negociação, BeaconProxy por CREATE2 | aceito; complementado por 0018 | D8, D20, D21, D23, D25 |
| [0003](0003-signer-proprio-com-hsm-e-prova-de-aprovacao.md) | Signer próprio com HSM, chave por papel e prova de aprovação | aceito; complementado por 0009 e 0010 | D4, D39, D40, D48, D49, D50 |
| [0004](0004-escritor-unico-de-nonce.md) | Escritor único de nonce por signer, com outbox e idempotência | aceito; complementado por 0016 (fencing) | D10, D11, D18, D19, D38 |
| [0005](0005-identidade-e-aprovacao-de-operadores.md) | IdP só autentica; autorização, alçada e passkeys na aplicação | aceito; complementado por 0010 | D32–D37 |
| [0006](0006-auditoria-encadeada-com-ancora-on-chain.md) | Auditoria encadeada com âncora Merkle on-chain | aceito; complementado | D28, D38 |
| [0007](0007-governanca-safe-timelock-e-pausa-emergencial.md) | Safe + Timelock, com pausa e revogação emergenciais | aceito; **parcialmente substituído por 0011** | D8, D41, D45, D47 |
| [0008](0008-regras-do-ciclo-de-vida-da-negociacao.md) | Regras do ciclo de vida da negociação | aceito; complementado | D44, D51–D55 |
| [0009](0009-token-de-recibo-brl.md) | Pagamento por Pix com token de recibo BRL restrito | aceito; complementado por 0016 | D75–D83, D85, D86, D90, D91 |
| [0010](0010-smart-accounts-e-paymaster.md) | Smart accounts com passkey e gás patrocinado por paymaster | aceito (substitui D16); D112 substituída por 0019 | D84, D87–D89, D107–D112 |
| [0011](0011-governanca-refinada-no-lld.md) | Refinamentos de governança decididos no LLD | aceito; D103 substituída por 0019 | D68, D91, D96, D97, D101, D103 |
| [0012](0012-stack-do-backend.md) | Stack do backend: Java 21, Spring Boot 4, Web3j, MongoDB e Kafka | aceito | D1, D10, D18, D19, D31, D38 |
| [0013](0013-observabilidade.md) | Observabilidade com OpenTelemetry, Prometheus, Loki, Tempo e Grafana | aceito | D29 |
| [0014](0014-segredos-e-vault.md) | Vault com credenciais dinâmicas do MongoDB; chaves de blockchain só no HSM | aceito; complementado por 0017 (prazos de R1, R2, R4) | D4, D27 |
| [0015](0015-supply-chain.md) | Controle da cadeia de suprimento de software | aceito; **parcialmente substituído por 0017** (R3 fechado) | D30, D45 |
| [0016](0016-integridade-financeira-do-brl.md) | Integridade financeira do BRL: carência contra MED, prova tipada, lastro diário, fencing | aceito; P27 fechada (D133, D135) | D113–D117, D133, D135 |
| [0017](0017-devsecops-e-ci-cd.md) | DevSecOps desde o primeiro commit, CI/CD no GitHub Actions | aceito | D121 |
| [0018](0018-beacon-versionado-por-grupo.md) | Beacon versionado por grupo de negociações | aceito; LLD desenhado, PROPs em aprovação | D122 |
| [0019](0019-ativacao-patrocinio-e-recuperacao.md) | Ativação pausada, patrocínio de 5 min com teto diário, controles de recuperação | aceito | D118–D120 |
| [0020](0020-laboratorio-de-infraestrutura.md) | Laboratório com mTLS em tudo, Vault por certificado e signer via SunPKCS11 | aceito | D123–D131 |
| [0021](0021-meta-repo-com-submodulos.md) | Meta-repo com submódulos e esteiras reutilizáveis | aceito | D140–D142 |
| [0022](0022-distribuicao-de-abi.md) | ABI e endereços como artefatos versionados | aceito; implementação com o primeiro contrato | D143 |
| [0023](0023-gitflow-e-ambientes.md) | Trunk-based com promoção de artefatos entre dev, homolog e prod | aceito; só dev ativo; P35 (GitHub App do release-please) | D147–D153 |

Não há candidatos a ADR pendentes. Os riscos R1, R2 e R4 têm prazo no ADR 0017; R5 está no ADR 0016.
