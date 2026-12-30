#!/usr/bin/env bash
set -Eeuo pipefail
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
REPO="$TMP/repo"
mkdir -p "$REPO/tools/harness/utilities"
cp "$(dirname "$0")/audit_cover_letter_history.py" "$REPO/tools/harness/utilities/"
git -C "$REPO" init -q -b main
git -C "$REPO" config user.name "Harness Test"
git -C "$REPO" config user.email "harness-test@example.invalid"
printf 'GitHub Options+ Logi marker in unrelated source.\n' > "$REPO/source.txt"
git -C "$REPO" add source.txt
git -C "$REPO" commit -qm "Mention GitHub Options+ Logi in unrelated metadata"
(cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" python3 tools/harness/utilities/audit_cover_letter_history.py --output snapshot/none.json)
jq -e '.scope == "historical cover-letter file blobs only" and .coverage.candidate_paths == [] and .summary.finding_count == 0 and .summary.complete == true' "$REPO/snapshot/none.json" >/dev/null
printf 'PASS: no cover-letter history needs no NDA secret and unrelated content is excluded\n'

mkdir -p "$REPO/examples"
printf 'Cover letter mentions Logi, GitHub Actions and Options+.\n' > "$REPO/examples/cover-letter.txt"
git -C "$REPO" add examples/cover-letter.txt
git -C "$REPO" commit -qm "Add cover letter fixture"
rm "$REPO/examples/cover-letter.txt"
git -C "$REPO" add -u
git -C "$REPO" commit -qm "Remove cover letter fixture"
(cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" python3 tools/harness/utilities/audit_cover_letter_history.py --output snapshot/history.json)
jq -e '.coverage.candidate_paths == ["examples/cover-letter.txt"] and .summary.finding_count == 1 and (.findings[0].pattern_ids | length) == 3 and .summary.complete == true' "$REPO/snapshot/history.json" >/dev/null
if grep -E 'Logi|GitHub|Options\\+' "$REPO/snapshot/history.json"; then
  echo "audit report leaked matched content" >&2
  exit 1
fi
printf 'PASS: deleted historical cover letter is scanned and matched content is not disclosed\n'
