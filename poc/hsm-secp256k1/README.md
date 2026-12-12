# PoC P29: assinatura secp256k1 no HSM via PKCS#11

**Pergunta:** o signer-service em Java 21 consegue assinar transações Ethereum com chaves secp256k1 que nunca saem
de um HSM PKCS#11, sem criptografia artesanal?

**Resposta: sim, e sem dependência PKCS#11 de terceiros.** Executada em 2026-12-12 com SoftHSM2 2.6.1, Temurin
21.0.13, web3j-crypto 4.14.0 e BouncyCastle 1.80.

## Como funciona

1. `init-token.sh` cria o token `smartescrow` e a configuração do **SunPKCS11**, o provider que já vem no JDK. As
   chaves privadas são `sensitive`, `never extractable` e **só assinam** (sem decrypt, unwrap nem sign-recover).
2. `provision` gera, dentro do HSM, uma chave secp256k1 por papel (os 8 do ADR 0003). O KeyStore PKCS#11 só expõe a
   chave privada que tem certificado, então cada uma recebe um certificado autoassinado pelo próprio HSM.
3. Para assinar, o código chama `NONEwithECDSA` (CKM_ECDSA sobre o hash de 32 bytes) e recebe DER. Ele extrai
   (r, s), **normaliza o low-s** (s > n/2 → n − s) e escolhe o **recovery id** que reproduz a chave pública do papel.
   A conversão e a recuperação usam o web3j.

## Resultado

| Prova | Resultado |
| --- | --- |
| 8 chaves por papel criadas no HSM | PASS |
| chave privada não exportável (`getEncoded() == null`; `pkcs11-tool`: *sensitive, always sensitive, never extractable, local*) | PASS |
| uso restrito a `sign` (conferido pelo `pkcs11-tool`) | PASS |
| 200/200 assinaturas com low-s e endereço recuperado correto | PASS |
| ~50% das assinaturas saem do HSM com `s` alto (101/200 e 103/200 em duas rodadas): a normalização é obrigatória | confirmado |
| assinatura de um papel não recupera o endereço de outro | PASS |
| verificação independente com `cast wallet verify` (Foundry): assinatura válida aceita, mensagem adulterada recusada | PASS |
| latência média | ~1,1–1,3 ms por assinatura (SoftHSM2, inclui recuperação) |

## O que muda no desenho

- O componente `Pkcs11Signer` do C3 do signer fica como está: **SunPKCS11**, sem wrapper JNA de terceiros. É uma
  dependência a menos no componente mais crítico (ADR 0015).
- Os atributos do token (`CKA_SENSITIVE`, `CKA_EXTRACTABLE=false`, só `CKA_SIGN`) entram na política de
  provisionamento de chaves do signer. Na primeira rodada, a inspeção mostrou que, sem configuração explícita, a chave
  também podia decrypt e unwrap.
- O provisionamento real precisa de cerimônia: geração com dois operadores, backup do token e registro dos endereços.
  Fica para o runbook do signer.

## Rodar

```bash
make hsm-poc                                   # init do token, provision e verify
stackctl smartescrow exec hsm-poc bash /poc/run.sh reset   # apaga o token e recria as chaves (só laboratório)
stackctl smartescrow exec hsm-poc bash /poc/inspect-token.sh
```
