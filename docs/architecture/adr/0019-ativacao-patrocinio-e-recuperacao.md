# 0019: Ativação pausada, patrocínio de 5 minutos com teto diário e controles de recuperação

- Status: aceito
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D118, D119, D120; ameaças T41, T42, T49; invariante I-O18
- Substitui parcialmente: ADR 0011 (D103) e ADR 0010 (D112)

## Contexto e problema

A revisão externa apontou três janelas de risco:

- **Ativação:** a D103 aceitava concessão imediata de papéis logo depois do deploy.
- **Patrocínio:** a assinatura de patrocínio valia 30 minutos, e uma operação que reverte ainda gasta o gás do
  paymaster.
- **Recuperação:** a recuperação de conta não tinha aviso forte nem bloqueio, e o modelo de confiança não dizia que
  o banco controla a recuperação.

## Drivers da decisão

- Nenhum período em produção com governança mais fraca do que a desenhada.
- Perda máxima de gás limitada on-chain.
- O dono da conta percebe a recuperação e o atacante não aproveita a janela.

## Opções consideradas

- Ativação: manter a D103 com runbook, ou nascer pausada.
- Validade do patrocínio: 2, 5 ou 30 minutos.
- Recuperação: limite por período, aviso em vários canais, bloqueio durante a recuperação e declaração no modelo de
  confiança.

## Decisão

- **D118:** a factory nasce pausada. O unpause só é agendado depois que o script de verificação on-chain passar:
  `grantDelay`, papéis, admin de cada alvo e deployer sem poder.
- **D119:** o patrocínio vale 5 minutos e é renovado pelo app. O depósito no `EntryPoint` fica pequeno e é
  recarregado uma vez por dia, o que limita a perda diária.
- **D120:**
  - aviso em dois ou mais canais quando a recuperação começa;
  - durante a recuperação, nenhum patrocínio nem voucher para a conta;
  - o modelo de confiança diz que o uso é não custodial e a recuperação é controlada pelo banco;
  - o limite de recuperações por período **não** foi adotado.

## Consequências

- Boas: não existe janela de concessão imediata em produção; a perda por chave de patrocínio vazada fica limitada a
  um dia de depósito; a conta em recuperação não opera.
- Ruins / riscos aceitos:
  - o go-live espera o script e as 48 h do unpause;
  - recarga diária do depósito a operar;
  - sem limite por período, uma recuperação em massa é barrada só pelo maker-checker do `RECOVERY_GUARDIAN`.
- Impacto em diagramas, testes e operação:
  - `test_Deploy_FactoryStartsPaused` e o script de verificação;
  - política do signer (validade, recuperação pendente);
  - runbook de recarga;
  - I-O18.

## Links

ADR 0010, ADR 0011, `../security/threat-model.md` (T41, T42, T49).
