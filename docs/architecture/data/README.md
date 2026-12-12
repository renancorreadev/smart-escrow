# Dados do Smart Escrow

> Status: **TO-BE**. Coleções: [`model.dbml`](model.dbml). Mensageria: [`kafka-topics.md`](kafka-topics.md).

## Onde cada dado mora

| Dado | Off-chain | On-chain | Classificação |
| --- | --- | --- | --- |
| Identidade do cliente (nome, CPF, KYC) | sistema de KYC do banco (fora do escopo); aqui só `customer_id` e status | só "tem KYC: sim/não" por endereço | PESSOAL |
| Vínculo cliente ↔ carteira | `wallet_links` | nunca | PESSOAL |
| Termos da negociação | documento em `terms_ref` | só `termsCommitment` (HMAC com sal secreto) | CONFIDENCIAL |
| Evidência de entrega | documento em `evidence_ref` | só `evidenceCommitment` | CONFIDENCIAL |
| Valores e tokens | `escrows`, `escrow_counterparts` | valores das contrapartidas on-chain | PÚBLICO quando on-chain |
| Endereços (partes, árbitro, escrow) | `escrows` | sim | PÚBLICO |
| Estado transacional (nonce, tentativas) | `tx_manager` | nonce da conta | INTERNO |
| Auditoria | `audit` (só-append) | só a raiz Merkle | INTERNO / CONFIDENCIAL |

Regra: o que vai on-chain é **público para todos os participantes**, mesmo numa rede privada. Nenhum dado pessoal
nem hash simples de dado previsível vai on-chain (D43).

## DFD de informação

```mermaid
flowchart LR
  subgraph EXT["Externos"]
    CLI(("Cliente"))
    OPE(("Operador"))
    KYC["Sistema de KYC do banco"]
    BOL["Conta bolsao"]
  end
  subgraph API["escrow-api"]
    P1["Negociacoes e atestacoes"]
  end
  subgraph TXM["tx-manager"]
    P2["Transacoes e nonce"]
  end
  subgraph IDX["event-indexer"]
    P3["Indexacao"]
  end
  subgraph AUD["audit-service"]
    P4["Cadeia de auditoria"]
  end
  subgraph STORES["MongoDB, um banco por servico"]
    S1[("escrow_api")]
    S2[("tx_manager")]
    S3[("event_indexer")]
    S4[("audit")]
  end
  CHAIN{{"Rede EVM: so publico e compromissos"}}
  CLI -->|"termos, carteira SIWE"| P1
  OPE -->|"evidencia, aprovacao com passkey"| P1
  KYC -->|"status de KYC por cliente"| P1
  BOL -->|"movimentacao fiat"| P1
  P1 -->|"negociacao, outbox, inbox"| S1
  P1 -->|"escrow.tx.requested"| P2
  P1 -->|"audit.events"| P4
  P2 -->|"intencoes, tentativas, leases"| S2
  P2 -->|"tx assinada: compromissos, valores, enderecos"| CHAIN
  CHAIN -->|"logs"| P3
  P3 -->|"eventos e checkpoints"| S3
  P3 -->|"escrow.chain.events"| P1
  P4 -->|"eventos encadeados"| S4
  P4 -->|"audit.anchor.requested: raiz Merkle"| P2
```
