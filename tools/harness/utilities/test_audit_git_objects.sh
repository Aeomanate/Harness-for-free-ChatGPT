#!/usr/bin/env bash
set -Eeuo pipefail

TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
REPO="$TMP/repo"
mkdir -p "$REPO/tools/harness/utilities"
SCRIPT="$(cd "$(dirname "$0")" && pwd -P)/audit_git_objects.sh"
cp "$SCRIPT" "$REPO/tools/harness/utilities/audit_git_objects.sh"
git -C "$REPO" init -q -b main
git -C "$REPO" config user.name "Harness Test"
git -C "$REPO" config user.email "harness-test@example.invalid"
printf 'A historical confidential marker for generic review.\n' > "$REPO/review.txt"
printf '\000NDA-CUSTOM-TEST-MARKER\000' > "$REPO/binary.dat"
git -C "$REPO" add review.txt binary.dat
git -C "$REPO" commit -qm "NDA-COMMIT-TEST-MARKER fixture"
DANGLING_SHA="$(printf 'NDA-DANGLING-TEST-MARKER' | git -C "$REPO" hash-object -w --stdin)"
cat > "$TMP/denylist.txt" <<'PATTERNS'
NDA-(CUSTOM|DANGLING|COMMIT)-TEST-MARKER
PATTERNS

if (cd "$REPO" && bash tools/harness/utilities/audit_git_objects.sh --output snapshot/strict.json --denylist "$TMP/denylist.txt" --strict >/dev/null 2>&1); then
  echo "strict audit accepted custom denylist findings" >&2
  exit 1
fi
jq -e --arg dangling "$DANGLING_SHA" '.coverage.nda_specific_coverage == "custom-denylist-configured" and .summary.custom_pattern_objects >= 3 and any(.findings[]; .object_id == $dangling and .object_type == "blob")' "$REPO/snapshot/strict.json" >/dev/null || {
  echo "custom denylist or unreachable-object coverage missing" >&2
  exit 1
}
if grep -E 'NDA-(CUSTOM|DANGLING|COMMIT)-TEST-MARKER' "$REPO/snapshot/strict.json"; then
  echo "history audit report leaked matched content" >&2
  exit 1
fi
printf 'PASS: text, binary, commit metadata and unreachable blobs scanned without content disclosure\n'

(cd "$REPO" && bash tools/harness/utilities/audit_git_objects.sh --output snapshot/generic.json >/dev/null)
jq -e '.coverage.nda_specific_coverage == "generic-markers-only" and .summary.generic_marker_objects > 0 and .coverage.all_object_count > .coverage.reachable_object_count' "$REPO/snapshot/generic.json" >/dev/null || {
  echo "generic marker or full object-database coverage missing" >&2
  exit 1
}
printf 'PASS: generic-only coverage and unreachable object count reported\n'

printf '[' > "$TMP/invalid-patterns.txt"
if (cd "$REPO" && bash tools/harness/utilities/audit_git_objects.sh --output snapshot/invalid.json --denylist "$TMP/invalid-patterns.txt" >/dev/null 2>&1); then
  echo "invalid denylist regular expression was accepted" >&2
  exit 1
fi
printf 'PASS: invalid denylist patterns rejected\n'

printf 'version https://git-lfs.github.com/spec/v1\noid sha256:%064d\nsize 10\n' 0 > "$REPO/lfs-pointer.txt"
git -C "$REPO" add lfs-pointer.txt
git -C "$REPO" commit -qm "Add LFS pointer fixture"
(cd "$REPO" && bash tools/harness/utilities/audit_git_objects.sh --output snapshot/lfs.json >/dev/null)
jq -e '.coverage.lfs.pointer_count == 1 and .coverage.complete == false and .coverage.lfs.missing_count == 1' "$REPO/snapshot/lfs.json" >/dev/null || {
  echo "unavailable LFS object was not reported as incomplete" >&2
  exit 1
}
printf 'PASS: unavailable LFS object coverage reported as incomplete\n'
