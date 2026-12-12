# 0008: Regras do ciclo de vida da negociação

- Status: aceito; **complementado** em 2026-12-12: o prazo de arbitragem desconta o tempo pausado (D94); árbitro
  revogado é substituído via Timelock sem reiniciar o prazo (D71); em `PaymentHeld` a entrega vai ao comprador (D98);
  a devolução da entrega no reembolso é *pull*, sempre ao próprio vendedor (D99, D105); o recebível é condicionado à
  entrega e trava 3 dias antes do prazo (D60)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D14, D15, D44, D51, D52, D53, D54, D55; ameaças T16, T28, T29

## Contexto e problema

A máquina de estados da negociação precisa de regras claras para prazo, liquidação, disputa e pausa. Regras
ambíguas criam corridas (`settle` × `refund` perto do prazo), fundos presos (árbitro omisso, plataforma fora do ar)
ou desfechos injustos (reembolsar uma troca que as duas partes já cumpriram).

## Drivers da decisão

- Fundos nunca ficam presos.
- Nunca se desfaz uma negociação cumprida.
- A liquidação não depende só da plataforma.
- Nenhuma negociação sem a concordância do vendedor.

## Opções consideradas

Para cada regra foram avaliadas alternativas: prazo total × prazo para cumprir; voucher direto × aceite antes;
`settle` só pelo `SETTLER` × também pelas partes; árbitro sem prazo × nova nomeação pela governança × reembolso após
o prazo; pausa total × pausa que libera reembolso.

## Decisão

- **Aceite antes do voucher (D52):** `PROPOSED` → `ACCEPTED` pelo vendedor → voucher.
- **O deadline é o prazo para cumprir (D51):** `refund` só em `Active` depois do deadline; em `Ready`, só `settle`, a
  qualquer momento.
- **Quem liquida (D53):** `SETTLER`, comprador, vendedor ou detentor do NFT.
- **Arbitragem com prazo (D54):** 24 dias a partir da abertura da disputa. O árbitro só decide dentro do prazo;
  vencido, qualquer conta chama `refund`.
- **A pausa não prende dinheiro (D55):** `refund` continua liberado com o sistema pausado; `deposit`, `attest`,
  `settle` e `openDispute` ficam bloqueados.
- **Detentor sem KYC (D44):** o `settle` entrega a contrapartida do comprador e retém o pagamento (`PaymentHeld`) até
  o KYC ser regularizado.

## Consequências

- Boas: não há corrida entre `settle` e `refund` (os estados são exclusivos); a plataforma fora do ar não trava a
  liquidação; nenhuma disputa dura mais que 24 dias.
- Ruins / riscos aceitos: um árbitro omisso favorece o reembolso; partes que liquidam sozinhas pagam o gás; se houver
  bug no `refund`, a pausa não o detém (mitigado por auditoria e testes de invariante).
- Impacto em diagramas, testes e operação: invariantes I-C4 a I-C6 e I-C13; testes nos dois lados do deadline e do
  prazo de arbitragem; alerta de disputas perto de 24 dias.

## Links

`../uml/state/negociacao-on-chain.mmd`, `../uml/state/negociacao-off-chain.mmd`,
`../uml/sequence/04-deposito-e-liquidacao.mmd`, `../uml/sequence/05-disputa-e-reembolso.mmd`, ADR 0007.
