#!/usr/bin/env bash
# Pull Compass chat AI traces from PostHog and write one compact JSON line per trace.
# Usage: pull-traces.sh [hours]   (default 24)
# Prints the output file path. Needs the API key in the macOS Keychain under "compass-posthog".
set -euo pipefail

HOURS="${1:-24}"
PROJECT_ID=212748
API="https://eu.posthog.com/api/projects/$PROJECT_ID/query/"
KEY="$(security find-generic-password -s compass-posthog -w)"
FROM="$(date -u -v-"${HOURS}"H +%Y-%m-%dT%H:%M:%SZ)"
OUT_DIR="$HOME/.cache/compass-trace-review/$(date +%Y-%m-%d)"
OUT="$OUT_DIR/traces.jsonl"
mkdir -p "$OUT_DIR"
: > "$OUT"

query() {
  curl -sf "$API" -H "Authorization: Bearer $KEY" -H 'Content-Type: application/json' -d "$1"
}

trace_ids="$(query "$(jq -n --arg from "$FROM" \
  '{query:{kind:"TracesQuery",dateRange:{date_from:$from},limit:1000}}')" | jq -r '.results[].id')"

for id in $trace_ids; do
  # TraceQuery returns full message content, which plain event queries do not.
  query "$(jq -n --arg id "$id" --arg from "$FROM" \
    '{query:{kind:"TraceQuery",traceId:$id,dateRange:{date_from:$from}}}')" |
    jq -c -f "$(dirname "$0")/compact-trace.jq" >> "$OUT"
done

echo "$OUT ($(wc -l < "$OUT" | tr -d ' ') traces since $FROM)"
