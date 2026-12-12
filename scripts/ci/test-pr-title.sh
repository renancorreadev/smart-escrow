#!/usr/bin/env bash
# Tests the pull request title regex of .github/workflows/reusable-pr-title.yml (D148). Run: bash scripts/ci/test-pr-title.sh
set -uo pipefail
types='feat|fix|perf|refactor|docs|test|build|ci|chore|revert'
re="^($types)(\\([a-z0-9._/-]+\\))?!?: [^[:space:]].{2,}\$"
fail=0

check() { # esperado titulo
  local got=recusado
  [[ "$2" =~ $re ]] && got=aceito
  if [ "$got" = "$1" ]; then echo "PASS  $got: $2"; else echo "FAIL  esperado $1, veio $got: $2"; fail=1; fi
}

check aceito "feat(escrow): carencia no settle (D133)"
check aceito "fix(ci): filtro do Slither"
check aceito "feat(abi)!: remove evento EscrowFunded"
check aceito "chore: remove o link besu"
check aceito "chore(deps): contracts -> v1.2.0"
check recusado "Atualiza README"
check recusado "feat:sem espaco"
check recusado "feature(x): tipo errado"
check recusado "fix(ci): ab"
check recusado "Feat(escrow): maiuscula"

[ $fail -eq 0 ] && echo "RESULTADO: PASS" || echo "RESULTADO: FAIL"
exit $fail
