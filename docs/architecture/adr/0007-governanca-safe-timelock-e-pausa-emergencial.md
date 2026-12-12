# 0007: Governança por Safe + Timelock, com pausa e revogação emergenciais

- Status: aceito; **parcialmente substituído pelo ADR 0011** em 2026-12-12: o Safe **não** é mais tesouraria
  on-chain (D91); pausa global num flag da factory (D68); bootstrap no deploy (D96); só o Safe executa operações do
  Timelock (D97); o Safe administra os papéis operacionais com `grantDelay` de 48 h (D101). O restante continua
  valendo
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D8, D9, D17, D22, D41, D45, D47; ameaças T16, T30

## Contexto e problema

Alguém precisa poder fazer upgrade dos contratos, mudar a taxa, manter a allowlist de tokens e conceder papéis. Se
esse poder ficar com uma chave só, por exemplo a do HSM do backend, quem invadir o backend troca o código e leva os
fundos de todas as negociações. Por outro lado, se tudo passar por um timelock de 48 h, revogar uma chave vazada
também leva 48 h.

## Drivers da decisão

- Nenhuma pessoa ou serviço, sozinho, altera as regras.
- Mudanças visíveis antes de valer.
- Contenção rápida de incidente.
- A pausa nunca pode servir para mover fundos.

## Opções consideradas

1. Admin por uma chave do HSM do backend.
2. Safe multisig + timelock para tudo.
3. Safe multisig + timelock, com pausa e revogação de papel imediatas pelo Safe.

## Decisão

Escolhida a opção 3:

- Safe multisig (2 de 3 no laboratório, implantado no Anvil) como proposer do `TimelockController` e tesouraria.
- O Timelock (48 h) é admin do `AccessManager`, dono do Beacon e do upgrade UUPS da factory, do NFT e do
  IdentityRegistry. Taxa (com teto fixo `MAX_FEE_BPS`) e allowlist de tokens também passam por ele.
- O Safe pode, **sem atraso**, pausar o sistema e revogar um papel. Despausar, conceder papel e fazer upgrade
  continuam com o timelock.
- Mudanças de código no signer, nos contratos e nas políticas exigem duas aprovações e CODEOWNERS.

## Consequências

- Boas: comprometer uma pessoa não basta; chave vazada contida em minutos; qualquer upgrade fica público on-chain
  por 48 h antes de valer.
- Ruins / riscos aceitos: o Safe pode pausar sem aviso (só para parar, nunca para mover fundos); upgrade urgente
  leva 48 h; dois de três signatários comprometidos ainda conseguem agendar um upgrade malicioso (mitigado por
  monitor de operações agendadas).
- Impacto em diagramas, testes e operação: invariantes I-C3, I-C12 e I-C13 (reembolso continua liberado durante a
  pausa, D55); teste de pausa sem timelock; alerta de
  operação agendada; runbook de incidente de chave.

## Links

View `C2-OnChain` em `../c4/workspace.dsl`, `../security/threat-model.md` (T16, T30), ADR 0002 e ADR 0003.
