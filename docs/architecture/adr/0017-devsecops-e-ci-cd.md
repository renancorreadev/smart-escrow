# 0017: DevSecOps desde o primeiro commit, com CI/CD no GitHub Actions

- Status: aceito
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D121; riscos R1, R2, R3 e R4; ameaças T34, T35, T46
- Substitui parcialmente: ADR 0015 (o item "fora do MVP, com risco aceito R3")
- Complementa: ADR 0014 (prazos de R1, R2 e R4)

## Contexto e problema

O ADR 0015 deixou varredura de segredos, SAST e assinatura de imagem fora do MVP. A revisão externa apontou que
essas ferramentas custam pouco e que, sem elas, um segredo commitado ou uma imagem trocada passa despercebido
desde o primeiro dia. O ADR 0014 também deixou PKI, Transit e unseal sem prazo.

## Drivers da decisão

- Nenhum segredo entra no Git.
- O que roda é o que o pipeline produziu.
- Cada risco aceito tem prazo.

## Opções consideradas

Tudo desde o início, inclusive o Vault PKI; ou ferramentas de pipeline desde o primeiro commit e infraestrutura do
Vault por fase.

## Decisão

- **Primeiro commit:** CI/CD no GitHub Actions com actions fixadas por SHA e permissões mínimas. Gates:
  - Gitleaks;
  - Semgrep;
  - Slither, junto com os gates Solidity (`forge fmt --check`, lint, build, test, coverage);
  - SBOM e SCA (ADR 0015);
  - imagens assinadas com cosign e conferidas antes do deploy.
- **Antes da homologação:** Vault PKI para os certificados mTLS (R1) e Vault Transit nos campos classificados como
  CONFIDENCIAL (R2).
- **Antes da produção:** unseal do Vault de produção (R4).

## Consequências

- Boas: R3 fechado; segredo commitado barrado no pull request; imagem não assinada não sobe.
- Ruins / riscos aceitos:
  - o pipeline fica mais lento;
  - o modo de assinatura do cosign continua em aberto e é decidido na configuração do CI. O modo *keyless*
    publica metadados num log público de transparência; o modo com chave exige guardar a chave fora do Git;
  - R1, R2 e R4 continuam abertos no laboratório, agora com prazo.
- Impacto em diagramas, testes e operação: `.github/workflows/`, `CODEOWNERS`, regra de proteção de branch e
  runbook de assinatura de imagens.

## Links

ADR 0014, ADR 0015, `../security/threat-model.md` (T34), `../README.md` (riscos residuais).
