#!/usr/bin/env bash
set -Eeuo pipefail

fail() { printf '[refresh-merge-tree] ERROR: %s\\n' "$*" >&2; exit 2; }

should_skip_source_check() {
  local base_ref="$1" head_sha="$2" dev_sha="$3"
  [[ "$base_ref" != "main" && "$base_ref" != "dev" && "$head_sha" == "$dev_sha" ]]
}

if [[ "${1:-}" == "--self-test" ]]; then
  should_skip_source_check "feature/example" "exact-dev" "exact-dev" || fail 'exact current-dev refresh into a feature base was not recognized'
  if should_skip_source_check "feature/example" "stale-dev" "exact-dev"; then fail 'stale source head was incorrectly exempted'; fi
  if should_skip_source_check "dev" "exact-dev" "exact-dev"; then fail 'dev base was incorrectly exempted'; fi
  if should_skip_source_check "main" "exact-dev" "exact-dev"; then fail 'main base was incorrectly exempted'; fi
  printf '[refresh-merge-tree] self-test passed (exact dev, stale head, dev base and main base)\\n'
  exit 0
fi

[[ $# -eq 3 ]] || fail 'expected BASE_REF PR_HEAD_SHA CURRENT_DEV_SHA'
if should_skip_source_check "$1" "$2" "$3"; then
  exit 0
fi
exit 1
