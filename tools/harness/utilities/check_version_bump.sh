#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
INITIAL_VERSION="1.0"
INITIAL_RELEASE_SHA="ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222"
BASE_SHA=""
HEAD_SHA=""

fail() { printf '[version-check] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-check] %s\n' "$*"; }
usage() { printf 'Usage: %s --base-sha SHA --head-sha SHA [--initial-commit SHA] [--root DIR]\n' "${0##*/}"; }

while (($#)); do
  case "$1" in
    --base-sha) (($# >= 2)) || fail '--base-sha requires a value'; BASE_SHA="$2"; shift 2 ;;
    --head-sha) (($# >= 2)) || fail '--head-sha requires a value'; HEAD_SHA="$2"; shift 2 ;;
    --initial-commit) (($# >= 2)) || fail '--initial-commit requires a value'; INITIAL_RELEASE_SHA="$2"; shift 2 ;;
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

[[ "$BASE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail "invalid base commit SHA: $BASE_SHA"
[[ "$HEAD_SHA" =~ ^[0-9a-f]{40}$ ]] || fail "invalid head commit SHA: $HEAD_SHA"
[[ "$INITIAL_RELEASE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'initial release SHA must be a full commit SHA'
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" cat-file -e "$BASE_SHA^{commit}" 2>/dev/null || fail "base commit is unavailable: $BASE_SHA"
git -C "$ROOT" cat-file -e "$HEAD_SHA^{commit}" 2>/dev/null || fail "head commit is unavailable: $HEAD_SHA"

read_version() {
  local sha="$1" value
  if ! git -C "$ROOT" cat-file -e "$sha:VERSION" 2>/dev/null; then
    git -C "$ROOT" merge-base --is-ancestor "$INITIAL_RELEASE_SHA" "$sha" || fail "VERSION is missing outside the initial release history at $sha"
    printf '%s' "$INITIAL_VERSION"
    return
  fi
  value="$(git -C "$ROOT" show "$sha:VERSION" | tr -d '\r\n')"
  [[ "$value" =~ ^1\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$ ]] || fail "invalid VERSION '$value' at $sha; expected 1.MINOR or 1.MAIN.DEV"
  printf '%s' "$value"
}

base_version="$(read_version "$BASE_SHA")"
head_version="$(read_version "$HEAD_SHA")"
log "base=$BASE_SHA version=$base_version head=$HEAD_SHA version=$head_version"
[[ "$head_version" == "$base_version" ]] || fail "Harness PRs must leave VERSION unchanged; merged-PR automation owns all version counters"
log "PASS: PR preserves VERSION; merged-PR automation owns version advancement"
