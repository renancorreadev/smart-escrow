# services/

Microserviços do backend (Java 21, Spring Boot 4, Web3j; ADR 0012), um por pasta. Cada um vai ser um repositório
próprio `smart-escrow-<x>`, ligado aqui por submódulo, com esteira e proteção próprias (D141, ADR 0021). Hoje
cada pasta só tem um `.gitkeep`, para mostrar a estrutura.

| Pasta | Repositório | Responsabilidade (C2/C3) |
| --- | --- | --- |
| `escrow-api/` | `smart-escrow-escrow-api` | REST com FAPI 2.0, autorização fina, alçadas e maker-checker, vouchers, conciliação e payout por Pix |
| `tx-manager/` | `smart-escrow-tx-manager` | intenções de transação, nonce com lease e fencing, simulação, assinatura pelo signer, envio e reconciliação |
| `event-indexer/` | `smart-escrow-event-indexer` | eventos dos contratos com checkpoint, reorg e validação do emissor por CREATE2 |
| `audit-service/` | `smart-escrow-audit-service` | cadeia de auditoria por hash e âncora Merkle on-chain |
| `signer-service/` | `smart-escrow-signer-service` | assinatura no HSM (SunPKCS11, D128), com a política de cada papel; nasce da `poc/hsm-secp256k1` |
| `oracle-<x>/` | `smart-escrow-oracle-<x>` | oráculo: processo que leva dados de fora para a chain. Nenhum foi desenhado (D146) |

**Oráculos.** Um oráculo é um processo off-chain, com chave e assinatura, como o tx-manager. Por isso fica aqui,
e não em `blockchain/` (D146). Antes de criar um, ele passa pelo mesmo caminho do resto do sistema:
- decisão numerada e ADR;
- threat model (fonte do dado, assinatura, frescor, manipulação);
- LLD da função on-chain que o consome.

No desenho atual, o que vem de fora chega assinado por quem é a fonte (prova de conciliação do banco, D114), e não
por oráculo genérico.

## Como uma pasta vira serviço

1. Crie o repositório `smart-escrow-<x>`, com o mesmo modelo do `smart-escrow-contracts`:
   - `.github/workflows/ci.yml` chamando os workflows reutilizáveis fixados por SHA;
   - CODEOWNERS, `branch-protection.json` e `.gitleaks.toml`.
2. Aqui, troque a pasta pelo submódulo: `git rm -r services/<x>`, depois
   `git submodule add https://github.com/renancorreadev/smart-escrow-<x>.git services/<x>`.
3. Inclua o serviço na integração do CI deste repositório e, quando houver, no `stack/` do laboratório.

Os serviços recebem o ABI e os endereços dos contratos por pacote versionado, e nunca pelo código de
`blockchain/contracts` (ADR 0022).
