#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/harness-versioning.XXXXXX")"
trap 'rm -rf -- "$TMP"' EXIT
fail() { printf '[version-test] ERROR: %s\\n' "$*" >&2; exit 1; }
log() { printf '[version-test] %s\\n' "$*"; }

remote="$TMP/remote.git"
repo="$TMP/repo"
git init --bare --quiet "$remote"
git init --quiet --initial-branch=main "$repo"
git -C "$repo" config user.name 'Harness Version Test'
git -C "$repo" config user.email 'harness-version-test@example.invalid'
printf 'baseline\\n' > "$repo/README.md"
git -C "$repo" add README.md
git -C "$repo" commit -qm 'Initial release baseline'
initial_sha="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" remote add origin "$remote"
git -C "$repo" push -q -u origin main

log 'publish immutable 1.0 baseline from a feature branch'
git -C "$repo" checkout -qb feature/version-1.1
printf 'first feature\\n' > "$repo/feature.txt"
git -C "$repo" add feature.txt
git -C "$repo" commit -qm 'First feature without version bump'
feature_sha="$(git -C "$repo" rev-parse HEAD)"
bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$initial_sha" --head-sha "$feature_sha" --initial-commit "$initial_sha"
GITHUB_REF=refs/heads/feature/version-1.1 bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
remote_initial="$(git --git-dir="$remote" rev-parse --verify 'refs/tags/1.0^{commit}')"
[[ "$remote_initial" == "$initial_sha" ]] || fail "remote 1.0 tag mismatch: $remote_initial"

log 'reject a PR that manually changes VERSION'
printf '1.1\\n' > "$repo/VERSION"
git -C "$repo" add VERSION
git -C "$repo" commit -qm 'Manual PR version bump'
manual_sha="$(git -C "$repo" rev-parse HEAD)"
if bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$feature_sha" --head-sha "$manual_sha" --initial-commit "$initial_sha" >/dev/null 2>&1; then
  fail 'manual PR VERSION change unexpectedly passed'
fi
git -C "$repo" reset --hard -q "$feature_sha"

log 'merge feature and automatically publish 1.1 from main'
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Merge first feature' feature/version-1.1
git -C "$repo" push -q origin main
GITHUB_REF=refs/heads/main bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
main_1_1="$(git -C "$repo" rev-parse HEAD)"
[[ "$(git -C "$repo" show "$main_1_1:VERSION" | tr -d '\\r\\n')" == '1.1' ]] || fail 'main VERSION was not advanced to 1.1'
remote_1_1="$(git --git-dir="$remote" rev-parse --verify 'refs/tags/1.1^{commit}')"
[[ "$remote_1_1" == "$main_1_1" ]] || fail "remote 1.1 tag mismatch: $remote_1_1"

log 'repeat main publication idempotently'
GITHUB_REF=refs/heads/main bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
[[ "$(git -C "$repo" rev-parse HEAD)" == "$main_1_1" ]] || fail 'idempotent publication created another VERSION commit'

log 'keep VERSION unchanged in the next PR and publish 1.2 after merge'
git -C "$repo" checkout -qb feature/version-1.2 main
printf 'second feature\\n' > "$repo/feature-2.txt"
git -C "$repo" add feature-2.txt
git -C "$repo" commit -qm 'Second feature without version bump'
next_feature_sha="$(git -C "$repo" rev-parse HEAD)"
bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$main_1_1" --head-sha "$next_feature_sha" --initial-commit "$initial_sha"
GITHUB_REF=refs/heads/feature/version-1.2 bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.2; then
  fail 'feature branch unexpectedly published version 1.2'
fi
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Merge second feature' feature/version-1.2
git -C "$repo" push -q origin main
GITHUB_REF=refs/heads/main bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
main_1_2="$(git -C "$repo" rev-parse HEAD)"
[[ "$(git -C "$repo" show "$main_1_2:VERSION" | tr -d '\\r\\n')" == '1.2' ]] || fail 'main VERSION was not advanced to 1.2'
remote_1_2="$(git --git-dir="$remote" rev-parse --verify 'refs/tags/1.2^{commit}')"
[[ "$remote_1_2" == "$main_1_2" ]] || fail "remote 1.2 tag mismatch: $remote_1_2"

log 'reject movement of an already-published immutable tag'
wrong_tag_object="$(git --git-dir="$remote" rev-parse refs/tags/1.1)"
git --git-dir="$remote" update-ref refs/tags/1.0 "$wrong_tag_object"
if GITHUB_REF=refs/heads/feature/version-1.2 bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha" >/dev/null 2>&1; then
  fail 'moved immutable release tag unexpectedly passed'
fi

log 'PASS: PR version immutability, main-only auto-increment, immutable tags and idempotence'
