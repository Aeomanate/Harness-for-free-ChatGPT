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
printf 'baseline\n' > "$repo/README.md"
git -C "$repo" add README.md
git -C "$repo" commit -qm 'Initial release baseline'
initial_sha="$(git -C "$repo" rev-parse HEAD)"
git -C "$repo" remote add origin "$remote"
git -C "$repo" push -q -u origin main

log 'validate first PR version bump 1.0 -> 1.1'
printf '1.1\n' > "$repo/VERSION"
git -C "$repo" add VERSION
git -C "$repo" commit -qm 'First versioned Harness PR'
head_sha="$(git -C "$repo" rev-parse HEAD)"
bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$initial_sha" --head-sha "$head_sha" --initial-commit "$initial_sha"

log 'reject a PR that does not advance the version'
if bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$initial_sha" --head-sha "$initial_sha" --initial-commit "$initial_sha" >/dev/null 2>&1; then
  fail 'unchanged version unexpectedly passed'
fi

log 'publish immutable 1.0 baseline from a non-main branch'
git -C "$repo" checkout -qb feature/version-1.1
GITHUB_REF=refs/heads/feature/version-1.1 bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
remote_initial="$(git --git-dir="$remote" rev-parse --verify 'refs/tags/1.0^{commit}')"
[[ "$remote_initial" == "$initial_sha" ]] || fail "remote 1.0 tag mismatch: $remote_initial"

log 'publish 1.1 only after the versioned change reaches main'
git -C "$repo" checkout -q main
git -C "$repo" merge --no-ff -qm 'Merge first versioned release' feature/version-1.1
git -C "$repo" push -q origin main
main_sha="$(git -C "$repo" rev-parse HEAD)"
GITHUB_REF=refs/heads/main bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
remote_release="$(git --git-dir="$remote" rev-parse --verify 'refs/tags/1.1^{commit}')"
[[ "$remote_release" == "$main_sha" ]] || fail "remote 1.1 tag mismatch: $remote_release"

log 'repeated main publication is idempotent'
GITHUB_REF=refs/heads/main bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"

log 'validate next PR version bump 1.1 -> 1.2'
git -C "$repo" checkout -qb feature/version-1.2
printf '1.2\n' > "$repo/VERSION"
git -C "$repo" add VERSION
git -C "$repo" commit -qm 'Second versioned Harness PR'
next_sha="$(git -C "$repo" rev-parse HEAD)"
bash "$SCRIPT_DIR/check_version_bump.sh" --root "$repo" --base-sha "$main_sha" --head-sha "$next_sha" --initial-commit "$initial_sha"

log 'do not publish an unreleased PR version from a feature branch'
GITHUB_REF=refs/heads/feature/version-1.2 bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha"
if git --git-dir="$remote" show-ref --verify --quiet refs/tags/1.2; then
  fail 'feature branch unexpectedly published version 1.2'
fi

log 'reject movement of an already-published immutable tag'
wrong_tag_object="$(git --git-dir="$remote" rev-parse refs/tags/1.1)"
git --git-dir="$remote" update-ref refs/tags/1.0 "$wrong_tag_object"
if GITHUB_REF=refs/heads/feature/version-1.2 bash "$SCRIPT_DIR/publish_version.sh" --root "$repo" --initial-commit "$initial_sha" >/dev/null 2>&1; then
  fail 'moved immutable release tag unexpectedly passed'
fi

log 'PASS: initial tag, main-only release, monotonic bumps, idempotence and immutable-tag enforcement'
