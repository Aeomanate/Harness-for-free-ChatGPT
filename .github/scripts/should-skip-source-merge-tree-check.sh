#!/usr/bin/env bash
set -Eeuo pipefail

fail() { printf '[refresh-merge-tree] ERROR: %s\n' "$*" >&2; exit 2; }

should_skip_source_check() {
  local base_ref="$1" head_sha="$2" dev_sha="$3"
  [[ -n "$base_ref" && "$base_ref" != "main" && "$base_ref" != "dev" &&
    "$head_sha" =~ ^[0-9a-f]{40}$ && "$dev_sha" =~ ^[0-9a-f]{40}$ &&
    "$head_sha" == "$dev_sha" ]]
}

if [[ "${1:-}" == "--self-test" ]]; then
  exact_dev="aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
  stale_dev="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
  should_skip_source_check "feature/example" "$exact_dev" "$exact_dev" || fail 'exact current-dev refresh into a feature base was not recognized'
  if should_skip_source_check "feature/example" "$stale_dev" "$exact_dev"; then fail 'stale source head was incorrectly exempted'; fi
  if should_skip_source_check "dev" "$exact_dev" "$exact_dev"; then fail 'dev base was incorrectly exempted'; fi
  if should_skip_source_check "main" "$exact_dev" "$exact_dev"; then fail 'main base was incorrectly exempted'; fi
  if should_skip_source_check "" "$exact_dev" "$exact_dev"; then fail 'missing base ref was incorrectly exempted'; fi
  if should_skip_source_check "feature/example" "exact-dev" "$exact_dev"; then fail 'malformed head SHA was incorrectly exempted'; fi
  if should_skip_source_check "feature/example" "$exact_dev" "exact-dev"; then fail 'malformed dev SHA was incorrectly exempted'; fi
  printf '[refresh-merge-tree] self-test passed (exact dev, stale head, protected/missing bases and malformed SHAs)\n'
  exit 0
fi

[[ $# -eq 3 ]] || fail 'expected BASE_REF PR_HEAD_SHA CURRENT_DEV_SHA'
if should_skip_source_check "$1" "$2" "$3"; then
  exit 0
fi
exit 1
