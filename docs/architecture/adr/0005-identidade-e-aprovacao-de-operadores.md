# 0005: IdP só autentica; autorização, alçada e passkeys ficam na aplicação

- Status: aceito; **complementado** em 2026-12-12: o SIWE vincula a smart account da parte, verificada por ERC-1271
  (ADR 0010); a recuperação de conta usa o mesmo maker-checker com passkey (D109)
- Data: 2026-12-11
- Decisores: Renan Correa
- Requisitos/drivers: D32, D33, D34, D35, D36, D37; OWASP API Top 10 2023 (API1, API2, API3, API5); ameaças T01–T07,
  T09–T11

## Contexto e problema

Em 2026 saíram vários CVEs de escalada de privilégio no Keycloak (CVE-2026-9797, -17526, -94215, -18571, -15572),
todos no plano de administração: papéis parciais que viram admin do realm. Se o IdP decidir o que cada pessoa pode
fazer, quem domina o IdP pode atestar contrapartidas falsas.

## Drivers da decisão

- Um IdP comprometido não pode mover dinheiro.
- Perfil de segurança de mercado financeiro (FAPI 2.0).
- Segregação de funções para ações de operador.
- Operação simples no dia a dia.

## Opções consideradas

1. Keycloak com autorização por papéis no token e MFA do próprio IdP.
2. Ory (Hydra + Kratos).
3. Keycloak endurecido apenas para autenticação, com autorização, alçada e passkeys na aplicação.

## Decisão

Escolhida a opção 3:

- **Keycloak endurecido:** admin fora da rede da aplicação, realm master sem uso, sem Dynamic Client Registration,
  sem impersonation e sem admin delegado (FGAP), com patch dentro de prazo.
- **Realms separados** para clientes e funcionários.
- **FAPI 2.0:** token curto e atrelado ao cliente (DPoP ou mTLS), mais SIWE para vincular carteira.
- **Autorização fina na aplicação**, em políticas Java versionadas e testadas: por objeto, agência, alçada, conflito
  de interesse e estado on-chain.
- **Alçada:** até R$ 50.000, um operador com passkey; acima, maker-checker.
- **Passkeys WebAuthn cadastradas e validadas pela aplicação**, assinando o hash exato da ação.

## Consequências

- Boas: um IdP comprometido não forja aprovação; trocar o IdP é configuração (só OIDC/JWT padrão); duas pessoas onde
  o prejuízo é grande.
- Ruins / riscos aceitos: abaixo da alçada, um insider atesta sozinho (mitigado por auditoria ancorada e revisão por
  amostragem); construir o cadastro e a revogação de passkeys; mudar permissão exige deploy.
- Impacto em diagramas, testes e operação: teste de acesso cruzado (BOLA), token sem DPoP, maker = checker e
  alteração de alçada sem checker; runbook de patch do Keycloak.

## Links

Views `C2-Seguranca` e `C3-EscrowApi-Seguranca` em `../c4/workspace.dsl`, `../uml/state/atestacao.mmd`,
`../uml/sequence/02-atestacao-com-alcada.mmd`, ADR 0003.
