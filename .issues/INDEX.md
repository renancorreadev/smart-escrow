# Entregas

> Gerado por `scripts/issues/issues.py index`: não edite à mão. A fonte são os arquivos de cada pasta; o
> GitHub é sincronizado a partir deles (D154–D157, `.issues/README.md`).

## renancorreadev/smart-escrow

Nenhuma issue ainda.

## renancorreadev/smart-escrow-contracts

Épico: [#14](https://github.com/renancorreadev/smart-escrow-contracts/issues/14) [ROADMAP] - Implementação dos contratos

**Progresso:** 1 de 12 entregas feitas.

### M1 Fundação (1/3)

| Issue | Título | Status | ADRs | Depende de | PR |
| --- | --- | --- | --- | --- | --- |
| [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) | [[ADR-0022] - Base compartilhada (tipos, erros, eventos, papéis, interfaces)](smart-escrow-contracts/m1-fundacao/0002-base-compartilhada.md) | ✅ feita | [0022](../docs/architecture/adr/0022-distribuicao-de-abi.md), [0001](../docs/architecture/adr/0001-nao-custodial-com-voucher-eip712.md), [0002](../docs/architecture/adr/0002-escrow-por-beaconproxy-com-create2.md), [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md), [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md), [0011](../docs/architecture/adr/0011-governanca-refinada-no-lld.md) | — | [PR](https://github.com/renancorreadev/smart-escrow-contracts/pull/16) |
| [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3) | [[ADR-0001] - IdentityRegistry](smart-escrow-contracts/m1-fundacao/0003-identity-registry.md) | 🟡 em andamento | [0001](../docs/architecture/adr/0001-nao-custodial-com-voucher-eip712.md), [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md), [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md), [0011](../docs/architecture/adr/0011-governanca-refinada-no-lld.md) | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) | [PR](https://github.com/renancorreadev/smart-escrow-contracts/pull/18) |
| [#4](https://github.com/renancorreadev/smart-escrow-contracts/issues/4) | [[ADR-0006] - AuditAnchor](smart-escrow-contracts/m1-fundacao/0004-audit-anchor.md) | ⬜ a fazer | [0006](../docs/architecture/adr/0006-auditoria-encadeada-com-ancora-on-chain.md), [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md) | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) | — |

### M2 Ativos (0/2)

| Issue | Título | Status | ADRs | Depende de | PR |
| --- | --- | --- | --- | --- | --- |
| [#5](https://github.com/renancorreadev/smart-escrow-contracts/issues/5) | [[ADR-0009] - BrlToken](smart-escrow-contracts/m2-ativos/0005-brl-token.md) | ⬜ a fazer | [0009](../docs/architecture/adr/0009-token-de-recibo-brl.md), [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md) | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) | — |
| [#6](https://github.com/renancorreadev/smart-escrow-contracts/issues/6) | [[ADR-0008] - ReceivableNFT](smart-escrow-contracts/m2-ativos/0006-receivable-nft.md) | ⬜ a fazer | [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md), [0009](../docs/architecture/adr/0009-token-de-recibo-brl.md), [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md) | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2), [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3) | — |

### M3 Núcleo (0/5)

| Issue | Título | Status | ADRs | Depende de | PR |
| --- | --- | --- | --- | --- | --- |
| [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) | [[ADR-0002] - EscrowFactory](smart-escrow-contracts/m3-nucleo/0007-escrow-factory.md) | ⬜ a fazer | [0002](../docs/architecture/adr/0002-escrow-por-beaconproxy-com-create2.md), [0001](../docs/architecture/adr/0001-nao-custodial-com-voucher-eip712.md), [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md), [0011](../docs/architecture/adr/0011-governanca-refinada-no-lld.md), [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md), [0018](../docs/architecture/adr/0018-beacon-versionado-por-grupo.md), [0019](../docs/architecture/adr/0019-ativacao-patrocinio-e-recuperacao.md) | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2), [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3), [#5](https://github.com/renancorreadev/smart-escrow-contracts/issues/5), [#6](https://github.com/renancorreadev/smart-escrow-contracts/issues/6) | — |
| [#8](https://github.com/renancorreadev/smart-escrow-contracts/issues/8) | [[ADR-0009] - Escrow: inicialização e fluxos de valor](smart-escrow-contracts/m3-nucleo/0008-escrow-fluxos-de-valor.md) | ⬜ a fazer | [0009](../docs/architecture/adr/0009-token-de-recibo-brl.md), [0002](../docs/architecture/adr/0002-escrow-por-beaconproxy-com-create2.md), [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md), [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md) | [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) | — |
| [#9](https://github.com/renancorreadev/smart-escrow-contracts/issues/9) | [[ADR-0008] - Escrow: disputa, reversão e reembolso](smart-escrow-contracts/m3-nucleo/0009-escrow-disputa-e-reembolso.md) | ⬜ a fazer | [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md), [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md), [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md) | [#8](https://github.com/renancorreadev/smart-escrow-contracts/issues/8) | — |
| [#10](https://github.com/renancorreadev/smart-escrow-contracts/issues/10) | [[ADR-0008] - Invariantes do núcleo com handler](smart-escrow-contracts/m3-nucleo/0010-invariantes-do-nucleo.md) | ⬜ a fazer | [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md), [0009](../docs/architecture/adr/0009-token-de-recibo-brl.md), [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md), [0018](../docs/architecture/adr/0018-beacon-versionado-por-grupo.md) | [#9](https://github.com/renancorreadev/smart-escrow-contracts/issues/9) | — |
| [#11](https://github.com/renancorreadev/smart-escrow-contracts/issues/11) | [[ADR-0017] - Auditoria independente do núcleo (M1–M3)](smart-escrow-contracts/m3-nucleo/0011-auditoria-do-nucleo.md) | ⬜ a fazer | [0017](../docs/architecture/adr/0017-devsecops-e-ci-cd.md) | [#10](https://github.com/renancorreadev/smart-escrow-contracts/issues/10) | — |

### M4 Deploy dev (0/1)

| Issue | Título | Status | ADRs | Depende de | PR |
| --- | --- | --- | --- | --- | --- |
| [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) | [[ADR-0007] - Deploy no Besu dev (bootstrap e script)](smart-escrow-contracts/m4-deploy-dev/0012-deploy-besu-dev.md) | ⬜ a fazer | [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md), [0011](../docs/architecture/adr/0011-governanca-refinada-no-lld.md), [0019](../docs/architecture/adr/0019-ativacao-patrocinio-e-recuperacao.md), [0022](../docs/architecture/adr/0022-distribuicao-de-abi.md), [0023](../docs/architecture/adr/0023-gitflow-e-ambientes.md) | [#11](https://github.com/renancorreadev/smart-escrow-contracts/issues/11) | — |

### M5 Gás e contas (0/1)

| Issue | Título | Status | ADRs | Depende de | PR |
| --- | --- | --- | --- | --- | --- |
| [#13](https://github.com/renancorreadev/smart-escrow-contracts/issues/13) | [[ADR-0010] - EscrowPaymaster e smart accounts](smart-escrow-contracts/m5-gas-e-contas/0013-paymaster-e-smart-accounts.md) | ⬜ a fazer | [0010](../docs/architecture/adr/0010-smart-accounts-e-paymaster.md), [0019](../docs/architecture/adr/0019-ativacao-patrocinio-e-recuperacao.md) | [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) | — |

## Por ADR

| ADR | Decisão | Issues |
| --- | --- | --- |
| [0001](../docs/architecture/adr/0001-nao-custodial-com-voucher-eip712.md) | Modelo não custodial com criação por voucher EIP-712 | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) ✅ · [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3) 🟡 · [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ |
| [0002](../docs/architecture/adr/0002-escrow-por-beaconproxy-com-create2.md) | Um contrato por negociação, criado como BeaconProxy por CREATE2 | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) ✅ · [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ · [#8](https://github.com/renancorreadev/smart-escrow-contracts/issues/8) ⬜ |
| [0006](../docs/architecture/adr/0006-auditoria-encadeada-com-ancora-on-chain.md) | Auditoria encadeada por hash, com âncora Merkle on-chain e serviço próprio | [#4](https://github.com/renancorreadev/smart-escrow-contracts/issues/4) ⬜ |
| [0007](../docs/architecture/adr/0007-governanca-safe-timelock-e-pausa-emergencial.md) | Governança por Safe + Timelock, com pausa e revogação emergenciais | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) ✅ · [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3) 🟡 · [#4](https://github.com/renancorreadev/smart-escrow-contracts/issues/4) ⬜ · [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ · [#9](https://github.com/renancorreadev/smart-escrow-contracts/issues/9) ⬜ · [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) ⬜ |
| [0008](../docs/architecture/adr/0008-regras-do-ciclo-de-vida-da-negociacao.md) | Regras do ciclo de vida da negociação | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) ✅ · [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3) 🟡 · [#6](https://github.com/renancorreadev/smart-escrow-contracts/issues/6) ⬜ · [#8](https://github.com/renancorreadev/smart-escrow-contracts/issues/8) ⬜ · [#9](https://github.com/renancorreadev/smart-escrow-contracts/issues/9) ⬜ · [#10](https://github.com/renancorreadev/smart-escrow-contracts/issues/10) ⬜ |
| [0009](../docs/architecture/adr/0009-token-de-recibo-brl.md) | Pagamento por Pix com token de recibo BRL restrito | [#5](https://github.com/renancorreadev/smart-escrow-contracts/issues/5) ⬜ · [#6](https://github.com/renancorreadev/smart-escrow-contracts/issues/6) ⬜ · [#8](https://github.com/renancorreadev/smart-escrow-contracts/issues/8) ⬜ · [#10](https://github.com/renancorreadev/smart-escrow-contracts/issues/10) ⬜ |
| [0010](../docs/architecture/adr/0010-smart-accounts-e-paymaster.md) | Smart accounts com passkey e gás patrocinado por paymaster | [#13](https://github.com/renancorreadev/smart-escrow-contracts/issues/13) ⬜ |
| [0011](../docs/architecture/adr/0011-governanca-refinada-no-lld.md) | Refinamentos de governança decididos no LLD | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) ✅ · [#3](https://github.com/renancorreadev/smart-escrow-contracts/issues/3) 🟡 · [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ · [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) ⬜ |
| [0016](../docs/architecture/adr/0016-integridade-financeira-do-brl.md) | Integridade financeira do BRL: carência contra MED, prova de conciliação com domínio, lastro diário e fencing | [#5](https://github.com/renancorreadev/smart-escrow-contracts/issues/5) ⬜ · [#6](https://github.com/renancorreadev/smart-escrow-contracts/issues/6) ⬜ · [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ · [#8](https://github.com/renancorreadev/smart-escrow-contracts/issues/8) ⬜ · [#9](https://github.com/renancorreadev/smart-escrow-contracts/issues/9) ⬜ · [#10](https://github.com/renancorreadev/smart-escrow-contracts/issues/10) ⬜ |
| [0017](../docs/architecture/adr/0017-devsecops-e-ci-cd.md) | DevSecOps desde o primeiro commit, com CI/CD no GitHub Actions | [#11](https://github.com/renancorreadev/smart-escrow-contracts/issues/11) ⬜ |
| [0018](../docs/architecture/adr/0018-beacon-versionado-por-grupo.md) | Beacon versionado por grupo de negociações | [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ · [#10](https://github.com/renancorreadev/smart-escrow-contracts/issues/10) ⬜ |
| [0019](../docs/architecture/adr/0019-ativacao-patrocinio-e-recuperacao.md) | Ativação pausada, patrocínio de 5 minutos com teto diário e controles de recuperação | [#7](https://github.com/renancorreadev/smart-escrow-contracts/issues/7) ⬜ · [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) ⬜ · [#13](https://github.com/renancorreadev/smart-escrow-contracts/issues/13) ⬜ |
| [0022](../docs/architecture/adr/0022-distribuicao-de-abi.md) | ABI e endereços como artefatos versionados publicados pela esteira dos contratos | [#2](https://github.com/renancorreadev/smart-escrow-contracts/issues/2) ✅ · [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) ⬜ |
| [0023](../docs/architecture/adr/0023-gitflow-e-ambientes.md) | Trunk-based com promoção de artefatos entre dev, homolog e prod | [#12](https://github.com/renancorreadev/smart-escrow-contracts/issues/12) ⬜ |
