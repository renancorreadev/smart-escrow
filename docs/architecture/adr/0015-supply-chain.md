# 0015: Controle da cadeia de suprimento de software

- Status: aceito; **parcialmente substituído pelo 0017** (varredura de segredos, SAST e assinatura de imagem entram
  no primeiro commit; R3 fechado)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D30, D45; risco residual R3; ameaças T34, T35, T46

## Contexto e problema

O maior risco residual do threat model não é a API: é **perder o controle do software**. Uma dependência maliciosa
no signer, uma conta de desenvolvedor comprometida alterando a política de assinatura, ou um módulo de terceiro
vulnerável na smart account mudam o que o sistema assina ou custodia, sem passar por nenhum controle de runtime.

## Drivers da decisão

- Saber exatamente o que roda.
- Saber quando algo que roda fica vulnerável.
- Nenhuma pessoa, sozinha, muda o que assina ou o que custodia.

## Opções consideradas

SBOM + SCA; varredura de segredos; SAST; imagens assinadas com proveniência; duas aprovações e CODEOWNERS nas áreas
críticas.

## Decisão

- **SBOM CycloneDX e SCA** (OSV-Scanner ou Dependency-Check) a cada build (D30).
- **Duas aprovações + CODEOWNERS** nas pastas do signer, dos contratos e das políticas de autorização (D45).
- **Dependências fixadas** (versões exatas e lockfiles); mudança de dependência passa por revisão.
- **Módulos de terceiros on-chain** (Safe, OpenZeppelin, `EntryPoint`) com versão fixada e bytecode conferido no
  deploy (T46).
- **Fora do MVP, com risco aceito (R3):** varredura de segredos, SAST e assinatura de imagens com proveniência.

## Consequências

- Boas: inventário do que roda; alerta de vulnerabilidade conhecida; um desenvolvedor comprometido não altera sozinho
  o signer nem os contratos.
- Ruins / riscos aceitos: **R3**: uma **dependência** comprometida no signer ainda passa só pelo SCA, que só pega
  vulnerabilidade **conhecida** (T34, risco residual Alto). Sem assinatura de imagem, não há prova de que o que roda é
  o que o pipeline produziu. Revisão mais lenta nas pastas críticas.
- Impacto em diagramas, testes e operação: pipeline de CI com SBOM e SCA; arquivo CODEOWNERS; regra de proteção de
  branch; inventário de versões dos módulos de terceiros. **Antes de produção**, reavaliar R3 em ADR próprio.

## Links

`../security/threat-model.md` (T34, T35, T46), `../README.md` (riscos residuais).
