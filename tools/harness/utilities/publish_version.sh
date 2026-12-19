#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
BASELINE_SHA="14637c9871b1c8b66a225bf6ea73c335c7ad9b32"
INITIAL_RELEASE_SHA="ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222"
TARGET_BRANCH="${GITHUB_REF:-}"
TARGET_BRANCH="${TARGET_BRANCH#refs/heads/}"
EVENT_SHA="${GITHUB_SHA:-}"
GITHUB_REPOSITORY="${GITHUB_REPOSITORY:-}"
GH_TOKEN="${GH_TOKEN:-${GITHUB_TOKEN:-}}"
fail() { printf '[version-publish] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-publish] %s\n' "$*"; }
usage() { printf 'Usage: %s [--root DIR] [--branch main|dev] [--event-sha SHA] [--baseline-sha SHA] [--initial-release-sha SHA]\n' "${0##*/}"; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    --branch) (($# >= 2)) || fail '--branch requires a value'; TARGET_BRANCH="$2"; shift 2 ;;
    --event-sha) (($# >= 2)) || fail '--event-sha requires a value'; EVENT_SHA="$2"; shift 2 ;;
    --baseline-sha) (($# >= 2)) || fail '--baseline-sha requires a value'; BASELINE_SHA="$2"; shift 2 ;;
    --initial-release-sha) (($# >= 2)) || fail '--initial-release-sha requires a value'; INITIAL_RELEASE_SHA="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1 || fail "not a Git repository: $ROOT"
[[ "$TARGET_BRANCH" == main || "$TARGET_BRANCH" == dev ]] || fail "unsupported release branch: $TARGET_BRANCH"
[[ "$BASELINE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'baseline SHA must be a full commit SHA'
[[ "$INITIAL_RELEASE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'initial release SHA must be a full commit SHA'
[[ -n "$GITHUB_REPOSITORY" ]] || fail 'GITHUB_REPOSITORY is required for GitHub Releases'
[[ -n "$GH_TOKEN" ]] || fail 'GH_TOKEN or GITHUB_TOKEN is required for GitHub Releases'
git -C "$ROOT" remote get-url origin >/dev/null 2>&1 || fail 'origin remote is required'
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'working tree must be clean before publishing'
parse_version() {
  local value="$1"
  if [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s %s 0' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
  elif [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    printf '%s %s %s' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
  else
    fail "invalid baseline VERSION '$value'; expected MAJOR.MINOR or MAJOR.MINOR.PATCH"
  fi
}
baseline_raw="$(git -C "$ROOT" show "$BASELINE_SHA:VERSION" 2>/dev/null | tr -d '\r\n')" || fail "VERSION is missing at baseline $BASELINE_SHA"
read -r BASELINE_MAJOR BASELINE_MINOR BASELINE_PATCH <<< "$(parse_version "$baseline_raw")"
[[ "$BASELINE_MAJOR" == 1 ]] || fail "baseline major version must remain 1 until major version 2 is explicitly adopted"
BASELINE_VERSION="$BASELINE_MAJOR.$BASELINE_MINOR.$BASELINE_PATCH"
log "fetch main/dev histories and immutable tags; baseline=$BASELINE_VERSION"
git -C "$ROOT" fetch --quiet --tags origin "+refs/heads/main:refs/remotes/origin/main" "+refs/heads/dev:refs/remotes/origin/dev" || fail 'cannot fetch origin/main, origin/dev and tags'
REMOTE_MAIN="$(git -C "$ROOT" rev-parse refs/remotes/origin/main)"
REMOTE_DEV="$(git -C "$ROOT" rev-parse refs/remotes/origin/dev)"
git -C "$ROOT" cat-file -e "$BASELINE_SHA^{commit}" 2>/dev/null || fail "baseline commit is unavailable: $BASELINE_SHA"
git -C "$ROOT" merge-base --is-ancestor "$BASELINE_SHA" "$REMOTE_MAIN" || fail 'version baseline is not an ancestor of origin/main'
git -C "$ROOT" merge-base --is-ancestor "$BASELINE_SHA" "$REMOTE_DEV" || fail 'version baseline is not an ancestor of origin/dev'
TARGET_HEAD="$REMOTE_MAIN"
[[ "$TARGET_BRANCH" != dev ]] || TARGET_HEAD="$REMOTE_DEV"
[[ -n "$EVENT_SHA" ]] || EVENT_SHA="$TARGET_HEAD"
git -C "$ROOT" cat-file -e "$EVENT_SHA^{commit}" 2>/dev/null || fail "event commit is unavailable: $EVENT_SHA"
git -C "$ROOT" merge-base --is-ancestor "$EVENT_SHA" "$TARGET_HEAD" || fail "event commit $EVENT_SHA is not contained in origin/$TARGET_BRANCH"
if [[ "$TARGET_BRANCH" == dev ]]; then
  git -C "$ROOT" merge-base --is-ancestor "$REMOTE_MAIN" "$REMOTE_DEV" || fail 'merge the current main branch back into dev before accepting another development merge'
fi
remote_tag_target() {
  local version="$1" target
  target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version^{}" | awk 'NR == 1 { print $1 }')"
  if [[ -z "$target" ]]; then target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version" | awk 'NR == 1 { print $1 }')"; fi
  printf '%s' "$target"
}
verify_initial_tag() {
  local target
  target="$(remote_tag_target 1.0)"
  [[ "$target" == "$INITIAL_RELEASE_SHA" ]] || fail "historical tag 1.0 resolves to '${target:-missing}', expected $INITIAL_RELEASE_SHA"
  log "verified historical tag 1.0 -> $target"
}
verify_initial_tag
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
  if [[ -z "$remote_sha" ]]; then
    if ! git -C "$ROOT" push --quiet origin "refs/tags/$version"; then
      git -C "$ROOT" fetch --quiet --tags origin || fail "tag push failed and remote tags cannot be refreshed: $version"
      remote_sha="$(remote_tag_target "$version")"
      [[ "$remote_sha" == "$target_sha" ]] || fail "tag push failed; remote $version resolves to '${remote_sha:-missing}'"
    else remote_sha="$target_sha"; fi
  fi
  [[ "$remote_sha" == "$target_sha" ]] || fail "remote immutable tag $version points to $remote_sha, expected $target_sha"
  log "verified immutable tag $version -> $target_sha"
}
ensure_release() {
  local version="$1" prerelease="$2" release_data
  if release_data="$(gh release view "$version" --repo "$GITHUB_REPOSITORY" --json tagName,isPrerelease --template '{{.tagName}} {{.isPrerelease}}' 2>/dev/null)"; then
    [[ "$release_data" == "$version $prerelease" ]] || fail "GitHub Release $version has unexpected metadata: $release_data"
    log "verified GitHub Release $version (prerelease=$prerelease)"
    return
  fi
  local args=(release create "$version" --repo "$GITHUB_REPOSITORY" --verify-tag --title "$version" --notes "Harness $version")
  [[ "$prerelease" != true ]] || args+=(--prerelease)
  gh "${args[@]}" >/dev/null || fail "cannot create GitHub Release $version (prerelease=$prerelease)"
  log "created GitHub Release $version (prerelease=$prerelease)"
}
release_workflows_match_main() {
  local target_sha="$1"
  git -C "$ROOT" cat-file -e "refs/remotes/origin/main:.github/workflows/publish-version.yml" 2>/dev/null || return 1
  git -C "$ROOT" diff --quiet refs/remotes/origin/main "$target_sha" -- .github/workflows
}
mapfile -t MAIN_MERGES < <(git -C "$ROOT" rev-list --first-parent --merges --reverse "$BASELINE_SHA..$REMOTE_MAIN")
mapfile -t DEV_MERGES < <(git -C "$ROOT" rev-list --first-parent --merges --reverse "$BASELINE_SHA..$REMOTE_DEV")
declare -A MAIN_MERGE_SET=() MAIN_FIRST_PARENT=() MAIN_COUNT_AT=() DEV_FIRST_PARENT=()
for sha in "${MAIN_MERGES[@]}"; do MAIN_MERGE_SET["$sha"]=1; done
main_merge_count=0
MAIN_FIRST_PARENT["$BASELINE_SHA"]=1
MAIN_COUNT_AT["$BASELINE_SHA"]=0
while IFS= read -r sha; do
  [[ -n "$sha" ]] || continue
  if [[ "${MAIN_MERGE_SET[$sha]:-}" == 1 ]]; then ((main_merge_count += 1)); fi
  MAIN_FIRST_PARENT["$sha"]=1
  MAIN_COUNT_AT["$sha"]="$main_merge_count"
done < <(git -C "$ROOT" rev-list --first-parent --reverse "$BASELINE_SHA..$REMOTE_MAIN")
DEV_FIRST_PARENT["$BASELINE_SHA"]=1
while IFS= read -r sha; do
  [[ -n "$sha" ]] || continue
  DEV_FIRST_PARENT["$sha"]=1
done < <(git -C "$ROOT" rev-list --first-parent --reverse "$BASELINE_SHA..$REMOTE_DEV")
publish_main_releases() {
  local merge_sha second_parent count version
  (("${#MAIN_MERGES[@]}" > 0)) || { log 'main has no release merge after baseline'; return; }
  ensure_tag "$BASELINE_VERSION" "$BASELINE_SHA"
  for merge_sha in "${MAIN_MERGES[@]}"; do
    second_parent="$(git -C "$ROOT" rev-parse "$merge_sha^2")"
    [[ "${DEV_FIRST_PARENT[$second_parent]:-}" == 1 ]] || fail "main merge $merge_sha is not a promotion from dev (second parent $second_parent is not on dev first-parent history)"
    count="${MAIN_COUNT_AT[$merge_sha]}"
    version="$BASELINE_MAJOR.$((BASELINE_MINOR + count)).0"
    ensure_tag "$version" "$merge_sha"
    ensure_release "$version" false
  done
}
publish_development_prereleases() {
  local merge_sha second_parent current_main_merges=0 development_count=0 version
  for merge_sha in "${DEV_MERGES[@]}"; do
    second_parent="$(git -C "$ROOT" rev-parse "$merge_sha^2")"
    if [[ "${MAIN_FIRST_PARENT[$second_parent]:-}" == 1 ]]; then
      current_main_merges="${MAIN_COUNT_AT[$second_parent]}"
      development_count=0
      log "main-to-dev synchronization merge $merge_sha resets D at M=$((BASELINE_MINOR + current_main_merges))"
      continue
    fi
    ((development_count += 1))
    version="$BASELINE_MAJOR.$((BASELINE_MINOR + current_main_merges)).$development_count-dev"
    ensure_tag "$version" "$merge_sha"
    if release_workflows_match_main "$merge_sha"; then
      ensure_release "$version" true
    else
      log "defer GitHub pre-release $version until its workflow files are present on main; immutable tag is published"
    fi
  done
}
if [[ "$TARGET_BRANCH" == main ]]; then
  if (("${#MAIN_MERGES[@]}" > 0)); then
    latest_main_merge="${MAIN_MERGES[${#MAIN_MERGES[@]}-1]}"
    latest_release_source="$(git -C "$ROOT" rev-parse "$latest_main_merge^2")"
    if ! git -C "$ROOT" merge-base --is-ancestor "$REMOTE_MAIN" "$REMOTE_DEV" && [[ "$REMOTE_DEV" != "$latest_release_source" ]]; then
      fail 'dev advanced after the latest main promotion without first synchronizing main; repair the branch sequence before publishing'
    fi
  fi
  publish_main_releases
  publish_development_prereleases
else
  log "publish development channel from origin/dev at $REMOTE_DEV"
  publish_development_prereleases
fi
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'publisher unexpectedly modified the working tree'
log "PASS: $TARGET_BRANCH release metadata published; protected branch refs were not modified"
