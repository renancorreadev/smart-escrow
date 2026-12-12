#!/usr/bin/env bash
# Extracts the contracts from smart-escrow into their own repository, smart-escrow-contracts, WITH history (D141).
#
# Prerequisites: the pull request with the reusable workflows is already on smart-escrow main; `git filter-repo`
# installed (brew install git-filter-repo); an empty repository created on GitHub.
#
#   bash scripts/repos/extract-contracts.sh prepare <smart-escrow-main-sha>
#     -> .extract/smart-escrow-contracts (outside Git), to check: build, tests, history
#   bash scripts/repos/extract-contracts.sh push
#     -> pushes to github.com/renancorreadev/smart-escrow-contracts (main)
#
# The contracts history spans two layouts: the old one, at the root (contracts/, foundry.toml, lib/), and the current
# one, in blockchain/contracts/. filter-repo keeps only those paths and moves both to the root of the new repository.
set -euo pipefail

PARENT="$(git rev-parse --show-toplevel)"
WORK="$PARENT/.extract/smart-escrow-contracts"
NEW_REPO_URL="${NEW_REPO_URL:-https://github.com/renancorreadev/smart-escrow-contracts.git}"

prepare() {
  local ci_sha="${1:?informe o SHA da main do smart-escrow que tem os workflows reutilizaveis}"
  [[ "$ci_sha" =~ ^[0-9a-f]{40}$ ]] || { echo "use o SHA completo (40 caracteres)"; exit 1; }
  command -v git-filter-repo >/dev/null || { echo "instale o git-filter-repo (brew install git-filter-repo)"; exit 1; }
  git -C "$PARENT" cat-file -e "$ci_sha^{commit}" || { echo "SHA $ci_sha nao existe localmente (git pull?)"; exit 1; }

  rm -rf "$WORK" && mkdir -p "$(dirname "$WORK")"
  git clone --quiet --no-local --single-branch --branch main "$PARENT" "$WORK"
  cd "$WORK"

  git filter-repo --force --quiet \
    --path blockchain/contracts/ \
    --path contracts/ --path lib/ --path .gitmodules \
    --path foundry.toml --path foundry.lock --path remappings.txt --path slither.config.json \
    --path-rename blockchain/contracts/: \
    --path-rename contracts/:

  # .gitmodules came from smart-escrow with the paths of the old monorepo layout
  sed -i.bak 's#blockchain/contracts/lib/#lib/#g' .gitmodules && rm -f .gitmodules.bak
  # the pipeline is pinned to the smart-escrow SHA that has the reusable workflows
  sed -i.bak "s#__SMART_ESCROW_SHA__#$ci_sha#g" .github/workflows/ci.yml && rm -f .github/workflows/ci.yml.bak
  grep -q "__SMART_ESCROW_SHA__" .github/workflows/ci.yml && { echo "marcador do SHA nao substituido"; exit 1; }

  git add .gitmodules .github/workflows/ci.yml
  git commit --quiet -m "chore: extrai os contratos do smart-escrow (D141)

Historico filtrado de renancorreadev/smart-escrow; esteira fixada em smart-escrow@${ci_sha:0:12}."
  git submodule update --init --recursive --quiet

  echo "pronto em $WORK"
  echo "commits: $(git rev-list --count HEAD) | submodulos:"
  git submodule status
  echo "confira no sandbox: cd /workspace/.extract/smart-escrow-contracts && forge build && forge test"
}

push() {
  [ -d "$WORK/.git" ] || { echo "rode 'prepare' antes"; exit 1; }
  cd "$WORK"
  git remote remove origin 2>/dev/null || true
  git remote add origin "$NEW_REPO_URL"
  git push -u origin main
}

case "${1:-}" in
  prepare) prepare "${2:-}" ;;
  push) push ;;
  *) echo "uso: $0 prepare <sha> | push"; exit 2 ;;
esac
