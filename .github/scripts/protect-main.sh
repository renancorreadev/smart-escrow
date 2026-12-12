#!/usr/bin/env bash
# Applies the main branch protection from a branch-protection.json file (D45, D121, D141).
# Runs on the Mac, with gh authenticated as the repository administrator:
#   bash .github/scripts/protect-main.sh                                        # smart-escrow
#   REPO=renancorreadev/smart-escrow-contracts \
#     CONFIG=blockchain/contracts/.github/branch-protection.json bash .github/scripts/protect-main.sh
# Afterwards not even an admin can push to main directly: everything goes through a pull request approved by the
# other code owner and through the CI checks.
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
