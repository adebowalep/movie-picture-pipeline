#!/usr/bin/env bash
# Writes lint/test/build results to the job summary and, on same-repository
# pull requests, creates or updates one comment per pipeline.
# Env: TITLE, LINT, TEST, BUILD, RUN_URL, PR_NUMBER (optional), GH_TOKEN
set -euo pipefail

icon() {
  case "$1" in
    success) echo "✅ success" ;;
    skipped) echo "⏭️ skipped" ;;
    *) echo "❌ $1" ;;
  esac
}

marker="<!-- ci-report: ${TITLE} -->"
body="${marker}
### ${TITLE}

| Job | Result |
|---|---|
| Lint | $(icon "$LINT") |
| Test | $(icon "$TEST") |
| Build | $(icon "$BUILD") |

[Workflow run](${RUN_URL})"

echo "$body" >>"$GITHUB_STEP_SUMMARY"

if [[ -z "${PR_NUMBER:-}" ]]; then exit 0; fi

comment() {
  local id
  id="$(gh api "repos/${GITHUB_REPOSITORY}/issues/${PR_NUMBER}/comments" --paginate \
    --jq ".[] | select(.body | startswith(\"${marker}\")) | .id" | head -n 1)"
  if [[ -n "$id" ]]; then
    gh api --method PATCH "repos/${GITHUB_REPOSITORY}/issues/comments/${id}" -f body="$body" >/dev/null
  else
    gh api --method POST "repos/${GITHUB_REPOSITORY}/issues/${PR_NUMBER}/comments" -f body="$body" >/dev/null
  fi
}

comment || echo "::warning::could not post the pull request comment"
