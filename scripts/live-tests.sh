#!/usr/bin/env bash
# Run the opt-in live suite, then remove its artifacts even if a test fails.
set -uo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

if [[ -z "${LOGSEQ_LIVE_GRAPH:-}" ]]; then
    echo "live-tests: LOGSEQ_LIVE_GRAPH is required (the exact active_graph url)" >&2
    exit 2
fi

# The desktop API token is the server's LOGSEQ_TOKEN, not the MCP client token.
if [[ -n "${LOGSEQ_TOKEN:-}" ]]; then
    export LOGSEQ_LIVE_TOKEN="$LOGSEQ_TOKEN"
elif [[ -z "${LOGSEQ_LIVE_TOKEN:-}" ]]; then
    echo "live-tests: set LOGSEQ_TOKEN to the desktop API token" >&2
    exit 2
fi

export LOGSEQ_LIVE_RUN="${LOGSEQ_LIVE_RUN:-live-mcp-$(date +%s)-$$-$RANDOM}"
export BLOOD_NO_VERDICT_CACHE=1

printf 'Live run: %s\n' "$LOGSEQ_LIVE_RUN"
blood --frozen test --tag live --engine native --timeout 120 "$@"
status=$?
blood --frozen test --tag live-cleanup --engine native --timeout 120 --show-output
cleanup=$?

if (( status != 0 )); then
    exit "$status"
fi
exit "$cleanup"
