#!/usr/bin/env bash
# Bill of materials (BOM) of a system version (D149, ADR 0023): the commit and version of every submodule pinned in a
# smart-escrow commit. Used by the release workflow on a system-vX.Y.Z tag.
#   bash scripts/release/bom.sh [tag]     -> Markdown on stdout
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
tag="${1:-$(git describe --tags --exact-match 2>/dev/null || echo "sem tag")}"

echo "## Smart Escrow ${tag}"
echo
echo "Commit do smart-escrow: \`$(git rev-parse HEAD)\`"
echo
echo "| Parte | Repositorio | Versao | Commit |"
echo "| --- | --- | --- | --- |"
git config --file .gitmodules --get-regexp '^submodule\..*\.path$' | while read -r key path; do
  name="${key#submodule.}"
  name="${name%.path}"
  url="$(git config --file .gitmodules "submodule.${name}.url")"
  repo="${url#https://github.com/}"
  repo="${repo%.git}"
  commit="$(git ls-tree HEAD "$path" | awk '{print $3}')"
  if [ -e "$path/.git" ]; then
    version="$(git -C "$path" describe --tags --exact-match "$commit" 2>/dev/null || echo "sem tag")"
  else
    version="(submodulo nao inicializado)"
  fi
  echo "| \`$path\` | [$repo](https://github.com/$repo) | $version | \`${commit:0:12}\` |"
done
echo
echo "Ambientes e promocao: \`docs/engineering/environments.md\`. Fluxo: \`docs/engineering/git-workflow.md\`."
