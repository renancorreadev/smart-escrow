# 0022: ABI e endereços como artefatos versionados publicados pela esteira dos contratos

- Status: aceito (implementação junto com o primeiro contrato de produto)
- Data: 2026-12-12
- Decisores: Renan Correa
- Requisitos/drivers: D141, D143; D23 e D25 (indexer valida o emissor); D93 (registro do deploy)

## Contexto e problema

Os serviços Java precisam do ABI dos contratos (wrappers Web3j, decodificação de eventos e erros) e dos endereços
por rede. Com os contratos num repositório próprio (ADR 0021), o serviço não deve depender do código Solidity nem
do layout do repositório de contratos. Um repositório de ABIs mantido à mão diverge do que foi de fato implantado.

## Drivers da decisão

- Uma fonte de verdade: o código compilado.
- Versão explícita em cada serviço, com quebra de compatibilidade visível.
- Funcionar hoje no GitHub e migrar para o registro do banco (Nexus ou Artifactory) sem mudar os serviços.

## Opções consideradas

Ler o ABI do submódulo de contratos; repositório de ABIs mantido à mão; artefato gerado e publicado pela esteira
dos contratos num registro de pacotes.

## Decisão

- Numa tag semver `vX.Y.Z` do `smart-escrow-contracts`, o CI gera e publica **dois artefatos**:
  - **`contracts-abi`**: ABI de cada contrato, seletores de funções, eventos e erros, e o commit de origem;
  - **`deployments-<chainId>`**: endereço, bloco de deploy, grupos e versão de cada beacon. Ele é gerado no
    deploy, porque muda sem o código mudar.
- **Registro:** GitHub Packages, em Maven (serviços Java) e npm (ferramentas TypeScript). Coordenadas estáveis
  (`br.com.smartescrow:contracts-abi`, `@smart-escrow/contracts-abi`), para trocar só a URL quando for o
  registro do banco.
- **Versionamento:** mudança incompatível de ABI (função ou evento removido ou alterado) é **major**. O CI
  compara o ABI com o último release e falha se a quebra não vier com major. Cada serviço fixa a versão exata.
- **Wrappers Web3j** gerados no build de cada serviço, a partir do ABI do pacote.
- **Proveniência:** o pacote é assinado e referencia o commit de origem.

## Consequências

- Boas: o serviço não depende do código dos contratos; quebra de ABI aparece no CI dos contratos, e não em
  produção; endereços versionados por rede.
- Ruins / riscos aceitos: um passo de publicação a cada release; o pacote precisa de token de leitura do
  registro nos serviços (GitHub Packages exige autenticação até para leitura).
- Impacto: workflow de release no `smart-escrow-contracts`, checagem de compatibilidade de ABI no CI e
  `ChainRegistry` dos serviços lendo o `deployments-<chainId>`.

## Links

ADR 0021, [`docs/lld/flows/deploy/deploy.md`](https://github.com/renancorreadev/smart-escrow-contracts/blob/main/docs/lld/flows/deploy/deploy.md).
