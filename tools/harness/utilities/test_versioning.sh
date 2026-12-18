#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/harness-versioning.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT
fail() { printf '[version-test] ERROR: %s\n' "$*" >&2; exit 1; }
log() { printf '[version-test] %s\n' "$*"; }
remote="$TMP/remote.git"
repo="$TMP/repo"
git init --bare --quiet "$remote"
git init --quiet --initial-branch=main "$repo"
git -C "$repo" config user.name 'Harness Version Test'
git -C "$repo" config user.email 'harness-version-test@example.invalid'
printf '1.4\n' > "$repo/VERSION"
printf 'baseline\n' > "$repo/README.md"
git -C "$repo" add VERSION README.md
git -C "$repo" commit -qm 'Initial three-part versioning baseline'
baseline_sha="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" remote add origin "$remote"
git -C "$repo" push -q -u origin main
git -C "$repo" branch dev
git -C "$repo" push -q origin dev
log 'PR version validation accepts the legacy baseline but rejects manual changes'
git -C "$repo" checkout -q -b feature/version-check main
printf 'unchanged version\n' > "$repo/version-check.txt"
git -C "$repo" add version-check.txt
git -C "$repo" commit -qm 'Check unchanged version'
pr_head="$(git -C "$repo" rev-parse HEAD)"
bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$baseline_sha" --head-sha "$pr_head"
printf '1.4.1\n' > "$repo/VERSION"
git -C "$repo" add VERSION
git -C "$repo" commit -qm 'Manual version change'
manual_head="$(git -C "$repo" rev-parse HEAD)"
if bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$baseline_sha" --head-sha "$manual_head" >/dev/null 2>&1; then fail 'manual PR VERSION change unexpectedly passed'; fi
git -C "$repo" checkout -q dev
publish() {
  local branch="$1" merge_sha="$2"
  GITHUB_REF="refs/heads/$branch" GITHUB_SHA="$merge_sha" bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --baseline-sha "$baseline_sha" --baseline-version 1.4.0
}
merge_feature() {
  local branch="$1" file="$2" content="$3" target="$4"
  git -C "$repo" fetch -q origin "$target"
  git -C "$repo" checkout -q "$target"
  git -C "$repo" reset --hard -q "origin/$target"
  git -C "$repo" checkout -q -b "$branch" "$target"
  printf '%s\n' "$content" > "$repo/$file"
  git -C "$repo" add "$file"
  git -C "$repo" commit -qm "Add $file"
  git -C "$repo" checkout -q "$target"
  git -C "$repo" merge --no-ff -qm "Merge $branch" "$branch"
  git -C "$repo" push -q origin "$target"
  git -C "$repo" rev-parse HEAD
}
assert_version() {
  local branch="$1" expected="$2" actual
  actual="$(git -C "$repo" show "origin/$branch:VERSION" | tr -d '\r\n')"
  [[ "$actual" == "$expected" ]] || fail "$branch VERSION=$actual; expected $expected"
  log "verified $branch VERSION=$expected"
}
log 'merge first feature into dev; publish 1.4.1 and baseline tag 1.4.0'
merge_one="$(merge_feature feature/one one.txt one dev)"
publish dev "$merge_one"
assert_version dev 1.4.1
[[ "$(git --git-dir="$remote" rev-parse 'refs/tags/1.4.0^{commit}')" == "$baseline_sha" ]] || fail 'baseline tag 1.4.0 does not point to the baseline commit'
log 'rerun the same dev publication; it must be idempotent'
head_before="$(git --git-dir="$remote" rev-parse refs/heads/dev)"
publish dev "$merge_one"
head_after="$(git --git-dir="$remote" rev-parse refs/heads/dev)"
[[ "$head_before" == "$head_after" ]] || fail 'duplicate merge event created another version commit'
log 'merge second feature into dev; publish 1.4.2'
merge_two="$(merge_feature feature/two two.txt two dev)"
publish dev "$merge_two"
assert_version dev 1.4.2
log 'merge dev into main; advance main counter and reset development counter to 1.5.0'
git -C "$repo" fetch -q origin main dev
git -C "$repo" checkout -q main
git -C "$repo" reset --hard -q origin/main
git -C "$repo" merge --no-ff -qm 'Merge dev release' origin/dev
git -C "$repo" push -q origin main
main_merge="$(git -C "$repo" rev-parse HEAD)"
publish main "$main_merge"
assert_version main 1.5.0
dev_before_sync="$(git -C "$repo" rev-parse origin/dev)"
main_release_head="$(git -C "$repo" rev-parse origin/main)"
bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$dev_before_sync" --head-sha "$main_release_head" --allow-main-sync
if bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$dev_before_sync" --head-sha "$main_release_head" >/dev/null 2>&1; then
  fail 'main-to-dev VERSION change unexpectedly passed without the sync exception'
fi
main_tag="$(git --git-dir="$remote" rev-parse 'refs/tags/1.5.0^{commit}')"
[[ "$main_tag" == "$(git --git-dir="$remote" rev-parse refs/heads/main)" ]] || fail 'main tag does not point to the release version commit'
log 'merge main back into dev; synchronize VERSION without incrementing D'
git -C "$repo" fetch -q origin main dev
git -C "$repo" checkout -q dev
git -C "$repo" reset --hard -q origin/dev
git -C "$repo" merge --no-ff -qm 'Synchronize main release into dev' origin/main
git -C "$repo" push -q origin dev
sync_merge="$(git -C "$repo" rev-parse HEAD)"
publish dev "$sync_merge"
assert_version dev 1.5.0
log 'merge a post-release feature into dev; restart D at 1'
merge_three="$(merge_feature feature/three three.txt three dev)"
publish dev "$merge_three"
assert_version dev 1.5.1
log 'direct commit on dev must not count as a merge'
git -C "$repo" fetch -q origin dev
git -C "$repo" checkout -q dev
git -C "$repo" reset --hard -q origin/dev
printf 'direct\n' > "$repo/direct.txt"
git -C "$repo" add direct.txt
git -C "$repo" commit -qm 'Direct change is not a merge'
git -C "$repo" push -q origin dev
publish dev "$(git -C "$repo" rev-parse HEAD)"
assert_version dev 1.5.1
log 'reject movement of an immutable release tag'
wrong_target="$(git --git-dir="$remote" rev-parse refs/tags/1.5.0^{commit})"
git --git-dir="$remote" update-ref refs/tags/1.4.1 "$wrong_target"
if publish dev "$merge_one" >/dev/null 2>&1; then fail 'moved immutable tag 1.4.1 unexpectedly passed'; fi
log 'PASS: dev/main counters, reset, main-to-dev sync, tag immutability and idempotence'
