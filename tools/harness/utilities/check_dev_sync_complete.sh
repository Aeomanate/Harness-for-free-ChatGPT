#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${GITHUB_WORKSPACE:-$PWD}"
HEAD_REF=""
BASE_REF=""
MAIN_REF="refs/remotes/origin/main"
DEV_REF="refs/remotes/origin/dev"
SELF_TEST=0

fail() { printf '[dev-sync-gate] ERROR: %s\n' "$*" >&2; exit 1; }
log() { printf '[dev-sync-gate] %s\n' "$*"; }
usage() {
  cat <<'USAGE'
Usage:
  check_dev_sync_complete.sh --head-ref REF --base-ref REF [--root REPO]
                             [--main-ref REF] [--dev-ref REF]
  check_dev_sync_complete.sh --self-test

Feature PRs targeting dev are blocked until the current main head is an
ancestor of the current dev head. Main-to-dev synchronization and dev-to-main
promotion PRs are exempt.
USAGE
}
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --head-ref) (($# >= 2)) || fail '--head-ref requires a ref'; HEAD_REF="$2"; shift 2 ;;
    --base-ref) (($# >= 2)) || fail '--base-ref requires a ref'; BASE_REF="$2"; shift 2 ;;
    --main-ref) (($# >= 2)) || fail '--main-ref requires a ref'; MAIN_REF="$2"; shift 2 ;;
    --dev-ref) (($# >= 2)) || fail '--dev-ref requires a ref'; DEV_REF="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

check_gate() {
  local root="$1" head_ref="$2" base_ref="$3" main_ref="$4" dev_ref="$5"
  local main_sha dev_sha
  if [[ "$head_ref" == main && "$base_ref" == dev ]]; then
    log 'PASS: main-to-dev synchronization PR is exempt'
    return 0
  fi
  if [[ "$head_ref" == dev && "$base_ref" == main ]]; then
    log 'PASS: dev-to-main promotion PR is exempt'
    return 0
  fi
  [[ "$base_ref" == dev ]] || { log "PASS: PR base '$base_ref' is outside the dev release window"; return 0; }
  main_sha="$(git -C "$root" rev-parse --verify "$main_ref^{commit}")" || fail "cannot resolve current main ref: $main_ref"
  dev_sha="$(git -C "$root" rev-parse --verify "$dev_ref^{commit}")" || fail "cannot resolve current dev ref: $dev_ref"
  if git -C "$root" merge-base --is-ancestor "$main_sha" "$dev_sha"; then
    log "PASS: main $main_sha is synchronized into dev $dev_sha"
    return 0
  fi
  printf '[dev-sync-gate] ERROR: development merges are paused: main %s is not reachable from dev %s; merge the main-to-dev synchronization PR first\n' "$main_sha" "$dev_sha" >&2
  return 1
}

self_test() {
  local tmp root base main_before dev_before feature_sync feature_wait
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' RETURN
  root="$tmp/repo"
  git init -q --initial-branch=main "$root"
  git -C "$root" config user.name 'Harness Sync Gate Test'
  git -C "$root" config user.email 'harness-sync-gate@example.invalid'
  printf 'baseline\n' > "$root/file"
  git -C "$root" add file
  git -C "$root" commit -qm 'baseline'
  base="$(git -C "$root" rev-parse HEAD)"
  git -C "$root" branch dev "$base"
  git -C "$root" branch feature "$base"
  check_gate "$root" feature dev refs/heads/main refs/heads/dev
  log 'self-test: synchronized feature PR accepted'
  printf 'stable promotion\n' >> "$root/file"
  git -C "$root" add file
  git -C "$root" commit -qm 'stable promotion'
  main_before="$(git -C "$root" rev-parse HEAD)"
  if check_gate "$root" feature dev refs/heads/main refs/heads/dev; then
    fail 'unsynchronized feature PR was accepted'
  fi
  log 'self-test: unsynchronized feature PR blocked'
  check_gate "$root" main dev refs/heads/main refs/heads/dev
  check_gate "$root" dev main refs/heads/main refs/heads/dev
  log 'self-test: synchronization and promotion PRs exempt'
  if "$0" --root "$root" --head-ref feature --base-ref dev --main-ref refs/heads/missing-main --dev-ref refs/heads/dev >/dev/null 2>&1; then
    fail 'missing main ref did not fail closed'
  fi
  log 'self-test: missing remote ref fails closed'
  git -C "$root" checkout -q dev
  git -C "$root" merge --no-ff -qm 'sync main into dev' main
  dev_before="$(git -C "$root" rev-parse HEAD)"
  check_gate "$root" feature dev refs/heads/main refs/heads/dev
  log 'self-test: feature PR accepted after synchronization'
  [[ "$main_before" != "$dev_before" ]] || fail 'test setup did not create a synchronization merge'
  log 'PASS'
}

if ((SELF_TEST)); then self_test; exit 0; fi
[[ -n "$HEAD_REF" && -n "$BASE_REF" ]] || fail '--head-ref and --base-ref are required'
git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "not a git repository: $ROOT"
check_gate "$ROOT" "$HEAD_REF" "$BASE_REF" "$MAIN_REF" "$DEV_REF"
