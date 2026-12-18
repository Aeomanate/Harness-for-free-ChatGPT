#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
BASELINE_SHA="14637c9871b1c8b66a225bf6ea73c335c7ad9b32"
BASELINE_VERSION="1.4.0"
TARGET_BRANCH="${GITHUB_REF:-}"
TARGET_BRANCH="${TARGET_BRANCH#refs/heads/}"
EVENT_SHA="${GITHUB_SHA:-}"
fail() { printf '[version-publish] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-publish] %s\n' "$*"; }
usage() { printf 'Usage: %s [--root DIR] [--branch main|dev] [--event-sha SHA] [--baseline-sha SHA] [--baseline-version X.Y.Z]\n' "${0##*/}"; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    --branch) (($# >= 2)) || fail '--branch requires a value'; TARGET_BRANCH="$2"; shift 2 ;;
    --event-sha) (($# >= 2)) || fail '--event-sha requires a value'; EVENT_SHA="$2"; shift 2 ;;
    --baseline-sha) (($# >= 2)) || fail '--baseline-sha requires a value'; BASELINE_SHA="$2"; shift 2 ;;
    --baseline-version) (($# >= 2)) || fail '--baseline-version requires a value'; BASELINE_VERSION="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1 || fail "not a Git repository: $ROOT"
[[ "$TARGET_BRANCH" == main || "$TARGET_BRANCH" == dev ]] || fail "unsupported release branch: $TARGET_BRANCH"
[[ "$BASELINE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'baseline SHA must be a full commit SHA'
[[ "$BASELINE_VERSION" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "invalid baseline version: $BASELINE_VERSION"
git -C "$ROOT" remote get-url origin >/dev/null 2>&1 || fail 'origin remote is required'
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'working tree must be clean before publishing'
log "fetch release branch=$TARGET_BRANCH and immutable tags"
git -C "$ROOT" fetch --quiet --tags origin "+refs/heads/$TARGET_BRANCH:refs/remotes/origin/$TARGET_BRANCH" || fail "cannot fetch origin/$TARGET_BRANCH"
if [[ "$TARGET_BRANCH" == dev ]]; then
  git -C "$ROOT" fetch --quiet origin '+refs/heads/main:refs/remotes/origin/main' || fail 'cannot fetch origin/main for release synchronization'
fi
REMOTE_HEAD="$(git -C "$ROOT" rev-parse "refs/remotes/origin/$TARGET_BRANCH")"
[[ -n "$EVENT_SHA" ]] || EVENT_SHA="$REMOTE_HEAD"
git -C "$ROOT" cat-file -e "$EVENT_SHA^{commit}" 2>/dev/null || fail "event commit is unavailable: $EVENT_SHA"
git -C "$ROOT" merge-base --is-ancestor "$BASELINE_SHA" "$REMOTE_HEAD" || fail "versioning baseline $BASELINE_SHA is not an ancestor of origin/$TARGET_BRANCH"
git -C "$ROOT" merge-base --is-ancestor "$EVENT_SHA" "$REMOTE_HEAD" || fail "event commit $EVENT_SHA is not contained in current origin/$TARGET_BRANCH"
git -C "$ROOT" checkout --quiet --detach "$REMOTE_HEAD" || fail "cannot check out origin/$TARGET_BRANCH at $REMOTE_HEAD"
parse_version() {
  local value="$1"
  if [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s %s 0' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
  elif [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s %s %s' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
  else
    fail "invalid VERSION '$value'; expected MAJOR.MINOR.PATCH"
  fi
}
read_version() {
  local revision="$1" value
  value="$(git -C "$ROOT" show "$revision:VERSION" 2>/dev/null | tr -d '\r\n')" || fail "VERSION is missing at $revision"
  parse_version "$value"
}
remote_tag_target() {
  local version="$1" target
  target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version^{}" | awk 'NR == 1 { print $1 }')"
  if [[ -z "$target" ]]; then
    target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version" | awk 'NR == 1 { print $1 }')"
  fi
  printf '%s' "$target"
}
ensure_tag() {
  local version="$1" target_sha="$2" existing_sha remote_sha
  if git -C "$ROOT" show-ref --verify --quiet "refs/tags/$version"; then
    existing_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$version^{commit}")"
    [[ "$existing_sha" == "$target_sha" ]] || fail "immutable tag $version points to $existing_sha, expected $target_sha"
  else
    log "create immutable tag $version -> $target_sha"
    git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' tag -a "$version" "$target_sha" -m "Harness $version" || fail "cannot create local tag $version"
  fi
  remote_sha="$(remote_tag_target "$version")"
  if [[ "$remote_sha" != "$target_sha" ]]; then
    if [[ -n "$remote_sha" ]]; then fail "remote immutable tag $version points to $remote_sha, expected $target_sha"; fi
    if ! git -C "$ROOT" push origin "refs/tags/$version"; then
      git -C "$ROOT" fetch --quiet --tags origin || fail "tag push failed and remote tags cannot be refreshed: $version"
      remote_sha="$(remote_tag_target "$version")"
      [[ "$remote_sha" == "$target_sha" ]] || fail "tag push failed; remote $version resolves to '${remote_sha:-missing}'"
    fi
  fi
  log "verified immutable tag $version -> $target_sha"
}
commit_version() {
  local version="$1" merge_sha="$2" tag_required="$3" message="$4" commit_sha
  printf '%s\n' "$version" > "$ROOT/VERSION"
  git -C "$ROOT" add VERSION
  git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' commit --allow-empty \
    -m "[Harness release] $message: $version" -m "Harness-Release-Merge: $merge_sha" -m "Harness-Release-Tag: $tag_required" || fail "cannot record release state for merge $merge_sha"
  commit_sha="$(git -C "$ROOT" rev-parse HEAD)"
  log "push release state $version to origin/$TARGET_BRANCH ($commit_sha)"
  git -C "$ROOT" push origin "HEAD:refs/heads/$TARGET_BRANCH" || fail "cannot push release state to origin/$TARGET_BRANCH"
  if [[ "$tag_required" == true ]]; then ensure_tag "$version" "$commit_sha"; fi
}
log "verify immutable baseline $BASELINE_VERSION"
ensure_tag "$BASELINE_VERSION" "$BASELINE_SHA"
mapfile -t MERGES < <(git -C "$ROOT" rev-list --first-parent --merges --reverse "$BASELINE_SHA..$REMOTE_HEAD")
if (("${#MERGES[@]}" == 0)); then
  log "no merge commits after the versioning baseline; no version change"
  exit 0
fi
current_version="$(read_version "$BASELINE_SHA")"
read -r major minor patch <<< "$current_version"
current_version="$major.$minor.$patch"
for merge_sha in "${MERGES[@]}"; do
  marker="Harness-Release-Merge: $merge_sha"
  recorded="$(git -C "$ROOT" log -1 --format=%H --fixed-strings --grep="$marker" HEAD || true)"
  if [[ -n "$recorded" ]]; then
    current_version="$(git -C "$ROOT" show "$recorded:VERSION" | tr -d '\r\n')"
    read -r major minor patch <<< "$(parse_version "$current_version")"
    current_version="$major.$minor.$patch"
    tag_required="$(git -C "$ROOT" log -1 --format=%B --fixed-strings --grep="$marker" HEAD | sed -n 's/^Harness-Release-Tag: //p' | tail -n 1)"
    if [[ "$tag_required" == true ]]; then ensure_tag "$current_version" "$recorded"; fi
    log "already processed merge $merge_sha as $current_version"
    continue
  fi
  if [[ "$TARGET_BRANCH" == dev ]]; then
    second_parent="$(git -C "$ROOT" rev-parse "$merge_sha^2")"
    if git -C "$ROOT" merge-base --is-ancestor "$second_parent" refs/remotes/origin/main; then
      sync_version="$(git -C "$ROOT" show "$second_parent:VERSION" | tr -d '\r\n')" || fail "main VERSION is missing at sync parent $second_parent"
      read -r major minor patch <<< "$(parse_version "$sync_version")"
      sync_version="$major.$minor.$patch"
      log "main-to-dev synchronization merge $merge_sha adopts main version $sync_version"
      commit_version "$sync_version" "$merge_sha" false 'Synchronize development version'
      current_version="$sync_version"
      continue
    fi
    next_version="$major.$minor.$((patch + 1))"
    log "development merge $merge_sha advances $current_version -> $next_version"
    commit_version "$next_version" "$merge_sha" true 'Publish development version'
  else
    next_version="$major.$((minor + 1)).0"
    log "main merge $merge_sha advances $current_version -> $next_version"
    commit_version "$next_version" "$merge_sha" true 'Publish main release'
  fi
  current_version="$next_version"
  read -r major minor patch <<< "$(parse_version "$current_version")"
done
log "PASS: $TARGET_BRANCH version state is $current_version"
