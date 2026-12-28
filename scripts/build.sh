#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname -- "$0")/.."

metadata=$(blood --frozen --json pkg info logseq-mcp)
if ! version=$(jq -er '.version | strings | select(test("\\A(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\z"))' <<< "$metadata"); then
    echo 'Expected package.blood version in X.Y.Z format' >&2
    exit 1
fi

generated=$(mktemp src/.server_version.XXXXXX)
trap 'rm -f -- "$generated"' EXIT
printf '// Generated from package.blood by scripts/build.sh.\nnamespace logseq_mcp\n\nconst SERVER_VERSION: str = "%s"\n' "$version" > "$generated"
mv -f -- "$generated" src/server_version.generated.blood

blood --frozen build -o build/logseq-mcp
