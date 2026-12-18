#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
BASE_SHA=""
HEAD_SHA=""
fail() { printf '[version-check] ERROR: %s\n' "$*" >&2; exit 2; }
log() { printf '[version-check] %s\n' "$*"; }
usage() { printf 'Usage: %s --base-sha SHA --head-sha SHA [--root DIR]\n' "${0##*/}"; }
while (($#)); do
  case "$1" in
    --base-sha) (($# >= 2)) || fail '--base-sha requires a value'; BASE_SHA="$2"; shift 2 ;;
    --head-sha) (($# >= 2)) || fail '--head-sha requires a value'; HEAD_SHA="$2"; shift 2 ;;
    --root) (($# >= 2)) || fail '--root requires a value'; ROOT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done
[[ "$BASE_SHA" =~ ^[0-9a-f]{40}$ ]] || fail "invalid base commit SHA: $BASE_SHA"
[[ "$HEAD_SHA" =~ ^[0-9a-f]{40}$ ]] || fail "invalid head commit SHA: $HEAD_SHA"
ROOT="$(cd -- "$ROOT" && pwd -P)" || fail "repository root is unavailable: $ROOT"
git -C "$ROOT" cat-file -e "$BASE_SHA^{commit}" 2>/dev/null || fail "base commit is unavailable: $BASE_SHA"
git -C "$ROOT" cat-file -e "$HEAD_SHA^{commit}" 2>/dev/null || fail "head commit is unavailable: $HEAD_SHA"
read_version() {
  local sha="$1" value
  value="$(git -C "$ROOT" show "$sha:VERSION" 2>/dev/null | tr -d '\r\n')" || fail "VERSION is missing at $sha"
  [[ "$value" =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(\.(0|[1-9][0-9]*))?$ ]] || fail "invalid baseline VERSION '$value' at $sha"
  printf '%s' "$value"
}
base_version="$(read_version "$BASE_SHA")"
head_version="$(read_version "$HEAD_SHA")"
log "baseline=$base_version head-baseline=$head_version"
[[ "$head_version" == "$base_version" ]] || fail 'VERSION is immutable baseline metadata; current release versions are represented by immutable Git tags'
log 'PASS: PR preserves the baseline VERSION file'
