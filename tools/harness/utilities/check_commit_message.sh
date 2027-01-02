#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${HARNESS_WORKSPACE_ROOT:-$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)}"
SUBJECT=""
MESSAGE_FILE=""
HISTORY_ROOT=""
COMMIT_SHA=""
SELF_TEST=0
usage(){ cat <<'USAGE'
Usage:
  check_commit_message.sh --subject SUBJECT [--root REPO]
  check_commit_message.sh --message-file FILE [--root REPO]
  check_commit_message.sh --subject SUBJECT --root COMMIT_TASK_TREE --history-root HEAD_TASK_TREE --commit FULL_SHA
  check_commit_message.sh --self-test
USAGE
}
fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
words(){ awk '{ for (i=1; i<=NF; i++) n++; } END { print n+0 }' <<< "$1"; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --subject) (($# >= 2)) || fail '--subject requires text'; SUBJECT="$2"; shift 2 ;;
    --message-file) (($# >= 2)) || fail '--message-file requires a path'; MESSAGE_FILE="$2"; shift 2 ;;
    --history-root) (($# >= 2)) || fail '--history-root requires a path'; HISTORY_ROOT="$2"; shift 2 ;;
    --commit) (($# >= 2)) || fail '--commit requires a full commit SHA'; COMMIT_SHA="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown option: $1" ;;
  esac
done
if ((SELF_TEST)); then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/.ai/tasks/01-commit-message-validation"
  cat > "$tmp/.ai/tasks/01-commit-message-validation/README.md" <<'BACKLOG'
# Commit message validation

## Original request

Test task-folder parsing.

## Subtasks

- [ ] Commit subject checker | Validate exact backlog labels and subject limits.
- [x] Optional commit hook | Install only by explicit local configuration.
- [ ] Eight word item label has exactly eight words | Boundary fixture.
BACKLOG
  run_ok(){ local root="$tmp"; if [[ "${2:-}" == "--root" ]]; then root="$3"; fi; bash "$0" --root "$root" --subject "$1" >/dev/null; }
  run_bad(){ local root="$tmp"; if [[ "${2:-}" == "--root" ]]; then root="$3"; fi; if bash "$0" --root "$root" --subject "$1" >/dev/null 2>&1; then return 1; else return 0; fi; }
  run_ok '[Commit message validation] Commit subject checker: Reject raw placeholders and enforce word limits' || fail 'Self-test rejected a valid subject'
  run_ok '[Commit message validation] Optional commit hook: Add opt-in local hook' || fail 'Self-test rejected a valid alternate label'
  run_ok '[Commit message validation] Eight word item label has exactly eight words: one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen' || fail 'Self-test rejected valid word-limit boundaries'
  printf '%s\n' '[Commit message validation] Optional commit hook: Add opt-in local hook' 'Body text is not counted.' > "$tmp/message.txt"
  bash "$0" --root "$tmp" --message-file "$tmp/message.txt" >/dev/null || fail 'Self-test rejected a valid message file'
  run_bad '[Original task] Backlog item: concise implementation detail' || fail 'Self-test accepted the raw template'
  run_bad '[Original task] Commit subject checker: Add a concise change' || fail 'Self-test accepted the placeholder task title'
  run_ok '[Commit message validation] Commit subject checker: Preserve original task metadata in history' || fail 'Self-test rejected ordinary original-task wording in a valid detail'
  run_ok '[Commit message validation] Commit subject checker: Reject placeholder-only request text' || fail 'Self-test rejected a descriptive hyphenated placeholder compound'
  run_ok '[Commit message validation] Commit subject checker: Map the preserved historical placeholder subject' || fail 'Self-test rejected descriptive placeholder wording'
  run_bad '[Commit message validation] Commit subject checker: Replace this placeholder' || fail 'Self-test accepted an unresolved placeholder phrase'
  run_bad '[Commit message validation] Commit subject checker: Use placeholder text' || fail 'Self-test accepted generic placeholder text'
  run_bad '[Commit message validation] Commit subject checker: placeholder' || fail 'Self-test accepted a standalone placeholder token'
  run_bad '[Commit message validation] Unknown item: Add a checker' || fail 'Self-test accepted a missing backlog item'
  evidence_fixture="$tmp/validation-evidence-task"
  mkdir -p "$evidence_fixture/.ai/tasks/01-task-and-ci-evidence"
  cat > "$evidence_fixture/.ai/tasks/01-task-and-ci-evidence/README.md" <<'TASK'
# Task and CI evidence

## Original request

Keep validation evidence linked without weakening task ownership.

## Subtasks

- [ ] Refresh exact-head validation record | Link the immutable CI report from the PR.
TASK
  run_ok '[Task and CI evidence] Refresh exact-head validation record: Link immutable validation report' --root "$evidence_fixture" || fail 'Self-test rejected the exact task label for validation evidence'
  run_bad '[Task and CI evidence] Record final exact-head validation: Record the latest CI result' --root "$evidence_fixture" || fail 'Self-test accepted the generic evidence label that caused the Docs PR failures'
  run_bad '[Task and CI evidence] Record final exact-head validation' --root "$evidence_fixture" || fail 'Self-test accepted the malformed evidence subject missing the required colon and detail'
  run_bad '[Commit message validation] Commit subject checker: TODO replace this placeholder' || fail 'Self-test accepted a TODO placeholder'
  run_bad '[Commit message validation] Commit subject checker: This detail contains sixteen words and must fail the commit subject validation check every time today' || fail 'Self-test accepted an overlong detail'
  run_bad '[Commit message validation] Optional commit hook label with several additional words included: Add hook' || fail 'Self-test accepted an overlong backlog label'
  historical="$tmp/historical"
  commit_tree="$tmp/historical-commit"
  mkdir -p "$historical/.ai/tasks/01-history" "$commit_tree/.ai/tasks/01-history"
  cat > "$commit_tree/.ai/tasks/01-history/README.md" <<'TASK'
# Historical mapping validation

## Original request

Test an explicit historical task mapping.

## Subtasks

- [ ] Record current task | Keep the current subtask label.
TASK
  cat > "$historical/.ai/tasks/01-history/README.md" <<'TASK'
# Historical mapping validation

## Original request

Test an explicit historical task mapping.

## Subtasks

- [ ] Record current task | Keep the current subtask label.
- [x] Restore historical mapping | Reconcile an existing commit without rewriting history.
- [x] Canonical historical mapping item | Canonical subtask used by the exact SHA mapping.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 0000000000000000000000000000000000000000 | Historical mapping validation | Canonical historical mapping item | Preserve an existing commit's original task reference. |
TASK
  bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Restore historical mapping: Keep existing commit traceable' --history-root "$historical" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected a valid SHA-specific historical mapping'
  invalid_mapping="$tmp/invalid-canonical-item"
  cp -a "$historical" "$invalid_mapping"
  sed -i 's/^| 0000000000000000000000000000000000000000 | Historical mapping validation | Canonical historical mapping item |/| 0000000000000000000000000000000000000000 | Historical mapping validation | Missing canonical task item |/' "$invalid_mapping/.ai/tasks/01-history/README.md"
  if bash "$0" --root "$commit_tree" --subject '[Legacy shortened task title] Unknown historical label: Keep existing commit traceable' --history-root "$invalid_mapping" --commit 0000000000000000000000000000000000000000 >/dev/null 2>&1; then fail 'Self-test accepted a SHA mapping to a nonexistent canonical task item'; fi
  bash "$0" --root "$commit_tree" --subject 'Forgot task metadata in this commit' --history-root "$historical" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected an exact SHA task repair for a commit with no task subject'
  late_history="$tmp/late-task-reconciliation"
  cp -a "$historical" "$late_history"
  sed -i '/^- \[x\] Canonical historical mapping item |/d' "$late_history/.ai/tasks/01-history/README.md"
  awk '/^## Historical commit mappings[[:space:]]*$/ { exit } { print }' "$late_history/.ai/tasks/01-history/README.md" > "$late_history/task.tmp"
  mv "$late_history/task.tmp" "$late_history/.ai/tasks/01-history/README.md"
  bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Restore historical mapping: Keep existing commit traceable' --history-root "$late_history" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected a task item appended later without a per-SHA alias row'
  bash "$0" --root "$commit_tree" --subject 'Forgot task metadata in this commit' --history-root "$late_history" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected a uniquely appended task entry for a subjectless commit'
  ambiguous_late="$tmp/ambiguous-late-task-reconciliation"
  cp -a "$late_history" "$ambiguous_late"
  printf '\n- [ ] Another late task item | This makes subjectless ownership ambiguous.\n' >> "$ambiguous_late/.ai/tasks/01-history/README.md"
  if bash "$0" --root "$commit_tree" --subject 'Forgot task metadata in this commit' --history-root "$ambiguous_late" --commit 0000000000000000000000000000000000000000 >/dev/null 2>&1; then fail 'Self-test accepted ambiguous late task ownership without an exact SHA mapping'; fi
  cat >> "$ambiguous_late/.ai/tasks/01-history/README.md" <<'TASK'

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 0000000000000000000000000000000000000000 | Historical mapping validation | Restore historical mapping | Resolve ambiguous late task ownership. |
TASK
  bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Restore historical mapping: Keep existing commit traceable' --history-root "$ambiguous_late" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected an exact SHA mapping that resolves ambiguous late task ownership'
  # Exact SHA mappings must short-circuit the expensive late-task reconciliation scan.
  find_probe="$tmp/find-probe"
  find_bin="$tmp/find-bin"
  mkdir -p "$find_bin"
  real_find="$(command -v find)"
  cat > "$find_bin/find" <<'FIND'
#!/usr/bin/env bash
printf 'find\n' >> "$FIND_PROBE_LOG"
exec "$REAL_FIND" "$@"
FIND
  chmod +x "$find_bin/find"
  FIND_PROBE_LOG="$find_probe" REAL_FIND="$real_find" PATH="$find_bin:$PATH" \
    bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Preserve the exact owner' \
      --history-root "$ambiguous_late" --commit "$ambiguous_sha" >/dev/null || fail 'Self-test rejected an exact SHA mapping before late-task reconciliation'
  [[ "$(wc -l < "$find_probe" | tr -d ' ')" == 1 ]] || fail 'Exact SHA mapping did not short-circuit the late-task reconciliation scan'
  bash "$0" --root "$commit_tree" --subject '[Legacy shortened task title] Restore historical mapping: Keep existing commit traceable' --history-root "$ambiguous_late" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected a SHA mapping for a shortened historical task title'
  bash "$0" --root "$commit_tree" --subject '[Legacy shortened task title] Wrong historical label: Keep existing commit traceable' --history-root "$ambiguous_late" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected an exact SHA mapping when the legacy subtask label differs'
  task_present_commit_tree="$tmp/task-present-commit-tree"
  cp -a "$commit_tree" "$task_present_commit_tree"
  printf '\n- [ ] Restore historical mapping | Reconcile an existing commit without rewriting history.\n- [ ] Canonical historical mapping item | Canonical subtask used by the exact SHA mapping.\n' >> "$task_present_commit_tree/.ai/tasks/01-history/README.md"
  if bash "$0" --root "$task_present_commit_tree" --subject 'Forgot task metadata in this commit' --history-root "$historical" --commit 1111111111111111111111111111111111111111 >/dev/null 2>&1; then fail 'Self-test accepted an unrecorded historical commit SHA without a late task entry'; fi
  bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Unknown historical label: Keep existing commit traceable' --history-root "$historical" --commit 0000000000000000000000000000000000000000 >/dev/null || fail 'Self-test rejected a SHA mapping to a canonical subtask when the legacy label differs'
  if bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Restore historical mapping: Keep existing commit traceable' --history-root "$historical" --commit 0000 >/dev/null 2>&1; then fail 'Self-test accepted a malformed historical commit SHA'; fi
  printf '\n- [ ] Another late task item | Force SHA mapping validation for duplicate rows.\n' >> "$historical/.ai/tasks/01-history/README.md"
  cat >> "$historical/.ai/tasks/01-history/README.md" <<'TASK'
| 0000000000000000000000000000000000000000 | Historical mapping validation | Restore historical mapping | Duplicate mapping must be rejected. |
TASK
  if bash "$0" --root "$commit_tree" --subject 'Forgot task metadata in this commit' --history-root "$historical" --commit 0000000000000000000000000000000000000000 >/dev/null 2>&1; then fail 'Self-test accepted duplicate historical mapping rows'; fi
  duplicate_root="$tmp/duplicate-task-root"
  mkdir -p "$duplicate_root/.ai/tasks/01-first" "$duplicate_root/.ai/tasks/02-second"
  cat > "$duplicate_root/.ai/tasks/01-first/README.md" <<'TASK'
# Duplicate task ownership

## Original request

Test ambiguous task ownership.

## Subtasks

- [ ] Record current task | Keep the current subtask label.
TASK
  cp "$duplicate_root/.ai/tasks/01-first/README.md" "$duplicate_root/.ai/tasks/02-second/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject ambiguous ownership' >/dev/null 2>&1; then fail 'Self-test accepted duplicate task/subtask ownership'; fi
  ambiguous_sha=3333333333333333333333333333333333333333
  ambiguous_history="$tmp/ambiguous-task-history"
  mkdir -p "$ambiguous_history/.ai/tasks/01-canonical"
  cat > "$ambiguous_history/.ai/tasks/01-canonical/README.md" <<'TASK'
# Duplicate task ownership

## Original request

Preserve an existing commit with duplicate task rows.

## Subtasks

- [x] Record current task | Keep the current subtask label.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 3333333333333333333333333333333333333333 | Duplicate task ownership | Record current task | Preserve the exact owner without rewriting history. |
TASK
  bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Preserve the exact owner without rewriting history' --history-root "$ambiguous_history" --commit "$ambiguous_sha" >/dev/null || fail 'Self-test rejected an ambiguous prefixed subject with one exact SHA mapping'
  pr161_sha=158e08dcebcb39fa9bfc9ab45722608f50134ea5
  pr161_task='Load Harness event router from pinned workflow source'
  pr161_item='Record PR allocation'
  pr161_root="$tmp/pr161-original-commit-tree"
  pr161_history="$tmp/pr161-current-task-history"
  mkdir -p "$pr161_root/.ai/tasks/01-original" "$pr161_history/.ai/tasks/01-canonical"
  cat > "$pr161_root/.ai/tasks/01-original/README.md" <<'TASK'
# Load Harness event router from pinned workflow source

## Original request

Preserve the exact original consumer CI failure and fix.

## Subtasks

- [x] Record PR allocation | Link the active draft PR before exact-head validation.
- [x] Record PR allocation | Link the active draft PR before exact-head validation.
TASK
  cat > "$pr161_history/.ai/tasks/01-canonical/README.md" <<'TASK'
# Load Harness event router from pinned workflow source

## Original request

Preserve the exact original consumer CI failure and fix.

## Subtasks

- [x] Record PR allocation | Link the active draft PR before exact-head validation.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 158e08dcebcb39fa9bfc9ab45722608f50134ea5 | Load Harness event router from pinned workflow source | Record PR allocation | Preserve the original PR-allocation commit without rewriting history. |
TASK
  bash "$0" --root "$pr161_root" --subject '[Load Harness event router from pinned workflow source] Record PR allocation: link the active draft PR' --history-root "$pr161_history" --commit "$pr161_sha" >/dev/null || fail 'Self-test rejected the preserved PR #161 historical commit with its exact SHA mapping'
  ambiguous_missing="$tmp/ambiguous-task-history-missing"
  cp -a "$ambiguous_history" "$ambiguous_missing"
  awk '/^## Historical commit mappings[[:space:]]*$/ { exit } { print }' "$ambiguous_missing/.ai/tasks/01-canonical/README.md" > "$ambiguous_missing/task.tmp"
  mv "$ambiguous_missing/task.tmp" "$ambiguous_missing/.ai/tasks/01-canonical/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject missing SHA mapping' --history-root "$ambiguous_missing" --commit "$ambiguous_sha" >/dev/null 2>&1; then fail 'Self-test accepted ambiguous ownership without an exact SHA mapping'; fi
  ambiguous_duplicate="$tmp/ambiguous-task-history-duplicate"
  cp -a "$ambiguous_history" "$ambiguous_duplicate"
  printf '%s\n' '| 3333333333333333333333333333333333333333 | Duplicate task ownership | Record current task | Duplicate mapping must fail. |' >> "$ambiguous_duplicate/.ai/tasks/01-canonical/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject duplicate SHA mappings' --history-root "$ambiguous_duplicate" --commit "$ambiguous_sha" >/dev/null 2>&1; then fail 'Self-test accepted duplicate exact SHA mapping rows'; fi
  ambiguous_wrong="$tmp/ambiguous-task-history-wrong-item"
  cp -a "$ambiguous_history" "$ambiguous_wrong"
  sed -i 's/| Record current task | Preserve/| Wrong task item | Preserve/' "$ambiguous_wrong/.ai/tasks/01-canonical/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject mismatched SHA mapping' --history-root "$ambiguous_wrong" --commit "$ambiguous_sha" >/dev/null 2>&1; then fail 'Self-test accepted an exact SHA mapping to a different task item'; fi
  ambiguous_wrong_task="$tmp/ambiguous-task-history-wrong-title"
  cp -a "$ambiguous_history" "$ambiguous_wrong_task"
  sed -i 's/| Duplicate task ownership | Record current task |/| Different task title | Record current task |/' "$ambiguous_wrong_task/.ai/tasks/01-canonical/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject mismatched task title' --history-root "$ambiguous_wrong_task" --commit "$ambiguous_sha" >/dev/null 2>&1; then fail 'Self-test accepted a mapping whose task title differs from its record heading'; fi
  ambiguous_conflict="$tmp/ambiguous-task-history-conflicting"
  cp -a "$ambiguous_history" "$ambiguous_conflict"
  printf '%s\n' '| 3333333333333333333333333333333333333333 | Different task title | Record current task | Conflicting owner must fail. |' >> "$ambiguous_conflict/.ai/tasks/01-canonical/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject conflicting SHA mapping' --history-root "$ambiguous_conflict" --commit "$ambiguous_sha" >/dev/null 2>&1; then fail 'Self-test accepted an additional conflicting mapping row for the same SHA'; fi
  ambiguous_duplicate_item="$tmp/ambiguous-task-history-duplicate-item"
  cp -a "$ambiguous_history" "$ambiguous_duplicate_item"
  printf '%s\n' '- [ ] Record current task | Duplicate item must make mapping ambiguous.' >> "$ambiguous_duplicate_item/.ai/tasks/01-canonical/README.md"
  if bash "$0" --root "$duplicate_root" --subject '[Duplicate task ownership] Record current task: Reject duplicate task items' --history-root "$ambiguous_duplicate_item" --commit "$ambiguous_sha" >/dev/null 2>&1; then fail 'Self-test accepted a mapping when its canonical subtask label appears more than once'; fi
  missing_request="$tmp/missing-original-request"
  mkdir -p "$missing_request/.ai/tasks/01-missing-request"
  cat > "$missing_request/.ai/tasks/01-missing-request/README.md" <<'TASK'
# Missing original request

## Subtasks

- [ ] Record request | Capture the user's original request.
TASK
  if bash "$0" --root "$missing_request" --subject '[Missing original request] Record request: Reject task records without request content' >/dev/null 2>&1; then fail 'Self-test accepted a task record without original request content'; fi
  placeholder_request="$tmp/placeholder-original-request"
  mkdir -p "$placeholder_request/.ai/tasks/01-placeholder-request"
  cat > "$placeholder_request/.ai/tasks/01-placeholder-request/README.md" <<'TASK'
# Placeholder original request

## Original request

<Preserve the user's request verbatim when available.>

## Subtasks

- [ ] Record request | Capture the user's original request.
TASK
  if bash "$0" --root "$placeholder_request" --subject '[Placeholder original request] Record request: Reject unfilled task template text' >/dev/null 2>&1; then fail 'Self-test accepted a placeholder-only original request'; fi
  placeholder_history="$tmp/placeholder-historical-task"
  cp -a "$historical" "$placeholder_history"
  sed -i 's/Test an explicit historical task mapping./<Paste original request>/' "$placeholder_history/.ai/tasks/01-history/README.md"
  if bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Restore historical mapping: Keep existing commit traceable' --history-root "$placeholder_history" --commit 0000000000000000000000000000000000000000 >/dev/null 2>&1; then fail 'Self-test accepted a historical mapping with placeholder-only request content'; fi
  duplicate_history="$tmp/duplicate-historical-task"
  cp -a "$historical" "$duplicate_history"
  sed -i '/Duplicate mapping must be rejected./d' "$duplicate_history/.ai/tasks/01-history/README.md"
  mkdir -p "$duplicate_history/.ai/tasks/02-duplicate-history"
  cp "$duplicate_history/.ai/tasks/01-history/README.md" "$duplicate_history/.ai/tasks/02-duplicate-history/README.md"
  if bash "$0" --root "$commit_tree" --subject '[Historical mapping validation] Restore historical mapping: Keep existing commit traceable' --history-root "$duplicate_history" --commit 0000000000000000000000000000000000000000 >/dev/null 2>&1; then fail 'Self-test accepted ambiguous historical task ownership'; fi
  legacy_long="$tmp/legacy-long-task-label"
  legacy_sha=1111111111111111111111111111111111111111
  mkdir -p "$legacy_long/.ai/tasks/01-legacy-long"
  cat > "$legacy_long/.ai/tasks/01-legacy-long/README.md" <<'TASK'
# Legacy long label

## Original request

Preserve an existing commit whose task label exceeds the current word limit.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 1111111111111111111111111111111111111111 | Legacy long label | Canonical legacy mapping item | Preserve the legacy label without rewriting its commit. |

## Subtasks

- [x] Restore historical task label beyond the eight word limit | Keep the original commit subject intact.
- [x] Canonical legacy mapping item | Canonical subtask used by the exact SHA mapping.
TASK
  bash "$0" --root "$legacy_long" --subject '[Legacy long label] Restore historical task label beyond the eight word limit: Keep existing commit traceable' --history-root "$legacy_long" --commit "$legacy_sha" >/dev/null || fail 'Self-test rejected an overlength task label with an exact SHA mapping'
  bash "$0" --root "$legacy_long" --subject 'Forgot task metadata in this commit' --history-root "$legacy_long" --commit "$legacy_sha" >/dev/null || fail 'Self-test rejected a late exact-SHA mapping placed before its task item'
  if bash "$0" --root "$legacy_long" --subject '[Legacy long label] Restore historical task label beyond the eight word limit: Keep existing commit traceable' --history-root "$legacy_long" --commit 2222222222222222222222222222222222222222 >/dev/null 2>&1; then fail 'Self-test accepted an overlength task label without an exact SHA mapping'; fi
  legacy_long_commit="$tmp/legacy-long-commit-tree"
  mkdir -p "$legacy_long_commit/.ai/tasks/01-legacy-long"
  cat > "$legacy_long_commit/.ai/tasks/01-legacy-long/README.md" <<'TASK'
# Legacy long label

## Original request

Preserve an existing commit whose task label exceeds the current word limit.

## Subtasks
TASK
  legacy_long_late="$tmp/legacy-long-late-history"
  cp -a "$legacy_long" "$legacy_long_late"
  sed -i '/^- \[x\] Canonical legacy mapping item |/d' "$legacy_long_late/.ai/tasks/01-legacy-long/README.md"
  awk '
    /^## Historical commit mappings[[:space:]]*$/ { in_history=1; next }
    /^##[[:space:]]+/ && in_history { in_history=0 }
    in_history { next }
    { print }
  ' "$legacy_long_late/.ai/tasks/01-legacy-long/README.md" > "$legacy_long_late/task.tmp"
  mv "$legacy_long_late/task.tmp" "$legacy_long_late/.ai/tasks/01-legacy-long/README.md"
  bash "$0" --root "$legacy_long_commit" --subject '[Legacy long label] Restore historical task label beyond the eight word limit: Keep existing commit traceable' --history-root "$legacy_long_late" --commit "$legacy_sha" >/dev/null || fail 'Self-test rejected an overlength label repaired by one late task entry without an SHA mapping'
  git -C "$tmp" init -q
  git -C "$tmp" config user.name 'Harness Test'
  git -C "$tmp" config user.email 'harness-test@example.invalid'
  git -C "$tmp" add .ai/tasks/01-commit-message-validation/README.md
  git -C "$tmp" commit -q -m '[Commit message validation] Optional commit hook: Initial fixture'
  run_ok '[Commit message validation] Optional commit hook: Initial fixture' || fail 'Self-test rejected a repeated subject with an exact task mapping'
  printf 'Commit-message checker self-test passed (45 cases).\n'
  exit 0
fi
[[ -n "$SUBJECT" || -n "$MESSAGE_FILE" ]] || { usage >&2; exit 2; }
[[ -z "$SUBJECT" || -z "$MESSAGE_FILE" ]] || fail 'Use only one of --subject and --message-file'
if [[ -n "$MESSAGE_FILE" ]]; then
  [[ -f "$MESSAGE_FILE" ]] || fail "Message file not found: $MESSAGE_FILE"
  IFS= read -r SUBJECT < "$MESSAGE_FILE" || true
fi
ROOT="$(cd -- "$ROOT" && pwd -P)"
[[ -d "$ROOT/.ai/tasks" ]] || fail "Missing backlog task directories: $ROOT/.ai/tasks"
if [[ -n "$HISTORY_ROOT" ]]; then
  HISTORY_ROOT="$(cd -- "$HISTORY_ROOT" && pwd -P)" || fail "Historical task root is unavailable: $HISTORY_ROOT"
  [[ -d "$HISTORY_ROOT/.ai/tasks" ]] || fail "Missing historical task records: $HISTORY_ROOT/.ai/tasks"
  [[ "$COMMIT_SHA" =~ ^[0-9a-f]{40}$ ]] || fail '--history-root requires --commit with a full 40-character SHA'
elif [[ -n "$COMMIT_SHA" ]]; then
  fail '--commit requires --history-root'
fi
task_pair_exists() {
  local search_root="$1" wanted_task="$2" wanted_item="$3" task_file
  [[ -d "$search_root/.ai/tasks" ]] || return 1
  while IFS= read -r -d '' task_file; do
    if awk -v wanted_task="$wanted_task" -v wanted_item="$wanted_item" '
      FNR==1 && /^#[[:space:]]+/ { title=$0; sub(/^#[[:space:]]+/, "", title) }
      /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
      in_request && /^##[[:space:]]+/ { in_request=0 }
      in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { request=1 }
      /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
        label=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", label); sub(/[[:space:]]*\|.*/, "", label)
        if (label == wanted_item) item=1
      }
      END { exit !(title == wanted_task && request && item) }
    ' "$task_file"; then
      return 0
    fi
  done < <(find "$search_root/.ai/tasks" -mindepth 2 -maxdepth 4 -type f -name README.md ! -path '*/artefacts/*' -print0)
  return 1
}

find_unique_late_task_pair() {
  local history_root="$1" commit_root="$2" task_file task_title task_item
  local -a files=() candidates=()
  LATE_TASK_MATCHES=0
  LATE_TASK_TITLE=""
  LATE_TASK_ITEM=""
  mapfile -d '' -t files < <(find "$history_root/.ai/tasks" -mindepth 2 -maxdepth 4 -type f -name README.md ! -path '*/artefacts/*' -print0)
  for task_file in "${files[@]}"; do
    while IFS=$'\t' read -r task_title task_item; do
      [[ -n "$task_title" && -n "$task_item" ]] || continue
      if ! task_pair_exists "$commit_root" "$task_title" "$task_item"; then
        candidates+=("$task_title"$'\t'"$task_item")
      fi
    done < <(
      awk '
        FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
        /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
        in_request && /^##[[:space:]]+/ { in_request=0 }
        in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { request=1 }
        /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
          item=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", item); sub(/[[:space:]]*\|.*/, "", item)
          if (item != "") items[++count]=item
        }
        END { if (task != "" && request) for (i=1; i<=count; i++) printf "%s\t%s\n", task, items[i] }
      ' "$task_file"
    )
  done
  LATE_TASK_MATCHES="${#candidates[@]}"
  if (( LATE_TASK_MATCHES == 1 )); then
    IFS=$'\t' read -r LATE_TASK_TITLE LATE_TASK_ITEM <<< "${candidates[0]}"
  fi
}

if [[ ! "$SUBJECT" =~ ^\[([^]]+)\][[:space:]]+([^:]+):[[:space:]]+(.+)$ ]]; then
  [[ -n "$HISTORY_ROOT" ]] || fail 'Subject must be: [Original task] actual backlog label: concise detail'
  SHA_MAPPING_MATCHES=0
  while IFS= read -r -d '' task_file; do
    if awk -F '|' -v wanted_sha="$COMMIT_SHA" '
      function trim(value) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", value); return value }
      FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
      /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
      in_request && /^##[[:space:]]+/ { in_request=0 }
      in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { original_found=1 }
      /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
        item=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", item); sub(/[[:space:]]*\|.*/, "", item)
        if (item != "") items[item]=1
      }
      /^##[[:space:]]+Historical commit mappings[[:space:]]*$/ { in_history=1; next }
      in_history && /^##[[:space:]]+/ { in_history=0 }
      in_history && /^\|/ {
        sha=trim($2); mapped_task=trim($3); mapped_item=trim($4); reason=trim($5)
        if (sha == wanted_sha && mapped_task == task && mapped_item != "" && reason != "" && original_found) candidates[mapped_item]++
      }
      END {
        for (item in candidates) if (item in items) matches += candidates[item]
        if (matches == 1) exit 0
        exit matches > 1 ? 2 : 1
      }
    ' "$task_file"; then
      SHA_MAPPING_MATCHES=$((SHA_MAPPING_MATCHES+1))
    else
      status=$?
      if (( status == 2 )); then SHA_MAPPING_MATCHES=$((SHA_MAPPING_MATCHES+2)); fi
    fi
  done < <(find "$HISTORY_ROOT/.ai/tasks" -mindepth 2 -maxdepth 4 -type f -name README.md ! -path "*/artefacts/*" -print0)
  if (( SHA_MAPPING_MATCHES == 1 )); then
    printf 'WARNING: commit subject omitted task metadata; accepted through one exact SHA-specific task record. No history rewrite required.\n'
    exit 0
  fi
  (( SHA_MAPPING_MATCHES == 0 )) || fail "Ambiguous SHA-specific task mapping for commit $COMMIT_SHA"
  find_unique_late_task_pair "$HISTORY_ROOT" "$ROOT"
  if (( LATE_TASK_MATCHES == 1 )); then
    printf 'WARNING: commit subject omitted task metadata; accepted through one uniquely appended task/subtask entry: %s / %s. No history rewrite or per-SHA row required.\n' "$LATE_TASK_TITLE" "$LATE_TASK_ITEM"
    exit 0
  fi
  if (( LATE_TASK_MATCHES > 1 )); then
    printf '[task-check] WARNING: %s late task entries are possible owners; an exact SHA mapping is required to disambiguate.\n' "$LATE_TASK_MATCHES" >&2
  fi
  fail 'Subject must be task-linked, or one unique late task entry or exact commit SHA must be recorded in current task history'
fi
TASK="${BASH_REMATCH[1]}"
ITEM="${BASH_REMATCH[2]}"
DETAIL="${BASH_REMATCH[3]}"
NORMALIZED="$(tr '[:upper:]' '[:lower:]' <<< "$SUBJECT")"
if [[ "$NORMALIZED" =~ ^\[original[[:space:]]+task\][[:space:]] ]] || [[ "$NORMALIZED" =~ (^|[^[:alnum:]_-])(backlog[[:space:]]+item|concise[[:space:]]+implementation[[:space:]]+detail|tbd|todo)([^[:alnum:]_-]|$) ]] || [[ "$NORMALIZED" =~ (^|[^[:alnum:]_-])placeholder([[:space:]]*$|[[:space:]]+(text|value|content|here)$) ]] || [[ "$SUBJECT" == *'<'*'>'* ]]; then
  fail 'Subject contains an unresolved template or placeholder'
fi
ITEM_WORDS="$(words "$ITEM")"
DETAIL_WORDS="$(words "$DETAIL")"
if (( ITEM_WORDS > 8 )); then
  [[ -n "$HISTORY_ROOT" && "$COMMIT_SHA" =~ ^[0-9a-f]{40}$ ]] || fail "Backlog item label exceeds 8 words ($ITEM_WORDS); only a late append-only task entry or exact SHA mapping can preserve a legacy label"
  if ! task_pair_exists "$ROOT" "$TASK" "$ITEM"; then
    printf "WARNING: accepted legacy %s-word task label through a late append-only task entry; history preserved.\n" "$ITEM_WORDS"
  else
  SHA_MAPPING_MATCHES=0
  while IFS= read -r -d '' task_file; do
    if awk -F '|' -v wanted_sha="$COMMIT_SHA" '
      function trim(value) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", value); return value }
      FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
      /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
      in_request && /^##[[:space:]]+/ { in_request=0 }
      in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { original_found=1 }
      /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
        item=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", item); sub(/[[:space:]]*\|.*/, "", item)
        if (item != "") items[item]=1
      }
      /^##[[:space:]]+Historical commit mappings[[:space:]]*$/ { in_history=1; next }
      in_history && /^##[[:space:]]+/ { in_history=0 }
      in_history && /^\|/ {
        sha=trim($2); mapped_task=trim($3); mapped_item=trim($4); reason=trim($5)
        if (sha == wanted_sha && mapped_task == task && mapped_item != "" && reason != "" && original_found) candidates[mapped_item]++
      }
      END {
        for (item in candidates) if (item in items) matches += candidates[item]
        if (matches == 1) exit 0
        exit matches > 1 ? 2 : 1
      }
    ' "$task_file"; then
      SHA_MAPPING_MATCHES=$((SHA_MAPPING_MATCHES+1))
    else
      status=$?
      if (( status == 2 )); then SHA_MAPPING_MATCHES=$((SHA_MAPPING_MATCHES+2)); fi
    fi
  done < <(find "$HISTORY_ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path "*/artefacts/*" -print0)
  (( SHA_MAPPING_MATCHES == 1 )) || fail "Legacy overlength task label requires exactly one SHA-specific mapping to an existing canonical task item; found $SHA_MAPPING_MATCHES"
  printf 'WARNING: accepted legacy overlength task label through one exact SHA-specific mapping; history preserved.\n'
  fi
fi
(( DETAIL_WORDS <= 15 )) || fail "Commit detail exceeds 15 words ($DETAIL_WORDS)"
BACKLOG_ROWS="$(mktemp)"
trap 'rm -f "$BACKLOG_ROWS"' EXIT
while IFS= read -r -d '' task_file; do
  awk '
    FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
    /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
    in_request && /^##[[:space:]]+/ { in_request=0 }
    in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { original_found=1 }
    /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
      item=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", item); sub(/[[:space:]]*\|.*/, "", item)
      if (task != "" && item != "") print task "\t" item "\t" (original_found ? "1" : "0")
    }
  ' "$task_file" >> "$BACKLOG_ROWS"
done < <(find "$ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path "*/artefacts/*" -print0)
BACKLOG_MATCHES="$(awk -F '\t' -v task="$TASK" -v item="$ITEM" '$1==task && $2==item { count++ } END { print count+0 }' "$BACKLOG_ROWS")"
REQUEST_MATCHES="$(awk -F '\t' -v task="$TASK" -v item="$ITEM" '$1==task && $2==item && $3=="1" { count++ } END { print count+0 }' "$BACKLOG_ROWS")"
if (( BACKLOG_MATCHES > 1 )); then
  [[ -n "$HISTORY_ROOT" && "$COMMIT_SHA" =~ ^[0-9a-f]{40}$ ]] || fail "Ambiguous task ownership: '$ITEM' appears under '$TASK' in $BACKLOG_MATCHES task records; an exact SHA mapping is required"
  SHA_MAPPING_ROWS=0
  SHA_MAPPING_VALID=0
  while IFS= read -r -d '' task_file; do
    mapping_result="$(awk -F '|' -v wanted_sha="$COMMIT_SHA" -v wanted_task="$TASK" -v wanted_item="$ITEM" '
      function trim(value) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", value); return value }
      FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
      /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
      in_request && /^##[[:space:]]+/ { in_request=0 }
      in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { original_found=1 }
      /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
        label=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", label); sub(/[[:space:]]*\|.*/, "", label)
        if (label == wanted_item) item_matches++
      }
      /^##[[:space:]]+Historical commit mappings[[:space:]]*$/ { in_history=1; next }
      in_history && /^##[[:space:]]+/ { in_history=0 }
      in_history && /^\|/ {
        sha=trim($2)
        if (sha == wanted_sha) {
          mapping_rows++
          mapped_tasks[mapping_rows]=trim($3)
          mapped_items[mapping_rows]=trim($4)
          reasons[mapping_rows]=trim($5)
        }
      }
      END {
        for (i=1; i<=mapping_rows; i++) {
          if (task == wanted_task && mapped_tasks[i] == wanted_task && mapped_items[i] == wanted_item && reasons[i] != "" && original_found && item_matches == 1) valid_rows++
        }
        printf "%d %d\n", mapping_rows+0, valid_rows+0
      }
    ' "$task_file")"
    read -r file_rows file_valid <<< "$mapping_result"
    SHA_MAPPING_ROWS=$((SHA_MAPPING_ROWS+file_rows))
    SHA_MAPPING_VALID=$((SHA_MAPPING_VALID+file_valid))
  done < <(find "$HISTORY_ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path "*/artefacts/*" -print0)
  (( SHA_MAPPING_ROWS == 1 && SHA_MAPPING_VALID == 1 )) || fail "Ambiguous task ownership for '$TASK' / '$ITEM'; expected one valid exact SHA mapping for commit $COMMIT_SHA, found $SHA_MAPPING_ROWS mapping row(s), $SHA_MAPPING_VALID valid"
  printf 'OK: ambiguous task ownership resolved through exact SHA mapping (%s).\n' "$COMMIT_SHA"
elif (( BACKLOG_MATCHES == 1 && REQUEST_MATCHES != 1 )); then
  fail "Task '$TASK' must preserve non-empty content under an Original request, Original task or legacy Request heading"
fi
if (( BACKLOG_MATCHES == 0 )); then
  [[ -n "$HISTORY_ROOT" ]] || fail "No exact backlog item '$ITEM' under original task '$TASK'"
  # A task item added in a later ordinary commit is a valid append-only repair.
  # Require one exact owner in current PR-head history; do not require rewriting
  # the earlier commit or adding a per-SHA alias row for a routine omission.
  LATE_MATCHES=0
  while IFS= read -r -d '' task_file; do
    if awk -v wanted_task="$TASK" -v wanted_item="$ITEM" '
      FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
      /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
      in_request && /^##[[:space:]]+/ { in_request=0 }
      in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { original_found=1 }
      /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
        item=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", item); sub(/[[:space:]]*\|.*/, "", item)
        if (item == wanted_item) item_found=1
      }
      END { exit !(task == wanted_task && original_found && item_found) }
    ' "$task_file"; then
      LATE_MATCHES=$((LATE_MATCHES+1))
    fi
  done < <(find "$HISTORY_ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path "*/artefacts/*" -print0)
  if (( LATE_MATCHES == 1 )); then
    printf 'WARNING: task reference was added after this commit; accepted through one exact append-only task record in current PR-head history. No history rewrite required.\n'
  elif (( LATE_MATCHES > 1 )); then
    printf '[task-check] WARNING: %s late task entries are possible owners; checking exact SHA mapping.\n' "$LATE_MATCHES"
  else
    printf '[task-check] WARNING: no unique append-only task entry; checking exact SHA mapping.\n'
  fi
  HISTORY_TASK_MATCHES=0
  HISTORY_MATCHES=0
  if (( LATE_MATCHES != 1 )); then
  while IFS= read -r -d '' task_file; do
    if awk -F '|' -v wanted_sha="$COMMIT_SHA" '
      function trim(value) { gsub(/^[[:space:]]+|[[:space:]]+$/, "", value); return value }
      FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
      /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
      in_request && /^##[[:space:]]+/ { in_request=0 }
      in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { original_found=1 }
      /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
        label=$0
        sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", label)
        sub(/[[:space:]]*\|.*/, "", label)
        if (label != "") items[label]=1
      }
      /^##[[:space:]]+Historical commit mappings[[:space:]]*$/ { in_history=1; next }
      in_history && /^##[[:space:]]+/ { in_history=0 }
      in_history && /^\|/ {
        split($0, fields, "|")
        sha=trim(fields[2]); mapped_task=trim(fields[3]); mapped_item=trim(fields[4]); reason=trim(fields[5])
        if (sha == wanted_sha && mapped_task == task && mapped_item != "" && reason != "") candidates[mapped_item]++
      }
      END {
        for (item in candidates) if (item in items) mapping_count += candidates[item]
        if (task == "" || !original_found) exit 1
        if (mapping_count == 1) exit 0
        exit mapping_count > 1 ? 2 : 1
      }
    ' "$task_file"; then
      HISTORY_TASK_MATCHES=$((HISTORY_TASK_MATCHES+1))
      HISTORY_MATCHES=$((HISTORY_MATCHES+1))
    else
      status=$?
      if (( status == 2 )); then HISTORY_TASK_MATCHES=$((HISTORY_TASK_MATCHES+1)); fi
    fi
  done < <(find "$HISTORY_ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path "*/artefacts/*" -print0)
  (( HISTORY_TASK_MATCHES == 1 && HISTORY_MATCHES == 1 )) || fail "No unique SHA-specific historical mapping to an existing task item for commit $COMMIT_SHA (matching task records: $HISTORY_TASK_MATCHES; valid mapping records: $HISTORY_MATCHES)"
  printf 'OK: exact task mapping accepted through SHA-specific historical record (%s).\n' "$COMMIT_SHA"
  fi
fi
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git -C "$ROOT" log --format=%s | grep -Fqx -- "$SUBJECT"; then
    printf 'WARNING: repeated commit subject; exact task ownership remains authoritative.\n'
  fi
fi
printf 'OK: commit subject accepted (%s item words, %s detail words).\n' "$ITEM_WORDS" "$DETAIL_WORDS"
