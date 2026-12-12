#!/usr/bin/env bash
# Confere que a rede executa a EVM esperada pelos contratos (D138): PUSH0 (Shanghai), MCOPY (Cancun) e o
# precompile P-256 em 0x100 (Osaka, EIP-7951), com uma assinatura valida e uma adulterada.
# Uso no sandbox: bash stack/besu/check-evm.sh http://node-1:8545 [http://anvil:8545 ...]
set -uo pipefail
fail=0
pass() { echo "PASS  $1"; }
nok() { echo "FAIL  $1"; fail=1; }

# Vetor P-256 gerado na hora pelo OpenSSL: chave, assinatura sobre sha256("smart-escrow"), (r, s) e (x, y).
tmp=$(mktemp -d)
openssl ecparam -name prime256v1 -genkey -noout -out "$tmp/k.pem" 2>/dev/null
printf 'smart-escrow' > "$tmp/msg"
openssl dgst -sha256 -sign "$tmp/k.pem" -out "$tmp/sig.der" "$tmp/msg"
hash=$(openssl dgst -sha256 -r "$tmp/msg" | cut -c1-64)
read -r r s < <(openssl asn1parse -inform DER -in "$tmp/sig.der" | awk -F: '/INTEGER/ {printf "%s ", $NF}')
pub=$(openssl ec -in "$tmp/k.pem" -pubout -outform DER 2>/dev/null | tail -c 64 | od -An -v -tx1 | tr -d ' \n')
rm -rf "$tmp"
pad() { printf '%064s' "$1" | tr ' ' 0 | tr '[:upper:]' '[:lower:]'; }
input="0x${hash}$(pad "$r")$(pad "$s")${pub}"
bad="0x${hash}$(pad "$r")$(pad "$s")${pub%?}0"  # ultimo nibble do y trocado

for rpc in "$@"; do
  echo "== $rpc (chainId $(cast chain-id --rpc-url "$rpc"))"
  # initcode: PUSH0 PUSH0 RETURN
  cast call --rpc-url "$rpc" --create 0x5f5ff3 >/dev/null 2>&1 && pass "PUSH0" || nok "PUSH0"
  # initcode: PUSH1 32 PUSH0 PUSH0 MCOPY STOP
  cast call --rpc-url "$rpc" --create 0x60205f5f5e00 >/dev/null 2>&1 && pass "MCOPY" || nok "MCOPY"
  # stderr descartado: o cast avisa "contract code is empty" para precompiles
  ok=$(cast call --rpc-url "$rpc" 0x0000000000000000000000000000000000000100 "$input" 2>/dev/null)
  [ "$ok" = "0x0000000000000000000000000000000000000000000000000000000000000001" ] \
    && pass "P-256 (0x100) aceita assinatura valida" || nok "P-256 assinatura valida: $ok"
  ko=$(cast call --rpc-url "$rpc" 0x0000000000000000000000000000000000000100 "$bad" 2>/dev/null)
  [ "$ko" = "0x" ] && pass "P-256 (0x100) recusa chave adulterada" || nok "P-256 adulterada: $ko"
done
[ $fail -eq 0 ] && echo "RESULTADO: PASS" || echo "RESULTADO: FAIL"
exit $fail
