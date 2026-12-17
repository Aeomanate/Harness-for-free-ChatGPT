#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
INITIAL_VERSION="1.0"
INITIAL_RELEASE_SHA="ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222"

fail() { printf '[version-publish] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-publish] %s\n' "$*"; }
usage() { printf 'Usage: %s [--root DIR] [--initial-commit SHA]\n' "${0##*/}"; }

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    --initial-commit) (($# >= 2)) || fail '--initial-commit requires a value'; INITIAL_RELEASE_SHA="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" rev-parse --show-toplevel >/dev/null 2>&1 || fail "not a Git repository: $ROOT"
[[ "$INITIAL_RELEASE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'initial release SHA must be a full commit SHA'
git -C "$ROOT" cat-file -e "$INITIAL_RELEASE_SHA^{commit}" 2>/dev/null || fail "initial release commit is unavailable: $INITIAL_RELEASE_SHA"
[[ -z "$(git -C "$ROOT" status --porcelain --untracked-files=all)" ]] || fail 'working tree must be clean before publishing tags'
git -C "$ROOT" remote get-url origin >/dev/null 2>&1 || fail 'origin remote is required'
log "repository=$ROOT ref=${GITHUB_REF:-$(git -C "$ROOT" symbolic-ref --short HEAD 2>/dev/null || printf detached)}"
git -C "$ROOT" fetch --quiet --tags origin || fail 'cannot fetch existing release tags'
head_sha="$(git -C "$ROOT" rev-parse HEAD)"
git -C "$ROOT" merge-base --is-ancestor "$INITIAL_RELEASE_SHA" "$head_sha" || fail 'initial release commit is not an ancestor of the current revision'

remote_tag_target() {
  local version="$1" target
  target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version^{}" | awk 'NR == 1 { print $1 }')"
  if [[ -z "$target" ]]; then
    target="$(git -C "$ROOT" ls-remote origin "refs/tags/$version" | awk 'NR == 1 { print $1 }')"
  fi
  printf '%s' "$target"
}

ensure_tag() {
  local version="$1" target_sha="$2" existing_sha
  if git -C "$ROOT" show-ref --verify --quiet "refs/tags/$version"; then
    existing_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$version^{commit}")"
    [[ "$existing_sha" == "$target_sha" ]] || fail "immutable tag $version points to $existing_sha, expected $target_sha"
    remote_sha="$(remote_tag_target "$version")"
    [[ "$remote_sha" == "$target_sha" ]] || fail "remote immutable tag $version resolves to '${remote_sha:-missing}', expected $target_sha"
    log "tag $version already points to $target_sha"
    return
  fi
  log "create immutable tag $version -> $target_sha"
  git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    tag -a "$version" "$target_sha" -m "Harness $version" || fail "cannot create local tag $version"
  if ! git -C "$ROOT" push origin "refs/tags/$version"; then
    git -C "$ROOT" fetch --quiet --tags origin || fail "push of tag $version failed and remote tags cannot be refreshed"
    existing_sha="$(git -C "$ROOT" rev-parse --verify "refs/tags/$version^{commit}" 2>/dev/null || true)"
    [[ "$existing_sha" == "$target_sha" ]] || fail "push of tag $version failed; remote tag resolves to '${existing_sha:-missing}'"
    remote_sha="$(remote_tag_target "$version")"
    [[ "$remote_sha" == "$target_sha" ]] || fail "remote immutable tag $version resolves to missing, expected $target_sha"
    log "tag $version was published concurrently at the expected commit"
  fi
}

ensure_tag "$INITIAL_VERSION" "$INITIAL_RELEASE_SHA"
ref="${GITHUB_REF:-$(git -C "$ROOT" symbolic-ref --short HEAD 2>/dev/null || true)}"
if [[ "$ref" != 'refs/heads/main' && "$ref" != 'main' ]]; then
  log 'non-main push: initial baseline tag verified; release tag waits for merge to main'
  exit 0
fi

git -C "$ROOT" fetch --quiet origin main || fail 'cannot refresh main before publishing'
remote_main_sha="$(git -C "$ROOT" rev-parse origin/main)"
if [[ "$head_sha" != "$remote_main_sha" ]] && git -C "$ROOT" merge-base --is-ancestor "$head_sha" "$remote_main_sha"; then
  log "stale main event $head_sha; current main is $remote_main_sha; no release action"
  exit 0
fi

latest_version="$(git -C "$ROOT" tag --list --sort=-version:refname | grep -E '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)
IFS='.' read -r latest_major latest_minor <<< "$latest_version"
expected_version="$latest_major.$((latest_minor + 1))"
parent_version=""
changed_paths=""
if git -C "$ROOT" rev-parse --verify "$head_sha^1" >/dev/null 2>&1; then
  parent_version="$(git -C "$ROOT" show "$head_sha^1:VERSION" 2>/dev/null | tr -d '\r\n' || true)"
  changed_paths="$(git -C "$ROOT" diff-tree --no-commit-id --name-only -r "$head_sha^1" "$head_sha")"
fi

if [[ "$current_version" == "$latest_version" ]]; then
  if [[ "$parent_version" != "$current_version" && "$changed_paths" == "VERSION" ]]; then
    log "version publication commit detected: $latest_version -> $current_version"
  else
    next_version="$expected_version"
    log "advance VERSION after main merge: $current_version -> $next_version"
    printf '%s\n' "$next_version" > "$ROOT/VERSION"
    git -C "$ROOT" add VERSION
    git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
      commit -m "[Harness versioning and consumer refresh] Automate main release version: Publish Harness $next_version"
    head_sha="$(git -C "$ROOT" rev-parse HEAD)"
    git -C "$ROOT" push origin HEAD:refs/heads/main || fail 'cannot publish the automatic VERSION commit to main'
    current_version="$next_version"
  fi
elif [[ "$current_version" == "$expected_version" && "$parent_version" == "$latest_version" && "$changed_paths" == "VERSION" ]]; then
  log "unpublished automatic version commit detected: $latest_version -> $current_version"
else
  fail "main VERSION does not match the published tag or one-step automatic release: latest=$latest_version expected=$expected_version current=$current_version"
fi

ensure_tag "$current_version" "$head_sha"
log "PASS: published Harness $current_version at $head_sha"
 | head -n 1 || true)"
[[ -n "$latest_version" ]] || fail 'no prior release tag exists after baseline bootstrap'
if git -C "$ROOT" cat-file -e "$head_sha:VERSION" 2>/dev/null; then
  current_version="$(git -C "$ROOT" show "$head_sha:VERSION" | tr -d '\r\n')"
else
  current_version="$latest_version"
  log "VERSION is absent on this baseline descendant; using published version $current_version"
fi
[[ "$current_version" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "invalid VERSION '$current_version'; expected MAJOR.MINOR"
IFS='.' read -r latest_major latest_minor <<< "$latest_version"
expected_version="$latest_major.$((latest_minor + 1))"
parent_version=""
changed_paths=""
if git -C "$ROOT" rev-parse --verify "$head_sha^1" >/dev/null 2>&1; then
  parent_version="$(git -C "$ROOT" show "$head_sha^1:VERSION" 2>/dev/null | tr -d '\r\n' || true)"
  changed_paths="$(git -C "$ROOT" diff-tree --no-commit-id --name-only -r "$head_sha^1" "$head_sha")"
fi

if [[ "$current_version" == "$latest_version" ]]; then
  if [[ "$parent_version" != "$current_version" && "$changed_paths" == "VERSION" ]]; then
    log "version publication commit detected: $latest_version -> $current_version"
  else
    next_version="$expected_version"
    log "advance VERSION after main merge: $current_version -> $next_version"
    printf '%s\n' "$next_version" > "$ROOT/VERSION"
    git -C "$ROOT" add VERSION
    git -C "$ROOT" -c user.name='github-actions[bot]' -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
      commit -m "[Harness versioning and consumer refresh] Automate main release version: Publish Harness $next_version"
    head_sha="$(git -C "$ROOT" rev-parse HEAD)"
    git -C "$ROOT" push origin HEAD:refs/heads/main || fail 'cannot publish the automatic VERSION commit to main'
    current_version="$next_version"
  fi
elif [[ "$current_version" == "$expected_version" && "$parent_version" == "$latest_version" && "$changed_paths" == "VERSION" ]]; then
  log "unpublished automatic version commit detected: $latest_version -> $current_version"
else
  fail "main VERSION does not match the published tag or one-step automatic release: latest=$latest_version expected=$expected_version current=$current_version"
fi

if git -C "$ROOT" show-ref --verify --quiet "refs/tags/$current_version"; then
  ensure_tag "$current_version" "$head_sha"
else
  ensure_tag "$current_version" "$head_sha"
fi
log "PASS: published Harness $current_version at $head_sha"
