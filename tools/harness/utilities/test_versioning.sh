#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/harness-versioning.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT
fail() { printf '[version-test] ERROR: %s\n' "$*" >&2; exit 1; }
log() { printf '[version-test] %s\n' "$*"; }

remote="$TMP/remote.git"
repo="$TMP/repo"
fixtures="$TMP/fixtures"
mkdir -p "$TMP/bin" "$fixtures"
git init --bare --quiet "$remote"
git init --quiet --initial-branch=main "$repo"
git -C "$repo" config user.name 'Harness Version Test'
git -C "$repo" config user.email 'harness-version-test@example.invalid'
printf '1.4\n' > "$repo/VERSION"
printf 'baseline\n' > "$repo/README.md"
git -C "$repo" add VERSION README.md
git -C "$repo" commit -qm 'Version counter baseline'
baseline_sha="$(git -C "$repo" rev-parse HEAD)"
baseline_epoch="$(git -C "$repo" show -s --format=%ct "$baseline_sha")"
git -C "$repo" remote add origin "$remote"
git -C "$repo" push -q -u origin main
git -C "$repo" checkout -qb dev
git -C "$repo" push -q -u origin dev

cat > "$TMP/bin/gh" <<'MOCK_GH'
#!/usr/bin/env bash
set -Eeuo pipefail
case "$*" in
  *'base=main'*) cat "$GH_FIXTURE_DIR/main.json" ;;
  *'base=dev'*) cat "$GH_FIXTURE_DIR/dev.json" ;;
  *) printf '[version-test] unexpected mock API request: %s\n' "$*" >&2; exit 2 ;;
esac
MOCK_GH
chmod +x "$TMP/bin/gh"
export PATH="$TMP/bin:$PATH" GH_FIXTURE_DIR="$fixtures" GITHUB_REPOSITORY='example/harness' GH_TOKEN='test-token'

stamp() { date -u -d "@$1" +'%Y-%m-%dT%H:%M:%SZ'; }
write_prs() {
  local branch="$1" count="$2" first_epoch="$3" i timestamp
  : > "$fixtures/$branch.json"
  printf '[' > "$fixtures/$branch.json"
  for ((i=1; i<=count; i++)); do
    timestamp="$(stamp "$((first_epoch + (i - 1) * 60))")"
    ((i == 1)) || printf ',' >> "$fixtures/$branch.json"
    printf '{"merged_at":"%s"}' "$timestamp" >> "$fixtures/$branch.json"
  done
  printf ']\n' >> "$fixtures/$branch.json"
}
write_event() {
  local target="$1" source="$2" number="$3" timestamp="$4" merged="${5:-true}"
  jq -cn --arg target "$target" --arg source "$source" --arg timestamp "$timestamp" \
    --argjson number "$number" --argjson merged "$merged" \
    '{pull_request:{number:$number,merged:$merged,merged_at:$timestamp,base:{ref:$target},head:{ref:$source}}}' > "$TMP/event.json"
  export GITHUB_EVENT_PATH="$TMP/event.json"
  export GITHUB_EVENT_NAME=pull_request
}
write_push_event() {
  local branch="$1" sha="$2"
  printf '{}\n' > "$TMP/event.json"
  export GITHUB_EVENT_PATH="$TMP/event.json" GITHUB_EVENT_NAME=push GITHUB_REF_NAME="$branch" GITHUB_REF="refs/heads/$branch" GITHUB_SHA="$sha"
}

run_publish() {
  bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --baseline-version 1.4.0 --baseline-commit "$baseline_sha"
}
assert_version() {
  local expected="$1" actual
  actual="$(tr -d '\r\n' < "$repo/VERSION")"
  [[ "$actual" == "$expected" ]] || fail "VERSION=$actual, expected $expected"
}

log 'verify an unmerged PR cannot advance the version'
write_prs main 0 "$((baseline_epoch + 60))"
write_prs dev 0 "$((baseline_epoch + 60))"
write_event dev feature/not-merged 1 "$(stamp "$((baseline_epoch + 60))")" false
run_publish
assert_version 1.4

log 'merge one feature PR into dev; advance only the dev counter'
git -C "$repo" checkout -qb feature/one dev
printf 'one\n' > "$repo/one.txt"
git -C "$repo" add one.txt
git -C "$repo" commit -qm 'First feature'
git -C "$repo" checkout -q dev
git -C "$repo" merge --no-ff -qm 'Merge feature one' feature/one
git -C "$repo" push -q origin dev
write_prs main 0 "$((baseline_epoch + 60))"
write_prs dev 1 "$((baseline_epoch + 60))"
dev_merge_sha="$(git -C "$repo" rev-parse HEAD)"
printf '[{"number":2,"merged_at":"%s","merge_commit_sha":"%s","head":{"ref":"feature/one"}}]\n' "$(stamp "$((baseline_epoch + 60))")" "$dev_merge_sha" > "$fixtures/dev.json"
write_push_event dev "$dev_merge_sha"
run_publish
assert_version 1.4.1
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.4.1; then fail 'dev merge unexpectedly published a release tag'; fi

log 'repeat the same dev event idempotently'
first_dev_version_commit="$(git -C "$repo" rev-parse HEAD)"
run_publish
[[ "$(git -C "$repo" rev-parse HEAD)" == "$first_dev_version_commit" ]] || fail 'duplicate dev event created another version commit'

log 'merge a second feature PR into dev; preserve the main counter'
git -C "$repo" checkout -qb feature/two dev
printf 'two\n' > "$repo/two.txt"
git -C "$repo" add two.txt
git -C "$repo" commit -qm 'Second feature'
git -C "$repo" checkout -q dev
git -C "$repo" merge --no-ff -qm 'Merge feature two' feature/two
git -C "$repo" push -q origin dev
write_prs main 0 "$((baseline_epoch + 60))"
write_prs dev 2 "$((baseline_epoch + 60))"
write_event dev feature/two 3 "$(stamp "$((baseline_epoch + 120))")"
run_publish
assert_version 1.4.2

log 'rerun the older dev event; do not downgrade the version'
dev_merge_sha="$(git -C "$repo" rev-parse HEAD)"
printf '[{"number":2,"merged_at":"%s","merge_commit_sha":"%s","head":{"ref":"feature/one"}}]\n' "$(stamp "$((baseline_epoch + 60))")" "$dev_merge_sha" > "$fixtures/dev.json"
write_push_event dev "$dev_merge_sha"
run_publish
assert_version 1.4.2

log 'merge dev into main; increment main and retain the dev count'
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Release dev to main' dev
git -C "$repo" push -q origin main
write_prs main 1 "$((baseline_epoch + 180))"
write_prs dev 2 "$((baseline_epoch + 60))"
write_event main dev 4 "$(stamp "$((baseline_epoch + 180))")"
run_publish
assert_version 1.5.2
release_sha="$(git -C "$repo" rev-parse HEAD)"
remote_release_sha="$(git --git-dir="$remote" rev-parse --verify 'refs/tags/1.5.2^{commit}')"
[[ "$remote_release_sha" == "$release_sha" ]] || fail "release tag points to $remote_release_sha, expected $release_sha"

log 'repeat the main event idempotently'
run_publish
[[ "$(git -C "$repo" rev-parse HEAD)" == "$release_sha" ]] || fail 'duplicate main event created another version commit'

log 'merge another PR into main; increment only the main counter'
git -C "$repo" checkout -qb feature/main-only main
printf 'main-only\n' > "$repo/main-only.txt"
git -C "$repo" add main-only.txt
git -C "$repo" commit -qm 'Main-only change'
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Merge main-only change' feature/main-only
git -C "$repo" push -q origin main
write_prs main 2 "$((baseline_epoch + 180))"
write_prs dev 2 "$((baseline_epoch + 60))"
write_event main feature/main-only 5 "$(stamp "$((baseline_epoch + 240))")"
run_publish
assert_version 1.6.2

log 'reject a manually changed VERSION in a PR'
git -C "$repo" checkout -qb feature/manual-version main
printf '1.99.99\n' > "$repo/VERSION"
git -C "$repo" add VERSION
git -C "$repo" commit -qm 'Manual version change'
manual_sha="$(git -C "$repo" rev-parse HEAD)"
if bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$release_sha" --head-sha "$manual_sha" --initial-commit "$baseline_sha" >/dev/null 2>&1; then
  fail 'manual PR VERSION change unexpectedly passed'
fi

log 'reject movement of an already-published immutable tag'
wrong_tag_object="$(git --git-dir="$remote" rev-parse refs/tags/1.5.2)"
git --git-dir="$remote" update-ref refs/tags/1.6.2 "$wrong_tag_object"
write_event main feature/main-only 5 "$(stamp "$((baseline_epoch + 240))")"
if run_publish >/dev/null 2>&1; then fail 'moved immutable release tag unexpectedly passed'; fi

log 'PASS: three-part counters, dev tracking, main-only tags, event idempotence, stale-event protection and PR immutability'
