#!/usr/bin/env bash
# Usage: smoke-movies.sh <api-base-url> [attempts] [delay-seconds]
# Succeeds only if GET <url>/movies returns a non-empty JSON list of movies.
set -euo pipefail

base="${1:?API base URL required}"
base="${base%/}"
attempts="${2:-30}"
delay="${3:-10}"

for ((i = 1; i <= attempts; i++)); do
  if body="$(curl -fsS --max-time 10 "${base}/movies")" &&
    jq -e '.movies | type == "array" and length > 0 and all(.[]; has("id") and has("title"))' \
      >/dev/null 2>&1 <<<"$body"; then
    echo "OK: ${base}/movies returned:"
    jq . <<<"$body"
    exit 0
  fi
  echo "Attempt ${i}/${attempts}: ${base}/movies is not serving a valid movie list yet"
  if ((i < attempts)); then sleep "$delay"; fi
done

echo "::error::${base}/movies did not return a valid movie list"
exit 1
