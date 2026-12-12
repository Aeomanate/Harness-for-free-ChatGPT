#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
DEFAULT_ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
ROOT="${HARNESS_REPOSITORY_ROOT:-$DEFAULT_ROOT}"
SCRIPT_PATH="$SCRIPT_DIR/$(basename -- "${BASH_SOURCE[0]}")"
fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
if [[ "${1:-}" == --self-test ]]; then
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' EXIT
  mkdir -p "$tmp/empty-root"
  if output="$(HARNESS_REPOSITORY_ROOT="$tmp/empty-root" bash "$SCRIPT_PATH" 2>&1)"; then fail 'Syntax checker accepted a workspace without tools/harness'; fi
  grep -Fq 'Expected Harness shell directory is missing' <<< "$output" || fail 'Missing Harness input was not diagnosed'
  printf '[harness] syntax checker self-test passed (missing root inputs rejected).\n'
  exit 0
fi
[[ -d "$ROOT" ]] || fail "Harness workspace root does not exist: $ROOT"
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "Cannot resolve Harness workspace root: $ROOT"
SHELL_ROOT="$ROOT/tools/harness"
[[ -d "$SHELL_ROOT" && -r "$SHELL_ROOT" ]] || fail "Expected Harness shell directory is missing: $SHELL_ROOT"
TMP="$(mktemp)"
trap 'rm -f -- "$TMP"' EXIT
printf '[harness] validate shell syntax under %s\n' "$SHELL_ROOT"
find "$SHELL_ROOT" -type f -name '*.sh' -print0 > "$TMP" || fail "Cannot enumerate shell scripts under $SHELL_ROOT"
mapfile -d '' scripts < "$TMP"
(( ${#scripts[@]} > 0 )) || fail "No shell scripts found under $SHELL_ROOT"
for script in "${scripts[@]}"; do
  bash -n "$script" || fail "Shell syntax: ${script#"$ROOT/"}"
done
printf '[harness] shell syntax checks passed (%s scripts)\n' "${#scripts[@]}"
