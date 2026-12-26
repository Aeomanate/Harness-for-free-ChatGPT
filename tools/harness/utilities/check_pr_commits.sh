#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${HARNESS_WORKSPACE_ROOT:-$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)}"
COMMIT_CHECKER="$SCRIPT_DIR/check_commit_message.sh"
RANGE=""
BASE_REF=""
MODE="auto"
SELF_TEST=0
usage(){ cat <<'USAGE'
Usage:
  check_pr_commits.sh --range BASE..HEAD [--base-ref CURRENT_BASE_REF] [--root REPO] [--mode auto|enforce|warn|ignore]
  check_pr_commits.sh --self-test
USAGE
}
fail(){ printf '[commit-check] ERROR: %s\n' "$*" >&2; printf '%s\n' '[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.' >&2; exit 1; }
task_repair_hint(){
  local commit="$1" subject="$2" task_title='' subtask_label=''
  if [[ "$subject" =~ ^\[([^]]+)\][[:space:]]+([^:]+): ]]; then
    task_title="${BASH_REMATCH[1]}"
    subtask_label="${BASH_REMATCH[2]}"
  fi
  printf '::error title=Missing task mapping::Commit %s has unresolved task metadata; see the task-repair hint in the CI log.\n' "$commit" >&2
  printf '[task-repair] HINT: preserve commit %s; do not amend or rewrite it.\n' "$commit" >&2
  printf '[task-repair] Add the exact missing task/subtask entry to its owning task README and commit that repair normally.\n' >&2
  printf '[task-repair] If ownership is ambiguous or the commit subject has no task prefix, append an exact SHA mapping with:\n' >&2
  printf '  bash %q --task %q --subtask %q --commit %q --reason %q --root %q\n' \
    "$SCRIPT_DIR/record_task_mapping.sh" \
    "${task_title:-<exact task title>}" \
    "${subtask_label:-<exact subtask label>}" \
    "$commit" \
    '<why this commit belongs to the selected task>' \
    "$ROOT" >&2
}
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --range) (($# >= 2)) || fail '--range requires BASE..HEAD'; RANGE="$2"; shift 2 ;;
    --base-ref) (($# >= 2)) || fail '--base-ref requires the current target branch ref'; BASE_REF="$2"; shift 2 ;;
    --mode) (($# >= 2)) || fail '--mode requires auto, enforce, warn or ignore'; MODE="$2"; shift 2 ;;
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
  base_ref_test="$tmp/current-base-ref"
  mkdir -p "$base_ref_test/.ai/tasks/01-current-base-exclusion"
  cat > "$base_ref_test/.ai/tasks/01-current-base-exclusion/README.md" <<'TASK'
# Current base exclusion

## Original request

Test exclusion of commits already reachable from the current target branch.

## Subtasks

- [ ] Validate feature-only commit | Validate the feature commit.
TASK
  git -C "$base_ref_test" init -q
  git -C "$base_ref_test" config user.name 'Harness Test'
  git -C "$base_ref_test" config user.email 'harness-test@example.invalid'
  git -C "$base_ref_test" add .ai/tasks/01-current-base-exclusion/README.md
  git -C "$base_ref_test" commit -q -m 'Initial base record'
  original_base="$(git -C "$base_ref_test" rev-parse HEAD)"
  primary_branch="$(git -C "$base_ref_test" branch --show-current)"
  git -C "$base_ref_test" checkout -q -b feature "$original_base"
  git -C "$base_ref_test" commit --allow-empty -q -m '[Current base exclusion] Validate feature-only commit: Keep task ownership'
  git -C "$base_ref_test" checkout -q "$primary_branch"
  git -C "$base_ref_test" commit --allow-empty -q -m 'Unformatted base-only commit'
  git -C "$base_ref_test" checkout -q feature
  git -C "$base_ref_test" -c core.editor=true merge --no-ff -q --no-edit "$primary_branch"
  current_head="$(git -C "$base_ref_test" rev-parse HEAD)"
  bash "$0" --root "$base_ref_test" --range "$original_base..$current_head" --base-ref "$primary_branch" >/dev/null || fail 'Self-test revalidated an unformatted commit already reachable from the current base'
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate second commit: Second range fixture'
  bash "$0" --root "$tmp" --range "$base..HEAD" >/dev/null || fail 'Self-test rejected a repeated subject inside the PR range despite valid task ownership'
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Validate first commit: Base baseline'
  bash "$0" --root "$tmp" --range "$base..HEAD" >/dev/null || fail 'Self-test rejected a subject repeated from base history despite valid task ownership'
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m 'Unformatted commit subject'
  invalid_sha="$(git -C "$tmp" rev-parse HEAD)"
  invalid_output="$(bash "$0" --root "$tmp" --range "$base..HEAD" 2>&1)" && fail 'Self-test accepted an invalid commit subject'
  grep -Fq '[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.' <<< "$invalid_output" || fail 'Self-test failure output omitted mandatory-reading guidance'
  grep -Fq '::error title=Missing task mapping::' <<< "$invalid_output" || fail 'Self-test failure output omitted the GitHub Actions error annotation'
  grep -Fq "[task-repair] HINT: preserve commit $invalid_sha" <<< "$invalid_output" || fail 'Self-test failure output omitted the exact missing-task commit SHA'
  grep -Fq 'record_task_mapping.sh' <<< "$invalid_output" || fail 'Self-test failure output omitted the task-mapping helper command'
  grep -Fq -- "--commit $invalid_sha" <<< "$invalid_output" || fail 'Self-test helper hint omitted the full commit SHA'
  git -C "$tmp" reset --hard -q "$valid_head"
  git -C "$tmp" commit --allow-empty -q -m '[PR commit range validation] Missing task item: Explain the exact helper arguments'
  missing_item_sha="$(git -C "$tmp" rev-parse HEAD)"
  missing_item_output="$(bash "$0" --root "$tmp" --range "$valid_head..HEAD" 2>&1)" && fail 'Self-test accepted a task-linked subject with a missing subtask'
  grep -Fq -- '--task PR\ commit\ range\ validation --subtask Missing\ task\ item' <<< "$missing_item_output" || fail 'Self-test helper hint omitted the parsed task title and subtask label'
  grep -Fq -- "--commit $missing_item_sha" <<< "$missing_item_output" || fail 'Self-test helper hint omitted the exact SHA for a missing subtask'

  history="$tmp/task-history"
  mkdir -p "$history/.ai/tasks/01-pr-commit-range-validation"
  cat > "$history/.ai/tasks/01-pr-commit-range-validation/README.md" <<'TASK'
# PR commit range validation

## Original request

Test task-label preservation through rename and archive.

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
  cat >> "$history/.ai/tasks/01-pr-commit-range-validation/README.md" <<'TASK'

- [ ] Archive task history | Preserve task title and subtask labels after archival.
TASK
  git -C "$history" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$history" commit -q -m '[PR commit range validation] Archive task history: Keep task identity after archival'
  mkdir -p "$history/.ai/tasks/archive"
  git -C "$history" mv .ai/tasks/01-pr-commit-range-validation .ai/tasks/archive/pr-commit-range-validation
  git -C "$history" commit -q -m '[PR commit range validation] Archive task history: Move completed task record'
  bash "$0" --root "$history" --range "$history_base..HEAD" >/dev/null || fail 'Self-test rejected a task record preserved under archive'
  historical="$tmp/historical-reconciliation"
  mkdir -p "$historical/.ai/tasks/01-pr-commit-range-validation"
  cat > "$historical/.ai/tasks/01-pr-commit-range-validation/README.md" <<'TASK'
# PR commit range validation

## Original request

Test exact SHA-specific historical reconciliation.

## Subtasks

- [ ] Record task baseline | Preserve original task identity.
TASK
  git -C "$historical" init -q
  git -C "$historical" config user.name 'Harness Test'
  git -C "$historical" config user.email 'harness-test@example.invalid'
  git -C "$historical" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$historical" commit -q -m 'Historical task baseline'
  historical_base="$(git -C "$historical" rev-parse HEAD)"
  git -C "$historical" commit --allow-empty -q -m 'Forgot task metadata in this commit'
  historical_commit="$(git -C "$historical" rev-parse HEAD)"
  cat >> "$historical/.ai/tasks/01-pr-commit-range-validation/README.md" <<TASK

- [x] Reconcile historical mapping | Preserve an earlier commit's original task reference.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| $historical_commit | PR commit range validation | Reconcile historical mapping | Preserve the existing subject without rewriting user-authored history. |
TASK
  git -C "$historical" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$historical" commit -q -m '[PR commit range validation] Reconcile historical mapping: Record exact SHA and original subtask'
  bash "$0" --root "$historical" --range "$historical_base..HEAD" >/dev/null || fail 'Self-test rejected a valid explicit historical commit mapping'
  bad_history="$tmp/bad-historical-reconciliation"
  git clone -q "$historical" "$bad_history"
  git -C "$bad_history" config user.name 'Harness Test'
  git -C "$bad_history" config user.email 'harness-test@example.invalid'
  sed -i "s/$historical_commit/1111111111111111111111111111111111111111/" "$bad_history/.ai/tasks/01-pr-commit-range-validation/README.md"
  printf '\n- [ ] Another late task item | Force an exact SHA mapping to disambiguate ownership.\n' >> "$bad_history/.ai/tasks/01-pr-commit-range-validation/README.md"
  git -C "$bad_history" add .ai/tasks/01-pr-commit-range-validation/README.md
  git -C "$bad_history" commit -q -m '[PR commit range validation] Reconcile historical mapping: Replace source SHA with invalid value'
  if bash "$0" --root "$bad_history" --range "$historical_base..HEAD" >/dev/null 2>&1; then fail 'Self-test accepted an incorrect historical commit SHA'; fi
  legacy="$tmp/legacy-policy"
  mkdir -p "$legacy/.ai/tasks/01-pr-commit-range-validation" "$legacy/.github/harness"
  cp "$tmp/.ai/tasks/01-pr-commit-range-validation/README.md" "$legacy/.ai/tasks/01-pr-commit-range-validation/README.md"
  cat > "$legacy/.github/harness/ci.json" <<'JSON'
{"schema_version":1,"adapter":"legacy-policy-fixture","commit_validation":{"integration_date":"2026-12-16T13:50:53Z","pre_integration_mode":"warn"},"fast":[],"full":[],"pr":[]}
JSON
  git -C "$legacy" init -q
  git -C "$legacy" config user.name 'Harness Test'
  git -C "$legacy" config user.email 'harness-test@example.invalid'
  git -C "$legacy" add .
  GIT_AUTHOR_DATE='2026-12-15T11:00:00Z' GIT_COMMITTER_DATE='2026-12-15T11:00:00Z' git -C "$legacy" commit -q -m '[PR commit range validation] Validate first commit: Legacy base'
  legacy_base="$(git -C "$legacy" rev-parse HEAD)"
  GIT_AUTHOR_DATE='2026-12-15T12:00:00Z' GIT_COMMITTER_DATE='2026-12-15T12:00:00Z' git -C "$legacy" commit --allow-empty -q -m 'Legacy unformatted subject'
  legacy_output="$(bash "$0" --root "$legacy" --range "$legacy_base..HEAD" --mode auto 2>&1)" || fail 'Self-test rejected a pre-integration commit in warning mode'
  grep -Fq 'WARNING: invalid commit subject accepted as warning-only' <<< "$legacy_output" || fail 'Self-test did not report the pre-integration warning'
  jq '.commit_validation.pre_integration_mode = "enforce"' "$legacy/.github/harness/ci.json" > "$legacy/config.tmp"
  mv "$legacy/config.tmp" "$legacy/.github/harness/ci.json"
  if bash "$0" --root "$legacy" --range "$legacy_base..HEAD" --mode auto >/dev/null 2>&1; then fail 'Self-test accepted an invalid pre-integration commit when enforcement was requested'; fi
  jq '.commit_validation.pre_integration_mode = "warn"' "$legacy/.github/harness/ci.json" > "$legacy/config.tmp"
  mv "$legacy/config.tmp" "$legacy/.github/harness/ci.json"
  GIT_AUTHOR_DATE='2026-12-16T13:50:53Z' GIT_COMMITTER_DATE='2026-12-16T13:50:53Z' git -C "$legacy" commit --allow-empty -q -m 'Unformatted commit on integration boundary'
  if bash "$0" --root "$legacy" --range "$legacy_base..HEAD" --mode auto >/dev/null 2>&1; then fail 'Self-test accepted an invalid commit at the integration timestamp'; fi
  legacy_no_tasks="$tmp/legacy-no-task-tree"
  mkdir -p "$legacy_no_tasks/.github/harness"
  cat > "$legacy_no_tasks/.github/harness/ci.json" <<'JSON'
{"schema_version":1,"adapter":"legacy-no-task-tree-fixture","commit_validation":{"integration_date":"2026-12-16T13:50:53Z","pre_integration_mode":"warn"},"fast":[],"full":[],"pr":[]}
JSON
  git -C "$legacy_no_tasks" init -q
  git -C "$legacy_no_tasks" config user.name 'Harness Test'
  git -C "$legacy_no_tasks" config user.email 'harness-test@example.invalid'
  printf 'base without task records\n' > "$legacy_no_tasks/seed"
  git -C "$legacy_no_tasks" add .
  GIT_AUTHOR_DATE='2026-12-15T11:00:00Z' GIT_COMMITTER_DATE='2026-12-15T11:00:00Z' git -C "$legacy_no_tasks" commit -q -m 'Legacy base without task records'
  legacy_no_tasks_base="$(git -C "$legacy_no_tasks" rev-parse HEAD)"
  GIT_AUTHOR_DATE='2026-12-15T12:00:00Z' GIT_COMMITTER_DATE='2026-12-15T12:00:00Z' git -C "$legacy_no_tasks" commit --allow-empty -q -m 'Legacy commit before task records'
  legacy_no_task_commit="$(git -C "$legacy_no_tasks" rev-parse HEAD)"
  mkdir -p "$legacy_no_tasks/.ai/tasks/01-legacy-task-tree"
  cat > "$legacy_no_tasks/.ai/tasks/01-legacy-task-tree/README.md" <<'TASK'
# Legacy task-tree compatibility

## Original request

Test task ownership repair for commits created before task records existed.

## Subtasks

- [ ] Capture task record | Add task metadata after the historical commit.
- [ ] Reconcile historical mapping | Preserve the pre-task-tree commit by exact SHA.
TASK
  git -C "$legacy_no_tasks" add .ai/tasks/01-legacy-task-tree/README.md
  git -C "$legacy_no_tasks" commit -q -m '[Legacy task-tree compatibility] Capture task record: Add task metadata after historical commit'
  legacy_no_tasks_output="$(bash "$0" --root "$legacy_no_tasks" --range "$legacy_no_tasks_base..HEAD" --mode auto 2>&1)" || fail 'Self-test rejected a pre-integration commit without a task tree in warning mode'
  grep -Fq 'no .ai/tasks tree' <<< "$legacy_no_tasks_output" || fail 'Self-test did not report the missing legacy task tree'
  grep -Fq 'WARNING: invalid commit subject accepted as warning-only' <<< "$legacy_no_tasks_output" || fail 'Self-test did not apply the configured legacy warning policy'
  jq '.commit_validation.pre_integration_mode = "enforce"' "$legacy_no_tasks/.github/harness/ci.json" > "$legacy_no_tasks/config.tmp"
  mv "$legacy_no_tasks/config.tmp" "$legacy_no_tasks/.github/harness/ci.json"
  strict_no_task_output="$(bash "$0" --root "$legacy_no_tasks" --range "$legacy_no_tasks_base..HEAD" --mode auto 2>&1)" && fail 'Self-test accepted an unresolved pre-integration commit without a task tree under enforce mode'
  grep -Fq -- "--commit $legacy_no_task_commit" <<< "$strict_no_task_output" || fail 'Self-test omitted the full SHA repair hint for a strict missing-task-tree commit'
  cat >> "$legacy_no_tasks/.ai/tasks/01-legacy-task-tree/README.md" <<TASK

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| $legacy_no_task_commit | Legacy task-tree compatibility | Reconcile historical mapping | The commit predates task records; preserve its exact identity without rewriting history. |
TASK
  git -C "$legacy_no_tasks" add .ai/tasks/01-legacy-task-tree/README.md
  git -C "$legacy_no_tasks" commit -q -m '[Legacy task-tree compatibility] Reconcile historical mapping: Map the pre-task-tree commit by SHA'
  repaired_no_task_output="$(bash "$0" --root "$legacy_no_tasks" --range "$legacy_no_tasks_base..HEAD" --mode auto 2>&1)" || fail 'Self-test rejected an exact late SHA mapping for a commit without a task tree'
  grep -Fq 'ownership resolved from current PR-head task history' <<< "$repaired_no_task_output" || fail 'Self-test did not report successful late task-history resolution'
  merge_only="$tmp/merge-only"
  mkdir -p "$merge_only/.ai/tasks"
  printf '# Merge-only fixture tasks\n' > "$merge_only/.ai/tasks/README.md"
  git -C "$merge_only" init -q
  git -C "$merge_only" config user.name 'Harness Test'
  git -C "$merge_only" config user.email 'harness-test@example.invalid'
  printf 'base\n' > "$merge_only/seed"
  git -C "$merge_only" add seed
  git -C "$merge_only" commit -q -m 'Merge-only range ancestor'
  git -C "$merge_only" commit --allow-empty -q -m 'Merge-only range base'
  sync_base="$(git -C "$merge_only" rev-parse HEAD)"
  sync_ancestor="$(git -C "$merge_only" rev-parse "$sync_base^")"
  sync_tree="$(git -C "$merge_only" rev-parse "$sync_base^{tree}")"
  sync_head="$(printf 'Merge-only synchronization fixture\n' | git -C "$merge_only" commit-tree "$sync_tree" -p "$sync_base" -p "$sync_ancestor")"
  bash "$0" --root "$merge_only" --range "$sync_base..$sync_head" >/dev/null || fail 'Self-test rejected a merge-only synchronization range'
  if bash "$0" --root "$merge_only" --range "$sync_base..$sync_base" >/dev/null 2>&1; then fail 'Self-test accepted a genuinely empty commit range'; fi
  automation="$tmp/github-actions-automation"
  mkdir -p "$automation/.ai/tasks/01-automation-fixture"
  cat > "$automation/.ai/tasks/01-automation-fixture/README.md" <<'TASK'
# Automation fixture

## Original request

Verify the narrow exemption for CI-generated one-shot request commits.

## Subtasks

- [ ] Validate fixture | Keep a valid task tree for commit-range tests.
TASK
  git -C "$automation" init -q
  git -C "$automation" config user.name 'Harness Test'
  git -C "$automation" config user.email 'harness-test@example.invalid'
  git -C "$automation" add .ai/tasks/01-automation-fixture/README.md
  git -C "$automation" commit -q -m '[Automation fixture] Validate fixture: Create task history'
  automation_base="$(git -C "$automation" rev-parse HEAD)"
  GIT_AUTHOR_NAME='github-actions[bot]' \
  GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com' \
  GIT_COMMITTER_NAME='GitHub' \
  GIT_COMMITTER_EMAIL='noreply@github.com' \
    git -C "$automation" commit --allow-empty -q -m '[skip ci] ci: consume one-shot repository snapshot request'
  GIT_AUTHOR_NAME='github-actions[bot]' \
  GIT_AUTHOR_EMAIL='41898282+github-actions[bot]@users.noreply.github.com' \
  GIT_COMMITTER_NAME='GitHub' \
  GIT_COMMITTER_EMAIL='noreply@github.com' \
    git -C "$automation" commit --allow-empty -q -m '[skip ci] ci: consume one-shot release archive trigger'
  automation_output="$(bash "$0" --root "$automation" --range "$automation_base..HEAD" 2>&1)" || fail 'Self-test rejected exact GitHub Actions one-shot request commits'
  grep -Fq 'skipped exact GitHub Actions one-shot request commit' <<< "$automation_output" || fail 'Self-test did not report the exact automation exemption'
  automation_base="$(git -C "$automation" rev-parse HEAD)"
  git -C "$automation" -c user.name='Human Author' -c user.email='human@example.invalid' \
    commit --allow-empty -q -m '[skip ci] ci: consume one-shot repository snapshot request'
  if bash "$0" --root "$automation" --range "$automation_base..HEAD" >/dev/null 2>&1; then
    fail 'Self-test accepted a user-authored commit with the automation subject'
  fi
  printf '[commit-check] self-test passed (15 range/integration scenarios, 2 task-repair hints, and 2 automation-identity cases).\n'
  exit 0
fi
[[ -n "$RANGE" ]] || { usage >&2; fail '--range is required'; }
case "$MODE" in auto|enforce|warn|ignore) ;; *) fail "invalid mode: $MODE (expected auto, enforce, warn or ignore)" ;; esac
if [[ "$MODE" == ignore ]]; then
  printf '[commit-check] commit-subject validation explicitly ignored by caller\n'
  exit 0
fi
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
if [[ -n "$BASE_REF" ]]; then
  BASE_REF_COMMIT="$(git -C "$ROOT" rev-parse --verify "$BASE_REF^{commit}")" || fail "Current base ref is not a commit: $BASE_REF"
  printf '[commit-check] exclude commits already reachable from current base %s (%s)\n' "$BASE_REF" "$(cut -c1-12 <<< "$BASE_REF_COMMIT")"
  ALL_COMMITS="$(git -C "$ROOT" rev-list --reverse "$HEAD" --not "$BASE_REF_COMMIT")" || fail "Unable to enumerate commits unique to $HEAD against $BASE_REF"
  COMMITS="$(git -C "$ROOT" rev-list --no-merges --reverse "$HEAD" --not "$BASE_REF_COMMIT")" || fail "Unable to enumerate authored commits unique to $HEAD against $BASE_REF"
else
  BASE_REF_COMMIT="$BASE"
  ALL_COMMITS="$(git -C "$ROOT" rev-list --reverse "$BASE..$HEAD")" || fail "Unable to enumerate commit range: $BASE..$HEAD"
  COMMITS="$(git -C "$ROOT" rev-list --no-merges --reverse "$BASE..$HEAD")" || fail "Unable to enumerate authored commits: $BASE..$HEAD"
fi
MERGE_ONLY=0
[[ -n "$COMMITS" ]] || MERGE_ONLY=1
INTEGRATION_DATE=""
PRE_INTEGRATION_MODE="warn"
if [[ "$MODE" == auto && -f "$ROOT/.github/harness/ci.json" ]]; then
  command -v jq >/dev/null 2>&1 || fail 'jq is required to read .github/harness/ci.json'
  CONFIG="$ROOT/.github/harness/ci.json"
  [[ -f "$CONFIG" && ! -L "$CONFIG" ]] || fail 'consumer CI config must be a regular non-symlink file'
  jq -e 'type == "object"' "$CONFIG" >/dev/null || fail 'consumer CI config must be a JSON object'
  INTEGRATION_DATE="$(jq -r '.commit_validation.integration_date // empty' "$CONFIG")"
  PRE_INTEGRATION_MODE="$(jq -r '.commit_validation.pre_integration_mode // "warn"' "$CONFIG")"
  [[ "$PRE_INTEGRATION_MODE" == warn || "$PRE_INTEGRATION_MODE" == enforce ]] || fail "invalid commit_validation.pre_integration_mode: $PRE_INTEGRATION_MODE (expected warn or enforce)"
  if [[ -n "$INTEGRATION_DATE" ]]; then
    [[ "$INTEGRATION_DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$ ]] || fail 'commit_validation.integration_date must be UTC RFC3339 (YYYY-MM-DDTHH:MM:SSZ)'
    INTEGRATION_EPOCH="$(date -u -d "$INTEGRATION_DATE" +%s 2>/dev/null)" || fail "invalid commit_validation.integration_date: $INTEGRATION_DATE"
    [[ "$(date -u -d "@$INTEGRATION_EPOCH" +%Y-%m-%dT%H:%M:%SZ)" == "$INTEGRATION_DATE" ]] || fail "invalid commit_validation.integration_date: $INTEGRATION_DATE"
  fi
fi
if [[ "$MODE" == auto ]]; then
  if [[ -n "$INTEGRATION_DATE" ]]; then
    printf '[commit-check] automatic policy: integration=%s pre-integration=%s\n' "$INTEGRATION_DATE" "$PRE_INTEGRATION_MODE"
  else
    printf '[commit-check] automatic policy: no integration timestamp; enforce all commits\n'
  fi
else
  printf '[commit-check] explicit policy override: %s\n' "$MODE"
fi
[[ -n "$ALL_COMMITS" ]] || fail "No commits found in $BASE..$HEAD"
if ((MERGE_ONLY)); then
  MERGE_COUNT="$(wc -w <<< "$ALL_COMMITS" | tr -d ' ')"
  printf '[commit-check] passed: PR range contains %s merge commit(s) and no authored commits; subject validation not applicable\n' "$MERGE_COUNT"
  exit 0
fi
COUNT="$(wc -w <<< "$COMMITS" | tr -d ' ')"
TASK_ROOT="$(mktemp -d)"
HEAD_TASK_ROOT="$TASK_ROOT/head-history"
mkdir -p "$HEAD_TASK_ROOT"
printf '[commit-check] load current PR-head task history for explicit SHA mappings\n'
if ! git -C "$ROOT" archive "$HEAD" .ai/tasks | tar -x -C "$HEAD_TASK_ROOT"; then
  fail "Unable to extract task history from PR head $HEAD"
fi
[[ -d "$HEAD_TASK_ROOT/.ai/tasks" ]] || fail "PR head $HEAD has no task records"
SEEN_SUBJECTS="$(mktemp)"
trap 'rm -rf -- "$TASK_ROOT"; rm -f -- "$SEEN_SUBJECTS"' EXIT
printf '[commit-check] validating %s authored commits in %s..%s (merge commits excluded)\n' "$COUNT" "$(cut -c1-12 <<< "$BASE")" "$(cut -c1-12 <<< "$HEAD")"
ENFORCED=0
WARNED=0
AUTOMATED=0
BASE_SUBJECTS="$(mktemp)"
git -C "$ROOT" log "$BASE_REF_COMMIT" --format=%s > "$BASE_SUBJECTS" || fail 'Unable to inspect base commit subjects'
while IFS= read -r commit; do
  subject="$(git -C "$ROOT" show -s --format=%s "$commit")"
  author_date="$(git -C "$ROOT" show -s --format=%aI "$commit")"
  author_name="$(git -C "$ROOT" show -s --format=%an "$commit")"
  author_email="$(git -C "$ROOT" show -s --format=%ae "$commit")"
  committer_name="$(git -C "$ROOT" show -s --format=%cn "$commit")"
  committer_email="$(git -C "$ROOT" show -s --format=%ce "$commit")"
  [[ -n "$subject" && -n "$author_date" ]] || fail "Commit $commit has an empty subject or author date"
  if [[ "$author_name" == "github-actions[bot]" \
    && "$author_email" == "41898282+github-actions[bot]@users.noreply.github.com" \
    && "$committer_name" == "GitHub" \
    && "$committer_email" == "noreply@github.com" \
    && "$subject" =~ ^\[skip\ ci\]\ ci:\ consume\ one-shot\ (repository\ snapshot\ request|release\ archive\ trigger)$ ]]; then
    AUTOMATED=$((AUTOMATED+1))
    printf '[commit-check] skipped exact GitHub Actions one-shot request commit %s\n' "$(cut -c1-12 <<< "$commit")"
    continue
  fi
  is_legacy=0
  warning_only=0
  if [[ "$MODE" == warn ]]; then warning_only=1; fi
  if [[ "$MODE" == auto && -n "$INTEGRATION_DATE" ]]; then
    author_epoch="$(date -u -d "$author_date" +%s 2>/dev/null)" || fail "Cannot parse author date for $commit: $author_date"
    if (( author_epoch < INTEGRATION_EPOCH )); then
      is_legacy=1
      [[ "$PRE_INTEGRATION_MODE" == warn ]] && warning_only=1
    fi
  fi
  if grep -Fqx -- "$subject" "$SEEN_SUBJECTS"; then
    printf '[commit-check] WARNING: duplicate commit subject %s %s; task ownership will still be validated\n' "$(cut -c1-12 <<< "$commit")" "$subject"
  fi
  if grep -Fqx -- "$subject" "$BASE_SUBJECTS"; then
    printf '[commit-check] WARNING: commit subject already exists in base history %s %s; task ownership will still be validated\n' "$(cut -c1-12 <<< "$commit")" "$subject"
  fi
  printf '%s\n' "$subject" >> "$SEEN_SUBJECTS"
  printf '[commit-check] %s %s %s\n' "$(cut -c1-12 <<< "$commit")" "$author_date" "$subject"
  commit_task_root="$TASK_ROOT/$(cut -c1-12 <<< "$commit")"
  mkdir -p "$commit_task_root"
  missing_task_tree=0
  if git -C "$ROOT" cat-file -e "$commit:.ai/tasks" 2>/dev/null; then
    if ! git -C "$ROOT" archive "$commit" .ai/tasks | tar -x -C "$commit_task_root"; then
      fail "Unable to extract task records from commit $commit"
    fi
    [[ -d "$commit_task_root/.ai/tasks" ]] || fail "Commit $commit has no task records in its tree"
  else
    missing_task_tree=1
    commit_task_root="$HEAD_TASK_ROOT"
    printf '[commit-check] WARNING: commit %s has no .ai/tasks tree; checking current PR-head task history\n' "$(cut -c1-12 <<< "$commit")"
  fi
  if ! checker_output="$(bash "$COMMIT_CHECKER" --root "$commit_task_root" --subject "$subject" --history-root "$HEAD_TASK_ROOT" --commit "$commit" 2>&1)"; then
    printf '%s\n' "$checker_output" >&2
    if grep -Eiq 'Subject must be task-linked|No exact backlog item|Ambiguous task ownership|Ambiguous late task reconciliation|No unique SHA-specific historical mapping|Ambiguous SHA-specific task mapping|Legacy overlength task label requires' <<< "$checker_output"; then
      task_repair_hint "$commit" "$subject"
    fi
    if (( warning_only )); then
      WARNED=$((WARNED+1))
      printf '[commit-check] WARNING: invalid commit subject accepted as warning-only %s\n' "$(cut -c1-12 <<< "$commit")"
      continue
    fi
    fail "Commit $commit rejected; correct its task mapping and subject format"
  fi
  printf '%s\n' "$checker_output"
  if (( missing_task_tree )); then
    WARNED=$((WARNED+1))
    printf '[commit-check] WARNING: task ownership resolved from current PR-head task history %s\n' "$(cut -c1-12 <<< "$commit")"
  else
    ENFORCED=$((ENFORCED+1))
  fi
done <<< "$COMMITS"
rm -f "$BASE_SUBJECTS"
if ((WARNED)); then
  printf '[commit-check] WARNING: %s commit(s) are warning-only; enforced=%s automated=%s\n' "$WARNED" "$ENFORCED" "$AUTOMATED"
else
  printf '[commit-check] passed: %s authored commit subjects; automated=%s\n' "$ENFORCED" "$AUTOMATED"
fi
