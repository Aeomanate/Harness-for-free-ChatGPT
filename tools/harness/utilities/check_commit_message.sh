#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="${HARNESS_WORKSPACE_ROOT:-$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)}"
SUBJECT=""
MESSAGE_FILE=""
SELF_TEST=0
usage(){ cat <<'USAGE'
Usage:
  check_commit_message.sh --subject SUBJECT [--root REPO]
  check_commit_message.sh --message-file FILE [--root REPO]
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
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown option: $1" ;;
  esac
done
if ((SELF_TEST)); then
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/.ai/tasks/01-commit-message-validation" "$tmp/.ai/tasks/archive"
  cat > "$tmp/.ai/tasks/01-commit-message-validation/README.md" <<'BACKLOG'
# Commit message validation

## Original request

Test task-folder parsing.

## Subtasks

- [ ] Commit subject checker | Validate exact backlog labels and subject limits.
- [x] Optional commit hook | Install only by explicit local configuration.
- [ ] Eight word item label has exactly eight words | Boundary fixture.
BACKLOG
  run_ok(){ bash "$0" --root "$tmp" --subject "$1" >/dev/null; }
  run_bad(){ if bash "$0" --root "$tmp" --subject "$1" >/dev/null 2>&1; then return 1; else return 0; fi; }
  run_ok '[Commit message validation] Commit subject checker: Reject raw placeholders and enforce word limits' || fail 'Self-test rejected a valid subject'
  run_ok '[Commit message validation] Optional commit hook: Add opt-in local hook' || fail 'Self-test rejected a valid alternate label'
  run_ok '[Commit message validation] Eight word item label has exactly eight words: one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen' || fail 'Self-test rejected valid word-limit boundaries'
  printf '%s\n' '[Commit message validation] Optional commit hook: Add opt-in local hook' 'Body text is not counted.' > "$tmp/message.txt"
  bash "$0" --root "$tmp" --message-file "$tmp/message.txt" >/dev/null || fail 'Self-test rejected a valid message file'
  run_bad '[Original task] Backlog item: concise implementation detail' || fail 'Self-test accepted the raw template'
  run_bad '[Commit message validation] Unknown item: Add a checker' || fail 'Self-test accepted a missing backlog item'
  run_bad '[Commit message validation] Commit subject checker: TODO replace this placeholder' || fail 'Self-test accepted a TODO placeholder'
  run_bad '[Commit message validation] Commit subject checker: This detail contains sixteen words and must fail the commit subject validation check every time today' || fail 'Self-test accepted an overlong detail'
  run_bad '[Commit message validation] Optional commit hook label with several additional words included: Add hook' || fail 'Self-test accepted an overlong backlog label'
  git -C "$tmp" init -q
  git -C "$tmp" config user.name 'Harness Test'
  git -C "$tmp" config user.email 'harness-test@example.invalid'
  git -C "$tmp" add .ai/tasks/01-commit-message-validation/README.md
  git -C "$tmp" commit -q -m '[Commit message validation] Optional commit hook: Initial fixture'
  run_bad '[Commit message validation] Optional commit hook: Initial fixture' || fail 'Self-test accepted a duplicate subject'
  printf 'Commit-message checker self-test passed (10 cases).\n'
  exit 0
fi
[[ -n "$SUBJECT" || -n "$MESSAGE_FILE" ]] || { usage >&2; exit 2; }
[[ -z "$SUBJECT" || -z "$MESSAGE_FILE" ]] || fail 'Use only one of --subject and --message-file'
if [[ -n "$MESSAGE_FILE" ]]; then
  [[ -f "$MESSAGE_FILE" ]] || fail "Message file not found: $MESSAGE_FILE"
  IFS= read -r SUBJECT < "$MESSAGE_FILE" || true
fi
ROOT="$(cd -- "$ROOT" && pwd -P)"
[[ -d "$ROOT/.ai/tasks" && -d "$ROOT/.ai/tasks/archive" ]] || fail "Missing backlog task directories: $ROOT/.ai/tasks"
if [[ ! "$SUBJECT" =~ ^\[([^]]+)\][[:space:]]+([^:]+):[[:space:]]+(.+)$ ]]; then
  fail 'Subject must be: [Original task] actual backlog label: concise detail'
fi
TASK="${BASH_REMATCH[1]}"
ITEM="${BASH_REMATCH[2]}"
DETAIL="${BASH_REMATCH[3]}"
NORMALIZED="$(tr '[:upper:]' '[:lower:]' <<< "$SUBJECT")"
if [[ "$NORMALIZED" =~ (^|[^[:alnum:]_])(original[[:space:]]+task|backlog[[:space:]]+item|concise[[:space:]]+implementation[[:space:]]+detail|placeholder|tbd|todo)([^[:alnum:]_]|$) ]] || [[ "$SUBJECT" =~ \<[^\>]+\> ]]; then
  fail 'Subject contains an unresolved template or placeholder'
fi
ITEM_WORDS="$(words "$ITEM")"
DETAIL_WORDS="$(words "$DETAIL")"
(( ITEM_WORDS <= 8 )) || fail "Backlog item label exceeds 8 words ($ITEM_WORDS)"
(( DETAIL_WORDS <= 15 )) || fail "Commit detail exceeds 15 words ($DETAIL_WORDS)"
BACKLOG_ROWS="$(mktemp)"
trap 'rm -f "$BACKLOG_ROWS"' EXIT
while IFS= read -r -d '' task_file; do
  awk '
    FNR==1 && /^#[[:space:]]+/ { task=$0; sub(/^#[[:space:]]+/, "", task) }
    /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
      item=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", item); sub(/[[:space:]]*\|.*/, "", item)
      if (task != "" && item != "") print task "\t" item
    }
  ' "$task_file" >> "$BACKLOG_ROWS"
done < <(find "$ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path "*/artefacts/*" -print0)
awk -F '\t' -v task="$TASK" -v item="$ITEM" '$1==task && $2==item { found=1 } END { exit !found }' "$BACKLOG_ROWS" ||
  fail "No exact backlog item '$ITEM' under original task '$TASK'"
if git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  if git -C "$ROOT" log --format=%s | grep -Fqx -- "$SUBJECT"; then
    fail 'Commit subject already exists in repository history'
  fi
fi
printf 'OK: commit subject accepted (%s item words, %s detail words).\n' "$ITEM_WORDS" "$DETAIL_WORDS"
