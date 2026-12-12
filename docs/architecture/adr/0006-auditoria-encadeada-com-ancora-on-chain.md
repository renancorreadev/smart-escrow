# 0006: Auditoria encadeada por hash, com âncora Merkle on-chain e serviço próprio

- Status: aceito; **complementado** em 2026-12-12: `AuditAnchor` UUPS, com sequência contínua começando em 1 e
  ancoragem liberada durante a pausa (D73, D91, D104)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D28, D38, D39; ameaças T10, T21, T22

## Contexto e problema

Num banco, a trilha de auditoria precisa provar quem fez o quê, inclusive contra administradores internos. Um log
comum, ou uma coleção no MongoDB, pode ser reescrito por quem tem acesso de admin ao banco.

## Drivers da decisão

- Evidência de não adulteração verificável por terceiros.
- Nenhuma ação privilegiada sem registro.
- Quem opera o sistema não é quem registra a auditoria.

## Opções consideradas

1. Só cadeia de hashes no MongoDB.
2. Armazenamento WORM externo (object lock).
3. Cadeia de hashes + raiz Merkle ancorada on-chain periodicamente, num serviço dedicado.

## Decisão

Escolhida a opção 3:

- Os eventos de auditoria são gravados no outbox na mesma transação da ação, e só há registro de sucesso depois do
  commit.
- O **audit-service** consome `audit.events`, encadeia cada evento com o hash do anterior e grava numa base
  separada, com papel só-append.
- Periodicamente, ele calcula a raiz Merkle do lote e pede uma tx de ancoragem pelo papel `AUDIT_ANCHOR`, que tem
  endereço próprio. O `AuditVerifier` recalcula a cadeia e a compara com as raízes on-chain.

## Consequências

- Boas: alterar um evento quebra a cadeia e diverge da âncora; a prova é independente do banco; só o audit-service
  tem credencial de escrita na auditoria.
- Ruins / riscos aceitos: há uma janela entre âncoras em que a adulteração só é detectada na próxima verificação;
  uma tx periódica a mais; mais um deployable.
- Impacto em diagramas, testes e operação: invariantes I-O7 e I-O8; teste de rollback sem evento de sucesso e de
  adulteração detectada; alerta de âncora atrasada.

## Links

Views `C2-Seguranca` e `C3-AuditService` em `../c4/workspace.dsl`, contrato `AuditAnchor` na view `C2-OnChain`,
ADR 0004.
