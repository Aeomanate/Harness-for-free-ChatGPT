#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${HARNESS_WORKSPACE_ROOT:-$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)}"
COMMIT_CHECKER="$SCRIPT_DIR/check_commit_message.sh"
RANGE=""
SELF_TEST=0
usage(){ cat <<'USAGE'
Usage:
  check_pr_commits.sh --range BASE..HEAD [--root REPO]
  check_pr_commits.sh --self-test
USAGE
}
fail(){ printf '[commit-check] ERROR: %s\n' "$*" >&2; printf '%s\n' '[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.' >&2; exit 1; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --range) (($# >= 2)) || fail '--range requires BASE..HEAD'; RANGE="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown option: $1" ;;
  esac
done
if ((SELF_TEST)); then
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  mkdir -p "$tmp/.ai/tasks/01-pr-commit-range-validation"
  cat > "$tmp/.ai/tasks/01-pr-commit-range-validation/README.md" <<'TASK'
# PR commit range validation

## Original request

Test complete PR commit-range validation.

## Subtasks

- [ ] Validate first commit | Validate a task-linked first commit.
- [ ] Validate second commit | Validate a task-linked second commit.
TASK
  git -C "$tmp" init -q
  git -C "$tmp" config user.name 'Harness Test'
  git -C "$tmp" config user.email 'harness-test@example.invalid'
  git -C "$tmp" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$tmp" commit -q -m '[PR commit range validation] Validate first commit: Base baseline'
  base="$(git -C "$tmp" rev-parse HEAD)"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate first commit: First range fixture'
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate second commit: Second range fixture'
  valid_head="$(git -C "$tmp" rev-parse HEAD)"
  bash "$0" --root "$tmp" --range "$base..$valid_head" >/dev/null || fail 'Self-test rejected a valid multi-commit range'
  primary_branch="$(git -C "$tmp" branch --show-current)"
  git -C "$tmp" checkout -q -b merge-side "$base"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate second commit: Merge side fixture'
  git -C "$tmp" checkout -q "$primary_branch"
  git -C "$tmp" -c core.editor=true merge --no-ff -q --no-edit merge-side
  merge_head="$(git -C "$tmp" rev-parse HEAD)"
  bash "$0" --root "$tmp" --range "$base..$merge_head" >/dev/null || fail 'Self-test rejected a range containing a generated merge commit'
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate second commit: Second range fixture'
  if bash "$0" --root "$tmp" --range "$base..HEAD" >/dev/null 2>&1; then fail 'Self-test accepted a duplicate subject inside the PR range'; fi
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate first commit: Base baseline'
  if bash "$0" --root "$tmp" --range "$base..HEAD" >/dev/null 2>&1; then fail 'Self-test accepted a subject duplicated from base history'; fi
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m 'Unformatted commit subject'
  invalid_output="$(bash "$0" --root "$tmp" --range "$base..HEAD" 2>&1)" && fail 'Self-test accepted an invalid commit subject'
  grep -Fq '[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.' <<< "$invalid_output" || fail 'Self-test failure output omitted mandatory-reading guidance'

  history="$tmp/task-history"
  mkdir -p "$history/.ai/tasks/01-pr-commit-range-validation"
  cat > "$history/.ai/tasks/01-pr-commit-range-validation/README.md" <<'TASK'
# PR commit range validation

## Subtasks

- [ ] Validate first commit | Initial label before rename.
TASK
  git -C "$history" init -q
  git -C "$history" config user.name 'Harness Test'
  git -C "$history" config user.email 'harness-test@example.invalid'
  git -C "$history" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$history" commit -q -m 'Historical task baseline'
  history_base="$(git -C "$history" rev-parse HEAD)"
  git -C "$history" commit --allow-empty -q -m '[PR commit range validation] Validate first commit: Keep initial backlog label'
  sed -i 's/Validate first commit/Renamed first commit/' "$history/.ai/tasks/01-pr-commit-range-validation/README.md"
  git -C "$history" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$history" commit -q -m '[PR commit range validation] Renamed first commit: Use updated task label'
  bash "$0" --root "$history" --range "$history_base..HEAD" >/dev/null || fail 'Self-test rejected commits whose task labels were valid in their own revisions'
  printf '[commit-check] self-test passed (6 range scenarios, including task-label history).\n'
  exit 0
fi
[[ -n "$RANGE" ]] || { usage >&2; fail '--range is required'; }
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "Repository root is unavailable: $ROOT"
git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "Not a Git worktree: $ROOT"
[[ -d "$ROOT/.ai/tasks" ]] || fail "Missing task records: $ROOT/.ai/tasks"
[[ -f "$COMMIT_CHECKER" ]] || fail "Commit subject checker missing: $COMMIT_CHECKER"
[[ "$RANGE" == *..* && "$RANGE" != *...* ]] || fail 'Range must use BASE..HEAD syntax'
BASE="$(sed 's/\.\..*$//' <<< "$RANGE")"
HEAD="$(sed 's/^[^.]*\.\.//' <<< "$RANGE")"
[[ -n "$BASE" && -n "$HEAD" && "$HEAD" != *..* ]] || fail 'Range must contain exactly one BASE..HEAD separator'
BASE="$(git -C "$ROOT" rev-parse --verify "$BASE^{commit}")" || fail 'Range base is not a commit'
HEAD="$(git -C "$ROOT" rev-parse --verify "$HEAD^{commit}")" || fail 'Range head is not a commit'
COMMITS="$(git -C "$ROOT" rev-list --no-merges --reverse "$BASE..$HEAD")" || fail "Unable to enumerate commit range: $BASE..$HEAD"
[[ -n "$COMMITS" ]] || fail "No commits found in $BASE..$HEAD"
COUNT="$(wc -w <<< "$COMMITS" | tr -d ' ')"
TASK_ROOT="$(mktemp -d)"
SEEN_SUBJECTS="$(mktemp)"
trap 'rm -rf -- "$TASK_ROOT"; rm -f -- "$SEEN_SUBJECTS"' EXIT
printf '[commit-check] validating %s authored commits in %s..%s (merge commits excluded)\n' "$COUNT" "$(cut -c1-12 <<< "$BASE")" "$(cut -c1-12 <<< "$HEAD")"
while IFS= read -r commit; do
  subject="$(git -C "$ROOT" show -s --format=%s "$commit")"
  [[ -n "$subject" ]] || fail "Commit $commit has an empty subject"
  if grep -Fqx -- "$subject" "$SEEN_SUBJECTS"; then
    fail "Duplicate commit subject in PR range: $subject"
  fi
  if git -C "$ROOT" log "$BASE" --format=%s | grep -Fqx -- "$subject"; then
    fail "Commit subject already exists in base history: $subject"
  fi
  printf '%s\n' "$subject" >> "$SEEN_SUBJECTS"
  printf '[commit-check] %s %s\n' "$(cut -c1-12 <<< "$commit")" "$subject"
  commit_task_root="$TASK_ROOT/$(cut -c1-12 <<< "$commit")"
  mkdir -p "$commit_task_root"
  if ! git -C "$ROOT" archive "$commit" .ai/tasks | tar -x -C "$commit_task_root"; then
    fail "Unable to extract task records from commit $commit"
  fi
  [[ -d "$commit_task_root/.ai/tasks" ]] || fail "Commit $commit has no task records in its tree"
  if ! checker_output="$(bash "$COMMIT_CHECKER" --root "$commit_task_root" --subject "$subject" 2>&1)"; then
    printf '%s\n' "$checker_output" >&2
    fail "Commit $commit rejected; correct its task mapping and subject format"
  fi
  printf '%s\n' "$checker_output"
done <<< "$COMMITS"
printf '[commit-check] passed: %s authored commit subjects\n' "$COUNT"
