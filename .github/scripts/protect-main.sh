#!/usr/bin/env bash
# Aplica a protecao da branch main a partir de um branch-protection.json (D45, D121, D141).
# Roda no Mac, com o gh autenticado por quem administra o repositorio:
#   bash .github/scripts/protect-main.sh                                        # smart-escrow
#   REPO=renancorreadev/smart-escrow-contracts \
#     CONFIG=blockchain/contracts/.github/branch-protection.json bash .github/scripts/protect-main.sh
# Depois disso, nem admin faz push direto na main: tudo passa por pull request aprovado pelo outro code owner
# e pelos checks do CI.
set -euo pipefail
REPO="${REPO:-renancorreadev/smart-escrow}"
CONFIG="${CONFIG:-$(dirname "$0")/../branch-protection.json}"

gh api --method PUT "repos/$REPO/branches/main/protection" \
  -H "Accept: application/vnd.github+json" --input "$CONFIG" > /dev/null
echo "protecao aplicada em $REPO:main"

gh api "repos/$REPO/branches/main/protection" --jq '{
  admins: .enforce_admins.enabled,
  aprovacoes: .required_pull_request_reviews.required_approving_review_count,
  code_owners: .required_pull_request_reviews.require_code_owner_reviews,
  checks: [.required_status_checks.checks[].context],
  force_push: .allow_force_pushes.enabled
}'
