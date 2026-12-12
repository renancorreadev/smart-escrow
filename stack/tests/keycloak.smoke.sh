#!/usr/bin/env bash
# Keycloak smoke test, run in the sandbox: bash stack/tests/keycloak.smoke.sh
set -uo pipefail
CA="$(dirname "$0")/../pki/out/ca.crt"
fail=0
pass() { echo "PASS  $1"; }
nok() { echo "FAIL  $1"; fail=1; }

for realm in smartescrow-clientes smartescrow-funcionarios; do
  issuer=$(curl -s --cacert "$CA" "https://keycloak:8443/realms/$realm/.well-known/openid-configuration" \
    | python3 -c "import sys,json; print(json.load(sys.stdin)['issuer'])" 2>/dev/null)
  [[ "$issuer" == "https://keycloak:8443/realms/$realm" ]] && pass "realm $realm publicado por HTTPS" || nok "realm $realm"
done

curl -s -m 5 -o /dev/null http://keycloak:8080/ && nok "HTTP 8080 responde" || pass "HTTP 8080 fechado"
curl -s -m 5 -o /dev/null https://keycloak:8443/ && nok "aceito sem a CA do laboratorio" || pass "certificado so confiavel com a CA do laboratorio"

# Password grant disabled: nobody exchanges a username and password directly for a token.
code=$(curl -s --cacert "$CA" -o /dev/null -w "%{http_code}" \
  -d grant_type=password -d client_id=escrow-bff -d username=x -d password=x \
  "https://keycloak:8443/realms/smartescrow-clientes/protocol/openid-connect/token")
[[ "$code" == "400" || "$code" == "401" ]] && pass "password grant recusado ($code)" || nok "password grant respondeu $code"

[[ $fail -eq 0 ]] && echo "RESULTADO: PASS" || echo "RESULTADO: FAIL"
exit $fail
