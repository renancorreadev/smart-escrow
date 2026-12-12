# ADRs do Smart Escrow

Formato MADR. Status possíveis: proposto, aceito, substituído por NNNN, rejeitado. Para mudar uma decisão aceita,
crie um ADR novo que a substitua; não reescreva o antigo.

| ADR | Decisão | Status | Decisões do README |
| --- | --- | --- | --- |
| [0001](0001-nao-custodial-com-voucher-eip712.md) | Modelo não custodial com criação por voucher EIP-712 | aceito | D2, D24, D43, D46 |
| [0002](0002-escrow-por-beaconproxy-com-create2.md) | Um contrato por negociação, BeaconProxy por CREATE2 | aceito | D8, D20, D21, D23, D25 |
| [0003](0003-signer-proprio-com-hsm-e-prova-de-aprovacao.md) | Signer próprio com HSM, chave por papel e prova de aprovação | aceito | D4, D39, D40, D48, D49, D50 |
| [0004](0004-escritor-unico-de-nonce.md) | Escritor único de nonce por signer, com outbox e idempotência | aceito | D10, D11, D18, D19, D38 |
| [0005](0005-identidade-e-aprovacao-de-operadores.md) | IdP só autentica; autorização, alçada e passkeys na aplicação | aceito | D32–D37 |
| [0006](0006-auditoria-encadeada-com-ancora-on-chain.md) | Auditoria encadeada com âncora Merkle on-chain | aceito | D28, D38 |
| [0007](0007-governanca-safe-timelock-e-pausa-emergencial.md) | Safe + Timelock, com pausa e revogação emergenciais | aceito | D8, D41, D45, D47 |
| [0008](0008-regras-do-ciclo-de-vida-da-negociacao.md) | Regras do ciclo de vida da negociação | aceito | D44, D51–D55 |

Candidatos a ADR ainda não escritos: stack (Java 21 + Spring Boot 4 + Web3j), observabilidade, Vault e supply chain.
