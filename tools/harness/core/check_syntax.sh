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
printf '[harness] validate JavaScript syntax under .github/scripts\n'
js_count=0
if [[ -d "$ROOT/.github/scripts" ]]; then
  command -v node >/dev/null 2>&1 || fail 'Node.js is required to validate .github/scripts'
  while IFS= read -r -d '' script; do
    node --check "$script" || fail "JavaScript syntax: ${script#"$ROOT/"}"
    js_count=$((js_count+1))
  done < <(find "$ROOT/.github/scripts" -type f -name '*.js' -print0)
fi
printf '[harness] JavaScript syntax checks passed (%s scripts)\n' "$js_count"
