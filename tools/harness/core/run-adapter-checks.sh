#!/usr/bin/env bash
set -Eeuo pipefail

MODE="${1:-}"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
SCRIPT_PATH="$SCRIPT_DIR/$(basename -- "${BASH_SOURCE[0]}")"
CONFIG="${2:-}"
ROOT="${HARNESS_WORKSPACE_ROOT:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)}"
[[ -d "$ROOT" ]] || { printf 'ERROR: workspace root does not exist: %s\n' "$ROOT" >&2; exit 2; }
ROOT="$(cd "$ROOT" && pwd -P)"
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }
cd "$ROOT"
safe_relative_path() {
  local path="$1" part; local -a parts
  [[ -n "$path" && "$path" != /* && "$path" != *'\'* && "$path" != *'..'* && "$path" != *$'\t'* && "$path" != *$'\n'* ]] || return 1
  IFS='/' read -r -a parts <<< "$path"
  for part in "${parts[@]}"; do [[ -n "$part" && "$part" != . && "$part" != .. ]] || return 1; done
}

if [[ "$MODE" == --self-test ]]; then
  command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
  tmp="$(mktemp -d "$SCRIPT_DIR/.runner-test.XXXXXX")"
  trap 'rm -rf "$tmp"' EXIT
  rel="${tmp#"$ROOT"/}"
  cat > "$tmp/skip.json" <<'JSON'
{"schema_version":1,"adapter":"skip-fixture","fast":[{"name":"skip missing prerequisite","required_paths":["tools/harness/core/.runner-fixture-missing"],"command":["bash","-c","exit 91"]},{"name":"continue after skip","command":["bash","-c","printf after-skip-ok"]}],"full":[],"pr":[],"snapshot_report":[]}
JSON
  output="$(bash "$SCRIPT_PATH" fast "$rel/skip.json")" || fail 'Per-check prerequisite skip did not complete cleanly'
  grep -Fq 'check skipped' <<< "$output" || fail 'Missing prerequisite was not reported'
  grep -Fq 'after-skip-ok' <<< "$output" || fail 'Runner did not continue after a skipped check'
  mkdir -p "$tmp/nested"
  jq -cn --arg cwd "$rel/nested" '{schema_version:1,adapter:"dispatch-fixture",fast:[],full:[],pr:[{name:"dispatch",working_directory:$cwd,command:["pwd","-P"]}],snapshot_report:[]}' > "$tmp/dispatch.json"
  output="$(bash "$SCRIPT_PATH" pr "$rel/dispatch.json")" || fail 'PR adapter command did not execute'
  grep -Fq "$tmp/nested" <<< "$output" || fail 'Configured working directory was not applied'
  cat > "$tmp/failure.json" <<'JSON'
{"schema_version":1,"adapter":"failure-fixture","fast":[{"name":"first failure","command":["bash","-c","exit 23"]},{"name":"second failure","command":["bash","-c","exit 24"]},{"name":"after failures","command":["bash","-c","printf after-failures-ok"]}],"full":[],"pr":[],"snapshot_report":[]}
JSON
  if output="$(bash "$SCRIPT_PATH" fast "$rel/failure.json" 2>&1)"; then fail 'Adapter command failures were swallowed'; fi
  grep -Fq 'first failure' <<< "$output" || fail 'First failure missing from summary'
  grep -Fq 'second failure' <<< "$output" || fail 'Second failure missing from summary'
  grep -Fq 'after-failures-ok' <<< "$output" || fail 'Runner stopped before later checks'
  printf '[harness] adapter runner self-test passed (prerequisites, dispatch, working directory and aggregate failures)\n'
  exit 0
fi

case "$MODE" in fast|full|pr|snapshot_report) ;; *) fail 'mode must be fast, full, pr or snapshot_report';; esac
[[ -n "$CONFIG" ]] || fail 'adapter config path is required'
safe_relative_path "$CONFIG" || fail 'adapter config must be a safe repository-relative path'
CONFIG_PATH="$ROOT/$CONFIG"
[[ -f "$CONFIG_PATH" && ! -L "$CONFIG_PATH" ]] || fail "adapter config missing or unsafe: $CONFIG"
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
jq -e '.schema_version == 1 and (.adapter | type == "string" and length > 0)' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter config header: $CONFIG"
for mode in fast full pr snapshot_report; do jq -e --arg mode "$mode" '(.[$mode] // []) | type == "array"' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter mode array: $mode"; done
count="$(jq -r --arg mode "$MODE" '(.[$mode] // []) | length' "$CONFIG_PATH")"
printf '[ci] adapter=%s mode=%s checks=%s\n' "$(jq -r '.adapter' "$CONFIG_PATH")" "$MODE" "$count"
ran=0; skipped=0; failed=0; failures=()
for ((index=0; index<count; index++)); do
  entry="$(jq -c --arg mode "$MODE" --argjson index "$index" '.[$mode][$index]' "$CONFIG_PATH")"
  jq -e '(.name | type == "string" and length > 0) and (.command | type == "array" and length > 0) and all(.command[]; type == "string" and length > 0) and ((.required_paths // []) | type == "array" and all(.[]; type == "string" and length > 0)) and ((.working_directory // "") | type == "string")' <<< "$entry" >/dev/null || fail "Malformed adapter check entry at $MODE[$index]"
  name="$(jq -r '.name' <<< "$entry")"; missing=()
  while IFS= read -r path; do
    [[ -n "$path" ]] || continue
    safe_relative_path "$path" || fail "Unsafe required path in adapter config: $path"
    [[ -e "$ROOT/$path" ]] || missing+=("$path")
  done < <(jq -r '.required_paths[]?' <<< "$entry")
  workdir="$(jq -r '.working_directory // ""' <<< "$entry")"
  if [[ -n "$workdir" ]]; then
    safe_relative_path "$workdir" || fail "Unsafe working directory: $workdir"
    [[ ! -L "$ROOT/$workdir" ]] || fail "Working directory must not be a symlink: $workdir"
    [[ -d "$ROOT/$workdir" ]] || missing+=("$workdir/")
  fi
  if ((${#missing[@]})); then printf '[ci] check skipped: %s; missing prerequisites:\n' "$name"; printf '  - %s\n' "${missing[@]}"; skipped=$((skipped+1)); continue; fi
  mapfile -t command < <(jq -r '.command[]' <<< "$entry")
  printf '[ci] run %s:' "$name"; [[ -n "$workdir" ]] && printf ' cwd=%s' "$workdir"; printf ' %q' "${command[@]}"; printf '\n'
  if [[ -n "$workdir" ]]; then
    if (cd "$ROOT/$workdir" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  else
    if (cd "$ROOT" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  fi
done
printf '[ci] adapter checks complete: %s (%s); executed=%s skipped=%s failed=%s\n' "$MODE" "$(jq -r '.adapter' "$CONFIG_PATH")" "$ran" "$skipped" "$failed"
if ((failed)); then printf '[ci] failure summary:\n' >&2; printf '  - %s\n' "${failures[@]}" >&2; exit 1; fi
