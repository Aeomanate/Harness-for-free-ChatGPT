#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${HARNESS_WORKSPACE_ROOT:-$PWD}"
TASK=""
ITEM=""
COMMIT_SHA=""
REASON=""
SELF_TEST=0

usage() {
  cat <<'USAGE'
Usage:
  record_task_mapping.sh --task TITLE --subtask LABEL --commit FULL_SHA --reason TEXT [--root REPO]
  record_task_mapping.sh --self-test
USAGE
}
fail() { printf '[task-map] ERROR: %s\n' "$*" >&2; exit 1; }

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --task) (($# >= 2)) || fail '--task requires a title'; TASK="$2"; shift 2 ;;
    --subtask) (($# >= 2)) || fail '--subtask requires a label'; ITEM="$2"; shift 2 ;;
    --commit) (($# >= 2)) || fail '--commit requires a full SHA'; COMMIT_SHA="$2"; shift 2 ;;
    --reason) (($# >= 2)) || fail '--reason requires text'; REASON="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown option: $1" ;;
  esac
done

if ((SELF_TEST)); then
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  mkdir -p "$tmp/.ai/tasks/01-task"
  cat > "$tmp/.ai/tasks/01-task/README.md" <<'TASK'
# Mapping helper test

## Original request

Test safe task mapping.

## Subtasks

- [ ] Capture request | Keep the original task entry.
TASK
  bash "$0" --root "$tmp" --task "Mapping helper test" --subtask "Capture request" --commit 0123456789abcdef0123456789abcdef01234567 --reason "Repair a commit that omitted task metadata."
  grep -Fq '| 0123456789abcdef0123456789abcdef01234567 | Mapping helper test | Capture request | Repair a commit that omitted task metadata. |' "$tmp/.ai/tasks/01-task/README.md" || fail 'valid mapping row was not written'
  if bash "$0" --root "$tmp" --task "Mapping helper test" --subtask "Capture request" --commit 0123456789abcdef0123456789abcdef01234567 --reason "Duplicate mapping." >/dev/null 2>&1; then fail 'duplicate SHA was accepted'; fi
  if bash "$0" --root "$tmp" --task "Mapping helper test" --subtask "Missing item" --commit 1123456789abcdef0123456789abcdef01234567 --reason "Missing task item." >/dev/null 2>&1; then fail 'missing subtask was accepted'; fi
  if bash "$0" --root "$tmp" --task "Mapping helper test" --subtask "Capture request" --commit malformed --reason "Malformed SHA." >/dev/null 2>&1; then fail 'malformed SHA was accepted'; fi
  printf '[task-map] self-test passed (4 scenarios).\n'
  exit 0
fi

[[ -d "$ROOT/.ai/tasks" ]] || fail "task directory not found: $ROOT/.ai/tasks"
[[ -n "$TASK" && -n "$ITEM" && -n "$COMMIT_SHA" && -n "$REASON" ]] || { usage >&2; fail 'all of --task, --subtask, --commit and --reason are required'; }
[[ "$COMMIT_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'commit must be a full 40-character lowercase SHA'
[[ "$REASON" != *'|'* && "$REASON" != *$'\n'* && "$REASON" != *$'\r'* ]] || fail 'reason must be one line and must not contain a pipe'
[[ "$TASK" != *$'\n'* && "$ITEM" != *$'\n'* ]] || fail 'task title and subtask label must be single-line values'

ROOT="$(cd -- "$ROOT" && pwd -P)"
MATCHES=()
while IFS= read -r -d '' file; do
  if awk -v task="$TASK" -v item="$ITEM" '
    FNR==1 && /^#[[:space:]]+/ { title=$0; sub(/^#[[:space:]]+/, "", title) }
    /^##[[:space:]]+(Original request|Original task|Request)[[:space:]]*$/ { in_request=1; next }
    in_request && /^##[[:space:]]+/ { in_request=0 }
    in_request && $0 !~ /^[[:space:]]*$/ && $0 !~ /^[[:space:]]*<[^>]+>[[:space:]]*$/ && tolower($0) !~ /^[[:space:]]*(todo|tbd)([[:space:]:]|$)/ { request=1 }
    /^-[[:space:]]\[[ xX]\][[:space:]]+[^|]+\|/ {
      label=$0; sub(/^-[[:space:]]\[[ xX]\][[:space:]]+/, "", label); sub(/[[:space:]]*\|.*/, "", label)
      if (label == item) found_item=1
    }
    END { exit !(title == task && request && found_item) }
  ' "$file"; then
    MATCHES+=("$file")
  fi
done < <(find "$ROOT/.ai/tasks" -mindepth 2 -maxdepth 3 -type f -name README.md ! -path '*/artefacts/*' -print0)

(("${#MATCHES[@]}" == 1)) || fail "expected one task owner for '$TASK' / '$ITEM'; found ${#MATCHES[@]}"
FILE="${MATCHES[0]}"
if grep -Fq "| $COMMIT_SHA |" "$FILE"; then fail "commit SHA already has a mapping in $FILE"; fi
if grep -Fq '## Historical commit mappings' "$FILE"; then
  awk -v row="| $COMMIT_SHA | $TASK | $ITEM | $REASON |" '
    /^## Historical commit mappings[[:space:]]*$/ { in_history=1; print; next }
    in_history && /^##[[:space:]]+/ { if (!written) { print row; written=1 } in_history=0 }
    { print }
    END { if (in_history && !written) print row }
  ' "$FILE" > "$FILE.tmp"
else
  cp "$FILE" "$FILE.tmp"
  printf '\n## Historical commit mappings\n\n| Commit SHA | Original task | Subtask label | Reason |\n|---|---|---|---|\n| %s | %s | %s | %s |\n' "$COMMIT_SHA" "$TASK" "$ITEM" "$REASON" >> "$FILE.tmp"
fi
mv "$FILE.tmp" "$FILE"
printf '[task-map] recorded %s -> %s / %s in %s\n' "${COMMIT_SHA:0:12}" "$TASK" "$ITEM" "${FILE#"$ROOT"/}"
