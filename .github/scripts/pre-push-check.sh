#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../.." && pwd -P)"
fail() {
  printf '[pre-push] ERROR: %s\n' "$*" >&2
  exit 1
}
log() { printf '[pre-push] %s\n' "$*"; }

command -v git >/dev/null 2>&1 || fail 'git is required'
[[ -d "$ROOT/.git" || -f "$ROOT/.git" ]] || fail "not a Git worktree: $ROOT"
[[ "$(git -C "$ROOT" rev-parse --show-toplevel)" == "$ROOT" ]] || fail 'script is not running from the repository root'

cd "$ROOT"
branch="$(git symbolic-ref --quiet --short HEAD)" || fail 'detached HEAD; check out the branch being pushed'
log "branch: $branch"

if [[ -n "$(git status --porcelain --untracked-files=all)" ]]; then
  git status --short
  fail 'working tree is not clean; commit or discard local changes before checking the push'
fi

upstream="$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
if [[ -z "$upstream" ]]; then
  default_ref="$(git symbolic-ref --quiet refs/remotes/origin/HEAD || true)"
  [[ -n "$default_ref" ]] || fail 'no upstream or origin/HEAD; fetch the base branch and set an upstream'
  upstream="${default_ref#refs/remotes/}"
  log "no branch upstream; using remote default: $upstream"
else
  log "upstream: $upstream"
fi

git rev-parse --verify "$upstream^{commit}" >/dev/null 2>&1 || fail "upstream ref is unavailable: $upstream; fetch it before checking"
base="$(git merge-base "$upstream" HEAD)" || fail "cannot find merge base for $upstream and HEAD"
outgoing="$(git rev-list --count "$base..HEAD")"
(( outgoing > 0 )) || fail "no outgoing commits relative to $upstream"
log "outgoing commits: $outgoing"

log 'validate every outgoing commit subject against task records'
bash tools/harness/utilities/check_pr_commits.sh --range "$base..HEAD" --root "$ROOT"

workflow_changes="$(git diff --name-only "$base..HEAD" -- .github/workflows .github/scripts/check-workflows.sh)"
if [[ -n "$workflow_changes" ]]; then
  log 'workflow files changed; validate workflow definitions'
  printf '%s\n' "$workflow_changes"
  bash .github/scripts/check-workflows.sh
else
  log 'workflow definitions unchanged; workflow validator not needed'
fi

log 'run the complete fast adapter group'
bash tools/harness/core/run-adapter-checks.sh fast tools/harness/adapters/standard/ci.json

report="$(mktemp "${TMPDIR:-/tmp}/harness-pre-push-repetition.XXXXXX")"
trap 'rm -f -- "$report"' EXIT
log 'review repetition in files changed by outgoing commits'
python3 tools/harness/utilities/repeated_phrases.py "$ROOT" \
  --changed-from "$base" --head HEAD --view clusters --top 30 --output "$report"

log 'PASS: outgoing commits, applicable workflow definitions, fast checks and repetition review are valid'
