#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(printenv GITHUB_WORKSPACE 2>/dev/null || true)"
[[ -n "$ROOT" ]] || ROOT="$PWD"
HEAD_REF="" BASE_REF="" HEAD_SHA="" BASE_SHA="" HEAD_REPO="" REPOSITORY=""
SYNC_HEAD_REF="" SYNC_BASE_REF="" SELF_TEST=0
fail(){ printf '[sync-pr-exemption] ERROR: %s\n' "$*" >&2; exit 2; }
log(){ printf '[sync-pr-exemption] %s\n' "$*" >&2; }
while (($#)); do
  case "$1" in
    --root) ROOT="$2"; shift 2 ;;
    --head-ref) HEAD_REF="$2"; shift 2 ;;
    --base-ref) BASE_REF="$2"; shift 2 ;;
    --head-sha) HEAD_SHA="$2"; shift 2 ;;
    --base-sha) BASE_SHA="$2"; shift 2 ;;
    --head-repo) HEAD_REPO="$2"; shift 2 ;;
    --repository) REPOSITORY="$2"; shift 2 ;;
    --sync-head-ref) SYNC_HEAD_REF="$2"; shift 2 ;;
    --sync-base-ref) SYNC_BASE_REF="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) echo 'Use --self-test or pass PR refs/SHAs, repository identities and configured sync refs.'; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done
valid_ref(){
  [[ -n "$1" ]] || fail "$2 is empty"
  git check-ref-format --branch "$1" >/dev/null 2>&1 || fail "$2 is invalid: $1"
}
classify(){
  local root="$1" head_ref="$2" base_ref="$3" head_sha="$4" base_sha="$5"
  local head_repo="$6" repository="$7" sync_head="$8" sync_base="$9"
  local current_head current_base
  if [[ -z "$sync_head" && -z "$sync_base" ]]; then log 'no synchronization pair configured'; printf 'false\n'; return 0; fi
  [[ -n "$sync_head" && -n "$sync_base" ]] || fail 'both synchronization branch refs must be configured together'
  valid_ref "$sync_head" 'synchronization head ref'
  valid_ref "$sync_base" 'synchronization base ref'
  if [[ "$head_ref" != "$sync_head" || "$base_ref" != "$sync_base" ]]; then
    log 'PR branch pair does not match configured synchronization direction'
    printf 'false\n'; return 0
  fi
  if [[ -z "$repository" || "$head_repo" != "$repository" ]]; then
    log 'fork or unidentified PR head is not eligible for exemption'
    printf 'false\n'; return 0
  fi
  [[ "$head_sha" =~ ^[0-9a-f]{40}$ && "$base_sha" =~ ^[0-9a-f]{40}$ ]] || fail 'PR head/base SHA must be full lowercase commit hashes'
  current_head="$(git -C "$root" rev-parse --verify "refs/remotes/origin/$sync_head^{commit}")" || fail "cannot resolve current source ref origin/$sync_head"
  current_base="$(git -C "$root" rev-parse --verify "refs/remotes/origin/$sync_base^{commit}")" || fail "cannot resolve current target ref origin/$sync_base"
  if [[ "$head_sha" != "$current_head" || "$base_sha" != "$current_base" ]]; then
    log "stale sync PR is not exempt (head $head_sha/current $current_head; base $base_sha/current $current_base)"
    printf 'false\n'; return 0
  fi
  log "exact current same-repository sync PR confirmed: $sync_head -> $sync_base"
  printf 'true\n'
}
self_test(){
  local root old main_sha dev_sha result
  TEST_TMP="$(mktemp -d)"
  trap 'rm -rf -- "$TEST_TMP"' EXIT
  root="$TEST_TMP/repo"
  git init -q --initial-branch=main "$root"
  git -C "$root" config user.name 'Harness Sync PR Test'
  git -C "$root" config user.email 'harness-sync-pr@example.invalid'
  printf 'base\n' > "$root/file"; git -C "$root" add file; git -C "$root" commit -qm base
  old="$(git -C "$root" rev-parse HEAD)"
  git -C "$root" branch dev "$old"
  printf 'main\n' >> "$root/file"; git -C "$root" add file; git -C "$root" commit -qm 'main update'
  main_sha="$(git -C "$root" rev-parse HEAD)"
  git -C "$root" checkout -q dev
  printf 'dev\n' >> "$root/file"; git -C "$root" add file; git -C "$root" commit -qm 'dev update'
  dev_sha="$(git -C "$root" rev-parse HEAD)"
  git -C "$root" update-ref refs/remotes/origin/main "$main_sha"
  git -C "$root" update-ref refs/remotes/origin/dev "$dev_sha"
  result="$(classify "$root" main dev "$main_sha" "$dev_sha" owner/repo owner/repo main dev)"
  [[ "$result" == true ]] || fail 'exact current sync PR was not exempt'
  log 'self-test: exact current sync PR exempt'
  result="$(classify "$root" main dev "$old" "$dev_sha" owner/repo owner/repo main dev)"
  [[ "$result" == false ]] || fail 'stale source head was exempt'
  log 'self-test: stale source head is not exempt'
  result="$(classify "$root" main dev "$main_sha" "$old" owner/repo owner/repo main dev)"
  [[ "$result" == false ]] || fail 'stale target base was exempt'
  log 'self-test: stale target base is not exempt'
  result="$(classify "$root" main dev "$main_sha" "$dev_sha" fork/repo owner/repo main dev)"
  [[ "$result" == false ]] || fail 'fork PR was exempt'
  log 'self-test: fork PR is not exempt'
  result="$(classify "$root" feature dev "$main_sha" "$dev_sha" owner/repo owner/repo main dev)"
  [[ "$result" == false ]] || fail 'ordinary feature PR was exempt'
  log 'self-test: unrelated branch pair is not exempt'
  result="$(classify "$root" main dev "$main_sha" "$dev_sha" owner/repo owner/repo '' '')"
  [[ "$result" == false ]] || fail 'unconfigured pair was exempt'
  log 'self-test: no configured pair means no exemption'
  if (classify "$root" main dev "$main_sha" "$dev_sha" owner/repo owner/repo main '') >/dev/null 2>&1; then fail 'incomplete synchronization pair was accepted'; fi
  log 'self-test: incomplete branch pair fails closed'
  git -C "$root" update-ref -d refs/remotes/origin/main
  if (classify "$root" main dev "$main_sha" "$dev_sha" owner/repo owner/repo main dev) >/dev/null 2>&1; then fail 'missing source ref did not fail closed'; fi
  log 'self-test: missing source ref fails closed'
  log 'PASS'
}
if ((SELF_TEST)); then self_test; exit 0; fi
[[ -d "$ROOT" ]] || fail "repository root missing: $ROOT"
git -C "$ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "not a Git worktree: $ROOT"
[[ -n "$HEAD_REF" && -n "$BASE_REF" && -n "$HEAD_SHA" && -n "$BASE_SHA" ]] || fail 'PR refs and SHAs are required'
[[ -n "$HEAD_REPO" && -n "$REPOSITORY" ]] || fail 'repository identities are required'
result="$(classify "$ROOT" "$HEAD_REF" "$BASE_REF" "$HEAD_SHA" "$BASE_SHA" "$HEAD_REPO" "$REPOSITORY" "$SYNC_HEAD_REF" "$SYNC_BASE_REF")"
printf '%s\n' "$result"
