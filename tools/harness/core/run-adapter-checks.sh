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
export HARNESS_WORKSPACE_ROOT="$ROOT"
safe_relative_path() {
  local path="$1" part; local -a parts
  [[ -n "$path" && "$path" != /* && "$path" != *'\'* && "$path" != *'..'* && "$path" != *$'\t'* && "$path" != *$'\n'* && "$path" != *$'\r'* ]] || return 1
  IFS='/' read -r -a parts <<< "$path"
  for part in "${parts[@]}"; do [[ -n "$part" && "$part" != . && "$part" != .. ]] || return 1; done
}
resolve_inside_root() {
  local candidate="$1" resolved
  resolved="$(realpath -e -- "$candidate" 2>/dev/null)" || return 1
  [[ "$resolved" == "$ROOT" || "$resolved" == "$ROOT/"* ]]
}

if [[ "$MODE" == --self-test ]]; then
  command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
  command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
  command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
  tmp="$(mktemp -d "$SCRIPT_DIR/.runner-test.XXXXXX")"
  outside="$(mktemp -d)"
  trap 'rm -rf "$tmp" "$outside"' EXIT
  rel="${tmp#"$ROOT"/}"
  cat > "$tmp/skip.json" <<'JSON'
{"schema_version":1,"adapter":"skip-fixture","fast":[{"name":"skip missing prerequisite","required_paths":["tools/harness/core/.runner-fixture-missing"],"command":["bash","-c","exit 91"]},{"name":"continue after skip","command":["bash","-c","printf after-skip-ok"]}],"full":[],"pr":[]}
JSON
  output="$(bash "$SCRIPT_PATH" fast "$rel/skip.json")" || fail 'Per-check prerequisite skip did not complete cleanly'
  grep -Fq 'check skipped' <<< "$output" || fail 'Missing prerequisite was not reported'
  grep -Fq 'after-skip-ok' <<< "$output" || fail 'Runner did not continue after a skipped check'
  mkdir -p "$tmp/nested"
  jq -cn --arg cwd "$rel/nested" '{schema_version:1,adapter:"dispatch-fixture",fast:[],full:[],pr:[{name:"dispatch",working_directory:$cwd,command:["pwd","-P"]}]}' > "$tmp/dispatch.json"
  output="$(bash "$SCRIPT_PATH" pr "$rel/dispatch.json")" || fail 'PR adapter command did not execute'
  grep -Fq "$tmp/nested" <<< "$output" || fail 'Configured working directory was not applied'
  mkdir -p "$outside/required"
  printf 'outside\n' > "$outside/required/sentinel"
  ln -s "$outside" "$tmp/escape"
  jq -cn --arg path "$rel/escape/required/sentinel" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",required_paths:[$path],command:["bash","-c","exit 0"]}],full:[],pr:[]}' > "$tmp/escape-required.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-required.json" 2>&1)"; then fail 'Runner accepted a required path that escapes the workspace'; fi
  grep -Fq 'required path escapes workspace root' <<< "$output" || fail 'Required-path symlink escape was not diagnosed'
  jq -cn --arg cwd "$rel/escape" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",working_directory:$cwd,command:["pwd"]}],full:[],pr:[]}' > "$tmp/escape-cwd.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-cwd.json" 2>&1)"; then fail 'Runner accepted a working directory that escapes the workspace'; fi
  grep -Fq 'working directory escapes workspace root' <<< "$output" || fail 'Working-directory symlink escape was not diagnosed'
  printf '{"schema_version":1,"adapter":"outside-config","fast":[],"full":[],"pr":[]}' > "$outside/config.json"
  ln -s "$outside/config.json" "$tmp/outside-config.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/outside-config.json" 2>&1)"; then fail 'Runner accepted a config symlink that escapes the workspace'; fi
  grep -Fq 'adapter config escapes workspace root' <<< "$output" || fail 'Config symlink escape was not diagnosed'
  cat > "$tmp/failure.json" <<'JSON'
{"schema_version":1,"adapter":"failure-fixture","fast":[{"name":"first failure","command":["bash","-c","exit 23"]},{"name":"second failure","command":["bash","-c","exit 24"]},{"name":"after failures","command":["bash","-c","printf after-failures-ok"]}],"full":[],"pr":[]}
JSON
  if output="$(bash "$SCRIPT_PATH" fast "$rel/failure.json" 2>&1)"; then fail 'Adapter command failures were swallowed'; fi
  grep -Fq 'first failure' <<< "$output" || fail 'First failure missing from summary'
  grep -Fq 'second failure' <<< "$output" || fail 'Second failure missing from summary'
  grep -Fq 'after-failures-ok' <<< "$output" || fail 'Runner stopped before later checks'
  printf '[harness] adapter runner self-test passed (prerequisites, dispatch, working directory and aggregate failures)\n'
  exit 0
fi

case "$MODE" in fast|full|pr) ;; *) fail 'mode must be fast, full or pr';; esac
[[ -n "$CONFIG" ]] || fail 'adapter config path is required'
safe_relative_path "$CONFIG" || fail 'adapter config must be a safe repository-relative path'
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
CONFIG_PATH="$ROOT/$CONFIG"
[[ -e "$CONFIG_PATH" || -L "$CONFIG_PATH" ]] || fail "adapter config missing: $CONFIG"
resolved_config="$(realpath -e -- "$CONFIG_PATH" 2>/dev/null)" || fail "adapter config cannot be resolved: $CONFIG"
[[ "$resolved_config" == "$ROOT/"* ]] || fail "adapter config escapes workspace root: $CONFIG"
CONFIG_PATH="$resolved_config"
[[ -f "$CONFIG_PATH" ]] || fail "adapter config is not a regular file: $CONFIG"
jq -e '.schema_version == 1 and (.adapter | type == "string" and length > 0)' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter config header: $CONFIG"
for mode in fast full pr; do jq -e --arg mode "$mode" '(.[$mode] // []) | type == "array"' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter mode array: $mode"; done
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
    candidate="$ROOT/$path"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      resolve_inside_root "$candidate" || fail "required path escapes workspace root or cannot be resolved: $path"
    else
      missing+=("$path")
    fi
  done < <(jq -r '.required_paths[]?' <<< "$entry")
  workdir="$(jq -r '.working_directory // ""' <<< "$entry")"
  workdir_abs=""
  if [[ -n "$workdir" ]]; then
    safe_relative_path "$workdir" || fail "Unsafe working directory: $workdir"
    candidate="$ROOT/$workdir"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      workdir_abs="$(realpath -e -- "$candidate" 2>/dev/null)" || fail "working directory cannot be resolved: $workdir"
      [[ "$workdir_abs" == "$ROOT/"* ]] || fail "working directory escapes workspace root: $workdir"
      [[ -d "$workdir_abs" ]] || fail "working directory is not a directory: $workdir"
    else
      missing+=("$workdir/")
    fi
  fi
  if ((${#missing[@]})); then printf '[ci] check skipped: %s; missing prerequisites:\n' "$name"; printf '  - %s\n' "${missing[@]}"; skipped=$((skipped+1)); continue; fi
  mapfile -t command < <(jq -r '.command[]' <<< "$entry")
  printf '[ci] run %s:' "$name"; [[ -n "$workdir" ]] && printf ' cwd=%s' "$workdir"; printf ' %q' "${command[@]}"; printf '\n'
  if [[ -n "$workdir" ]]; then
    if (cd "$workdir_abs" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  else
    if (cd "$ROOT" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  fi
done
printf '[ci] adapter checks complete: %s (%s); executed=%s skipped=%s failed=%s\n' "$MODE" "$(jq -r '.adapter' "$CONFIG_PATH")" "$ran" "$skipped" "$failed"
if ((failed)); then printf '[ci] failure summary:\n' >&2; printf '  - %s\n' "${failures[@]}" >&2; exit 1; fi
\t'* && "$path" != * ]] || return 1
  IFS='/' read -r -a parts <<< "$path"
  for part in "${parts[@]}"; do [[ -n "$part" && "$part" != . && "$part" != .. ]] || return 1; done
}
resolve_inside_root() {
  local candidate="$1" resolved
  resolved="$(realpath -e -- "$candidate" 2>/dev/null)" || return 1
  [[ "$resolved" == "$ROOT" || "$resolved" == "$ROOT/"* ]]
}

if [[ "$MODE" == --self-test ]]; then
  command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
  command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
  tmp="$(mktemp -d "$SCRIPT_DIR/.runner-test.XXXXXX")"
  outside="$(mktemp -d)"
  trap 'rm -rf "$tmp" "$outside"' EXIT
  rel="${tmp#"$ROOT"/}"
  cat > "$tmp/skip.json" <<'JSON'
{"schema_version":1,"adapter":"skip-fixture","fast":[{"name":"skip missing prerequisite","required_paths":["tools/harness/core/.runner-fixture-missing"],"command":["bash","-c","exit 91"]},{"name":"continue after skip","command":["bash","-c","printf after-skip-ok"]}],"full":[],"pr":[]}
JSON
  output="$(bash "$SCRIPT_PATH" fast "$rel/skip.json")" || fail 'Per-check prerequisite skip did not complete cleanly'
  grep -Fq 'check skipped' <<< "$output" || fail 'Missing prerequisite was not reported'
  grep -Fq 'after-skip-ok' <<< "$output" || fail 'Runner did not continue after a skipped check'
  mkdir -p "$tmp/nested"
  jq -cn --arg cwd "$rel/nested" '{schema_version:1,adapter:"dispatch-fixture",fast:[],full:[],pr:[{name:"dispatch",working_directory:$cwd,command:["pwd","-P"]}]}' > "$tmp/dispatch.json"
  output="$(bash "$SCRIPT_PATH" pr "$rel/dispatch.json")" || fail 'PR adapter command did not execute'
  grep -Fq "$tmp/nested" <<< "$output" || fail 'Configured working directory was not applied'
  mkdir -p "$outside/required"
  printf 'outside\n' > "$outside/required/sentinel"
  ln -s "$outside" "$tmp/escape"
  jq -cn --arg path "$rel/escape/required/sentinel" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",required_paths:[$path],command:["bash","-c","exit 0"]}],full:[],pr:[]}' > "$tmp/escape-required.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-required.json" 2>&1)"; then fail 'Runner accepted a required path that escapes the workspace'; fi
  grep -Fq 'required path escapes workspace root' <<< "$output" || fail 'Required-path symlink escape was not diagnosed'
  jq -cn --arg cwd "$rel/escape" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",working_directory:$cwd,command:["pwd"]}],full:[],pr:[]}' > "$tmp/escape-cwd.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-cwd.json" 2>&1)"; then fail 'Runner accepted a working directory that escapes the workspace'; fi
  grep -Fq 'working directory escapes workspace root' <<< "$output" || fail 'Working-directory symlink escape was not diagnosed'
  printf '{"schema_version":1,"adapter":"outside-config","fast":[],"full":[],"pr":[]}' > "$outside/config.json"
  ln -s "$outside/config.json" "$tmp/outside-config.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/outside-config.json" 2>&1)"; then fail 'Runner accepted a config symlink that escapes the workspace'; fi
  grep -Fq 'adapter config escapes workspace root' <<< "$output" || fail 'Config symlink escape was not diagnosed'
  cat > "$tmp/failure.json" <<'JSON'
{"schema_version":1,"adapter":"failure-fixture","fast":[{"name":"first failure","command":["bash","-c","exit 23"]},{"name":"second failure","command":["bash","-c","exit 24"]},{"name":"after failures","command":["bash","-c","printf after-failures-ok"]}],"full":[],"pr":[]}
JSON
  if output="$(bash "$SCRIPT_PATH" fast "$rel/failure.json" 2>&1)"; then fail 'Adapter command failures were swallowed'; fi
  grep -Fq 'first failure' <<< "$output" || fail 'First failure missing from summary'
  grep -Fq 'second failure' <<< "$output" || fail 'Second failure missing from summary'
  grep -Fq 'after-failures-ok' <<< "$output" || fail 'Runner stopped before later checks'
  printf '[harness] adapter runner self-test passed (prerequisites, dispatch, working directory and aggregate failures)\n'
  exit 0
fi

case "$MODE" in fast|full|pr) ;; *) fail 'mode must be fast, full or pr';; esac
[[ -n "$CONFIG" ]] || fail 'adapter config path is required'
safe_relative_path "$CONFIG" || fail 'adapter config must be a safe repository-relative path'
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
CONFIG_PATH="$ROOT/$CONFIG"
[[ -e "$CONFIG_PATH" || -L "$CONFIG_PATH" ]] || fail "adapter config missing: $CONFIG"
resolved_config="$(realpath -e -- "$CONFIG_PATH" 2>/dev/null)" || fail "adapter config cannot be resolved: $CONFIG"
[[ "$resolved_config" == "$ROOT/"* ]] || fail "adapter config escapes workspace root: $CONFIG"
CONFIG_PATH="$resolved_config"
[[ -f "$CONFIG_PATH" ]] || fail "adapter config is not a regular file: $CONFIG"
jq -e '.schema_version == 1 and (.adapter | type == "string" and length > 0)' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter config header: $CONFIG"
for mode in fast full pr; do jq -e --arg mode "$mode" '(.[$mode] // []) | type == "array"' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter mode array: $mode"; done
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
    candidate="$ROOT/$path"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      resolve_inside_root "$candidate" || fail "required path escapes workspace root or cannot be resolved: $path"
    else
      missing+=("$path")
    fi
  done < <(jq -r '.required_paths[]?' <<< "$entry")
  workdir="$(jq -r '.working_directory // ""' <<< "$entry")"
  workdir_abs=""
  if [[ -n "$workdir" ]]; then
    safe_relative_path "$workdir" || fail "Unsafe working directory: $workdir"
    candidate="$ROOT/$workdir"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      workdir_abs="$(realpath -e -- "$candidate" 2>/dev/null)" || fail "working directory cannot be resolved: $workdir"
      [[ "$workdir_abs" == "$ROOT/"* ]] || fail "working directory escapes workspace root: $workdir"
      [[ -d "$workdir_abs" ]] || fail "working directory is not a directory: $workdir"
    else
      missing+=("$workdir/")
    fi
  fi
  if ((${#missing[@]})); then printf '[ci] check skipped: %s; missing prerequisites:\n' "$name"; printf '  - %s\n' "${missing[@]}"; skipped=$((skipped+1)); continue; fi
  mapfile -t command < <(jq -r '.command[]' <<< "$entry")
  printf '[ci] run %s:' "$name"; [[ -n "$workdir" ]] && printf ' cwd=%s' "$workdir"; printf ' %q' "${command[@]}"; printf '\n'
  if [[ -n "$workdir" ]]; then
    if (cd "$workdir_abs" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  else
    if (cd "$ROOT" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  fi
done
printf '[ci] adapter checks complete: %s (%s); executed=%s skipped=%s failed=%s\n' "$MODE" "$(jq -r '.adapter' "$CONFIG_PATH")" "$ran" "$skipped" "$failed"
if ((failed)); then printf '[ci] failure summary:\n' >&2; printf '  - %s\n' "${failures[@]}" >&2; exit 1; fi
\n'* && "$path" != * ]] || return 1
  IFS='/' read -r -a parts <<< "$path"
  for part in "${parts[@]}"; do [[ -n "$part" && "$part" != . && "$part" != .. ]] || return 1; done
}
resolve_inside_root() {
  local candidate="$1" resolved
  resolved="$(realpath -e -- "$candidate" 2>/dev/null)" || return 1
  [[ "$resolved" == "$ROOT" || "$resolved" == "$ROOT/"* ]]
}

if [[ "$MODE" == --self-test ]]; then
  command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
  command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
  tmp="$(mktemp -d "$SCRIPT_DIR/.runner-test.XXXXXX")"
  outside="$(mktemp -d)"
  trap 'rm -rf "$tmp" "$outside"' EXIT
  rel="${tmp#"$ROOT"/}"
  cat > "$tmp/skip.json" <<'JSON'
{"schema_version":1,"adapter":"skip-fixture","fast":[{"name":"skip missing prerequisite","required_paths":["tools/harness/core/.runner-fixture-missing"],"command":["bash","-c","exit 91"]},{"name":"continue after skip","command":["bash","-c","printf after-skip-ok"]}],"full":[],"pr":[]}
JSON
  output="$(bash "$SCRIPT_PATH" fast "$rel/skip.json")" || fail 'Per-check prerequisite skip did not complete cleanly'
  grep -Fq 'check skipped' <<< "$output" || fail 'Missing prerequisite was not reported'
  grep -Fq 'after-skip-ok' <<< "$output" || fail 'Runner did not continue after a skipped check'
  mkdir -p "$tmp/nested"
  jq -cn --arg cwd "$rel/nested" '{schema_version:1,adapter:"dispatch-fixture",fast:[],full:[],pr:[{name:"dispatch",working_directory:$cwd,command:["pwd","-P"]}]}' > "$tmp/dispatch.json"
  output="$(bash "$SCRIPT_PATH" pr "$rel/dispatch.json")" || fail 'PR adapter command did not execute'
  grep -Fq "$tmp/nested" <<< "$output" || fail 'Configured working directory was not applied'
  mkdir -p "$outside/required"
  printf 'outside\n' > "$outside/required/sentinel"
  ln -s "$outside" "$tmp/escape"
  jq -cn --arg path "$rel/escape/required/sentinel" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",required_paths:[$path],command:["bash","-c","exit 0"]}],full:[],pr:[]}' > "$tmp/escape-required.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-required.json" 2>&1)"; then fail 'Runner accepted a required path that escapes the workspace'; fi
  grep -Fq 'required path escapes workspace root' <<< "$output" || fail 'Required-path symlink escape was not diagnosed'
  jq -cn --arg cwd "$rel/escape" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",working_directory:$cwd,command:["pwd"]}],full:[],pr:[]}' > "$tmp/escape-cwd.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-cwd.json" 2>&1)"; then fail 'Runner accepted a working directory that escapes the workspace'; fi
  grep -Fq 'working directory escapes workspace root' <<< "$output" || fail 'Working-directory symlink escape was not diagnosed'
  printf '{"schema_version":1,"adapter":"outside-config","fast":[],"full":[],"pr":[]}' > "$outside/config.json"
  ln -s "$outside/config.json" "$tmp/outside-config.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/outside-config.json" 2>&1)"; then fail 'Runner accepted a config symlink that escapes the workspace'; fi
  grep -Fq 'adapter config escapes workspace root' <<< "$output" || fail 'Config symlink escape was not diagnosed'
  cat > "$tmp/failure.json" <<'JSON'
{"schema_version":1,"adapter":"failure-fixture","fast":[{"name":"first failure","command":["bash","-c","exit 23"]},{"name":"second failure","command":["bash","-c","exit 24"]},{"name":"after failures","command":["bash","-c","printf after-failures-ok"]}],"full":[],"pr":[]}
JSON
  if output="$(bash "$SCRIPT_PATH" fast "$rel/failure.json" 2>&1)"; then fail 'Adapter command failures were swallowed'; fi
  grep -Fq 'first failure' <<< "$output" || fail 'First failure missing from summary'
  grep -Fq 'second failure' <<< "$output" || fail 'Second failure missing from summary'
  grep -Fq 'after-failures-ok' <<< "$output" || fail 'Runner stopped before later checks'
  printf '[harness] adapter runner self-test passed (prerequisites, dispatch, working directory and aggregate failures)\n'
  exit 0
fi

case "$MODE" in fast|full|pr) ;; *) fail 'mode must be fast, full or pr';; esac
[[ -n "$CONFIG" ]] || fail 'adapter config path is required'
safe_relative_path "$CONFIG" || fail 'adapter config must be a safe repository-relative path'
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
CONFIG_PATH="$ROOT/$CONFIG"
[[ -e "$CONFIG_PATH" || -L "$CONFIG_PATH" ]] || fail "adapter config missing: $CONFIG"
resolved_config="$(realpath -e -- "$CONFIG_PATH" 2>/dev/null)" || fail "adapter config cannot be resolved: $CONFIG"
[[ "$resolved_config" == "$ROOT/"* ]] || fail "adapter config escapes workspace root: $CONFIG"
CONFIG_PATH="$resolved_config"
[[ -f "$CONFIG_PATH" ]] || fail "adapter config is not a regular file: $CONFIG"
jq -e '.schema_version == 1 and (.adapter | type == "string" and length > 0)' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter config header: $CONFIG"
for mode in fast full pr; do jq -e --arg mode "$mode" '(.[$mode] // []) | type == "array"' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter mode array: $mode"; done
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
    candidate="$ROOT/$path"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      resolve_inside_root "$candidate" || fail "required path escapes workspace root or cannot be resolved: $path"
    else
      missing+=("$path")
    fi
  done < <(jq -r '.required_paths[]?' <<< "$entry")
  workdir="$(jq -r '.working_directory // ""' <<< "$entry")"
  workdir_abs=""
  if [[ -n "$workdir" ]]; then
    safe_relative_path "$workdir" || fail "Unsafe working directory: $workdir"
    candidate="$ROOT/$workdir"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      workdir_abs="$(realpath -e -- "$candidate" 2>/dev/null)" || fail "working directory cannot be resolved: $workdir"
      [[ "$workdir_abs" == "$ROOT/"* ]] || fail "working directory escapes workspace root: $workdir"
      [[ -d "$workdir_abs" ]] || fail "working directory is not a directory: $workdir"
    else
      missing+=("$workdir/")
    fi
  fi
  if ((${#missing[@]})); then printf '[ci] check skipped: %s; missing prerequisites:\n' "$name"; printf '  - %s\n' "${missing[@]}"; skipped=$((skipped+1)); continue; fi
  mapfile -t command < <(jq -r '.command[]' <<< "$entry")
  printf '[ci] run %s:' "$name"; [[ -n "$workdir" ]] && printf ' cwd=%s' "$workdir"; printf ' %q' "${command[@]}"; printf '\n'
  if [[ -n "$workdir" ]]; then
    if (cd "$workdir_abs" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  else
    if (cd "$ROOT" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  fi
done
printf '[ci] adapter checks complete: %s (%s); executed=%s skipped=%s failed=%s\n' "$MODE" "$(jq -r '.adapter' "$CONFIG_PATH")" "$ran" "$skipped" "$failed"
if ((failed)); then printf '[ci] failure summary:\n' >&2; printf '  - %s\n' "${failures[@]}" >&2; exit 1; fi
\r'* ]] || return 1
  IFS='/' read -r -a parts <<< "$path"
  for part in "${parts[@]}"; do [[ -n "$part" && "$part" != . && "$part" != .. ]] || return 1; done
}
resolve_inside_root() {
  local candidate="$1" resolved
  resolved="$(realpath -e -- "$candidate" 2>/dev/null)" || return 1
  [[ "$resolved" == "$ROOT" || "$resolved" == "$ROOT/"* ]]
}

if [[ "$MODE" == --self-test ]]; then
  command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
  command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
  tmp="$(mktemp -d "$SCRIPT_DIR/.runner-test.XXXXXX")"
  outside="$(mktemp -d)"
  trap 'rm -rf "$tmp" "$outside"' EXIT
  rel="${tmp#"$ROOT"/}"
  cat > "$tmp/skip.json" <<'JSON'
{"schema_version":1,"adapter":"skip-fixture","fast":[{"name":"skip missing prerequisite","required_paths":["tools/harness/core/.runner-fixture-missing"],"command":["bash","-c","exit 91"]},{"name":"continue after skip","command":["bash","-c","printf after-skip-ok"]}],"full":[],"pr":[]}
JSON
  output="$(bash "$SCRIPT_PATH" fast "$rel/skip.json")" || fail 'Per-check prerequisite skip did not complete cleanly'
  grep -Fq 'check skipped' <<< "$output" || fail 'Missing prerequisite was not reported'
  grep -Fq 'after-skip-ok' <<< "$output" || fail 'Runner did not continue after a skipped check'
  mkdir -p "$tmp/nested"
  jq -cn --arg cwd "$rel/nested" '{schema_version:1,adapter:"dispatch-fixture",fast:[],full:[],pr:[{name:"dispatch",working_directory:$cwd,command:["pwd","-P"]}]}' > "$tmp/dispatch.json"
  output="$(bash "$SCRIPT_PATH" pr "$rel/dispatch.json")" || fail 'PR adapter command did not execute'
  grep -Fq "$tmp/nested" <<< "$output" || fail 'Configured working directory was not applied'
  mkdir -p "$outside/required"
  printf 'outside\n' > "$outside/required/sentinel"
  ln -s "$outside" "$tmp/escape"
  jq -cn --arg path "$rel/escape/required/sentinel" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",required_paths:[$path],command:["bash","-c","exit 0"]}],full:[],pr:[]}' > "$tmp/escape-required.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-required.json" 2>&1)"; then fail 'Runner accepted a required path that escapes the workspace'; fi
  grep -Fq 'required path escapes workspace root' <<< "$output" || fail 'Required-path symlink escape was not diagnosed'
  jq -cn --arg cwd "$rel/escape" '{schema_version:1,adapter:"path-fixture",fast:[{name:"escape",working_directory:$cwd,command:["pwd"]}],full:[],pr:[]}' > "$tmp/escape-cwd.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/escape-cwd.json" 2>&1)"; then fail 'Runner accepted a working directory that escapes the workspace'; fi
  grep -Fq 'working directory escapes workspace root' <<< "$output" || fail 'Working-directory symlink escape was not diagnosed'
  printf '{"schema_version":1,"adapter":"outside-config","fast":[],"full":[],"pr":[]}' > "$outside/config.json"
  ln -s "$outside/config.json" "$tmp/outside-config.json"
  if output="$(bash "$SCRIPT_PATH" fast "$rel/outside-config.json" 2>&1)"; then fail 'Runner accepted a config symlink that escapes the workspace'; fi
  grep -Fq 'adapter config escapes workspace root' <<< "$output" || fail 'Config symlink escape was not diagnosed'
  cat > "$tmp/failure.json" <<'JSON'
{"schema_version":1,"adapter":"failure-fixture","fast":[{"name":"first failure","command":["bash","-c","exit 23"]},{"name":"second failure","command":["bash","-c","exit 24"]},{"name":"after failures","command":["bash","-c","printf after-failures-ok"]}],"full":[],"pr":[]}
JSON
  if output="$(bash "$SCRIPT_PATH" fast "$rel/failure.json" 2>&1)"; then fail 'Adapter command failures were swallowed'; fi
  grep -Fq 'first failure' <<< "$output" || fail 'First failure missing from summary'
  grep -Fq 'second failure' <<< "$output" || fail 'Second failure missing from summary'
  grep -Fq 'after-failures-ok' <<< "$output" || fail 'Runner stopped before later checks'
  printf '[harness] adapter runner self-test passed (prerequisites, dispatch, working directory and aggregate failures)\n'
  exit 0
fi

case "$MODE" in fast|full|pr) ;; *) fail 'mode must be fast, full or pr';; esac
[[ -n "$CONFIG" ]] || fail 'adapter config path is required'
safe_relative_path "$CONFIG" || fail 'adapter config must be a safe repository-relative path'
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
command -v realpath >/dev/null 2>&1 || fail 'Required utility missing: realpath'
CONFIG_PATH="$ROOT/$CONFIG"
[[ -e "$CONFIG_PATH" || -L "$CONFIG_PATH" ]] || fail "adapter config missing: $CONFIG"
resolved_config="$(realpath -e -- "$CONFIG_PATH" 2>/dev/null)" || fail "adapter config cannot be resolved: $CONFIG"
[[ "$resolved_config" == "$ROOT/"* ]] || fail "adapter config escapes workspace root: $CONFIG"
CONFIG_PATH="$resolved_config"
[[ -f "$CONFIG_PATH" ]] || fail "adapter config is not a regular file: $CONFIG"
jq -e '.schema_version == 1 and (.adapter | type == "string" and length > 0)' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter config header: $CONFIG"
for mode in fast full pr; do jq -e --arg mode "$mode" '(.[$mode] // []) | type == "array"' "$CONFIG_PATH" >/dev/null || fail "Invalid adapter mode array: $mode"; done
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
    candidate="$ROOT/$path"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      resolve_inside_root "$candidate" || fail "required path escapes workspace root or cannot be resolved: $path"
    else
      missing+=("$path")
    fi
  done < <(jq -r '.required_paths[]?' <<< "$entry")
  workdir="$(jq -r '.working_directory // ""' <<< "$entry")"
  workdir_abs=""
  if [[ -n "$workdir" ]]; then
    safe_relative_path "$workdir" || fail "Unsafe working directory: $workdir"
    candidate="$ROOT/$workdir"
    if [[ -e "$candidate" || -L "$candidate" ]]; then
      workdir_abs="$(realpath -e -- "$candidate" 2>/dev/null)" || fail "working directory cannot be resolved: $workdir"
      [[ "$workdir_abs" == "$ROOT/"* ]] || fail "working directory escapes workspace root: $workdir"
      [[ -d "$workdir_abs" ]] || fail "working directory is not a directory: $workdir"
    else
      missing+=("$workdir/")
    fi
  fi
  if ((${#missing[@]})); then printf '[ci] check skipped: %s; missing prerequisites:\n' "$name"; printf '  - %s\n' "${missing[@]}"; skipped=$((skipped+1)); continue; fi
  mapfile -t command < <(jq -r '.command[]' <<< "$entry")
  printf '[ci] run %s:' "$name"; [[ -n "$workdir" ]] && printf ' cwd=%s' "$workdir"; printf ' %q' "${command[@]}"; printf '\n'
  if [[ -n "$workdir" ]]; then
    if (cd "$workdir_abs" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  else
    if (cd "$ROOT" && "${command[@]}"); then ran=$((ran+1)); else status=$?; failed=$((failed+1)); failures+=("$name (exit $status)"); printf '[ci] FAILED %s (exit %s)\n' "$name" "$status" >&2; fi
  fi
done
printf '[ci] adapter checks complete: %s (%s); executed=%s skipped=%s failed=%s\n' "$MODE" "$(jq -r '.adapter' "$CONFIG_PATH")" "$ran" "$skipped" "$failed"
if ((failed)); then printf '[ci] failure summary:\n' >&2; printf '  - %s\n' "${failures[@]}" >&2; exit 1; fi
