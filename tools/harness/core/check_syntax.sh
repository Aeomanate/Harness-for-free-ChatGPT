#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
ROOT="${HARNESS_REPOSITORY_ROOT:-$SCRIPT_ROOT}"
fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
cd "$ROOT"
[[ -d "$ROOT/tools/harness" ]] || fail "Harness tools directory is missing: $ROOT/tools/harness"
printf '[harness] validate shell syntax under tools/harness\n'
count=0
while IFS= read -r -d '' script; do
  bash -n "$script" || fail "Shell syntax: ${script#"$ROOT/"}"
  count=$((count+1))
done < <(find "$ROOT/tools/harness" -type f -name '*.sh' -print0)
((count > 0)) || fail 'No Harness shell scripts were found'
printf '[harness] shell syntax checks passed (%s scripts)\n' "$count"
