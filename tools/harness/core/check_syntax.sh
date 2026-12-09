#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="${GITHUB_WORKSPACE:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)}"
fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
cd "$ROOT"
printf '[harness] validate shell syntax under tools/harness\n'
count=0
while IFS= read -r -d '' script; do
  bash -n "$script" || fail "Shell syntax: ${script#"$ROOT/"}"
  count=$((count+1))
done < <(find "$ROOT/tools/harness" -type f -name '*.sh' -print0)
printf '[harness] shell syntax checks passed (%s scripts)\n' "$count"
