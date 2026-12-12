# 0011: Refinamentos de governança decididos no LLD

- Status: aceito; **parcialmente substituído pelo 0019**: a factory nasce pausada e só despausa depois da
  verificação on-chain (D118 substitui a D103)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D68, D91, D96, D97, D101, D103; ameaças T16, T30, T48, T49
- Substitui parcialmente: ADR 0007 (o Safe deixa de ser tesouraria on-chain; detalha pausa, executor e
  administração de papéis)

## Contexto e problema

O ADR 0007 definiu o modelo de governança (Safe + Timelock, pausa e revogação imediatas). Ao desenhar os contratos
no nível de função, cinco pontos se mostraram incompletos ou inviáveis como estavam:

1. Com um contrato por negociação, um `Pausable` em cada `Escrow` exigiria uma tx de pausa por negociação.
2. A configuração inicial dos papéis precisava de alguém com poder de admin no deploy.
3. Não estava definido quem executa uma operação madura do Timelock.
4. No `AccessManager`, quem administra um papel concede e revoga: não dava para o Safe revogar na hora sem também
   conceder na hora.
5. Com o pagamento em BRL (ADR 0009), a taxa não sai mais on-chain para uma tesouraria.

## Drivers da decisão

- Uma tx pausa o sistema inteiro.
- Nenhuma conta comum tem poder de admin em momento algum.
- Revogar é imediato; conceder, não.
- O momento de uma operação de governança não fica nas mãos de terceiros.

## Decisão

- **Pausa global (D68):** um flag na `EscrowFactory`, consultado por `Escrow`, `ReceivableNFT` e `IdentityRegistry`.
  O tempo pausado é acumulado e descontado dos prazos de arbitragem (D94).
- **Bootstrap (D96):** o `AccessManager` nasce com um contrato `DeploymentBootstrap` como admin. No constructor, numa
  única tx, ele registra as funções, concede os papéis, entrega o admin ao Timelock e renuncia.
- **Executor (D97):** só o Safe executa operações maduras do Timelock.
- **Administração dos papéis operacionais (D101):** o Safe administra os papéis operacionais com `grantDelay` de 48 h.
  Revogação imediata; concessão efetiva só 48 h depois. O Timelock mantém o `ADMIN_ROLE`.
- **Janela inicial (D103):** se a versão fixada do `AccessManager` aplicar o `minSetback` às mudanças de `grantDelay`,
  a janela inicial é aceita, documentada no runbook e monitorada pelo SOC.
- **Sem tesouraria on-chain (D91):** a taxa é queimada com o BRL e lançada pelo banco. Isto **substitui** o trecho do
  ADR 0007 que trata o Safe como tesouraria.

## Consequências

- Boas: pausa com uma tx; nenhum admin humano ou de conta comum no deploy; a D41 é cumprida com o mecanismo nativo
  do `AccessManager`.
- Ruins / riscos aceitos: toda função pausável faz uma leitura externa a mais (~4.700 gás); o Safe age duas vezes em
  cada operação de governança (agendar e executar); possível janela inicial de concessão imediata (T49).
- Impacto em diagramas, testes e operação: fluxos [`docs/lld/flows/deploy/`](https://github.com/renancorreadev/smart-escrow-contracts/tree/main/docs/lld/flows/deploy/) e [`docs/lld/flows/governance/`](https://github.com/renancorreadev/smart-escrow-contracts/tree/main/docs/lld/flows/governance/); testes
  `test_Deploy_BootstrapRenounced`, `test_GrantedRole_InactiveUntilDelay`, `test_RevokeRole_Immediate`,
  `test_Unpause_AccumulatesPausedTime`.

## Links

[`docs/lld/flows/deploy/deploy.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/deploy/deploy.md), [`docs/lld/flows/governance/pause-unpause.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/governance/pause-unpause.md),
[`docs/lld/flows/governance/upgrade.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/governance/upgrade.md), [`docs/lld/catalogs/access-control.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/catalogs/access-control.md), ADR 0007.
