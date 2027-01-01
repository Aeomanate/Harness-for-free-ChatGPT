#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="${GITHUB_WORKSPACE:-$PWD}"
MERGE_CANDIDATE="HEAD"
CURRENT_BASE=""
PR_HEAD=""
SELF_TEST=0

fail() {
  printf '[pr-merge-candidate] ERROR: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage:
  check_pr_merge_candidate.sh --current-base SHA --pr-head SHA [--root REPO] [--merge-candidate COMMIT]
  check_pr_merge_candidate.sh --self-test

Require the selected PR merge candidate to have exactly two parents:
parent 1 is the freshly resolved current target base, and parent 2 is the PR head.
The event-time PR base SHA is intentionally not an input to this check.
USAGE
}

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --merge-candidate) (($# >= 2)) || fail '--merge-candidate requires a commit'; MERGE_CANDIDATE="$2"; shift 2 ;;
    --current-base) (($# >= 2)) || fail '--current-base requires a commit'; CURRENT_BASE="$2"; shift 2 ;;
    --pr-head) (($# >= 2)) || fail '--pr-head requires a commit'; PR_HEAD="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

resolve_commit() {
  local root="$1" revision="$2" label="$3" resolved
  [[ -n "$revision" ]] || fail "$label is empty"
  resolved="$(git -C "$root" rev-parse --verify --end-of-options "$revision^{commit}" 2>/dev/null)" || fail "$label does not resolve to a commit: $revision"
  printf '%s\n' "$resolved"
}

check_candidate() {
  local root="$1" candidate="$2" current_base="$3" pr_head="$4"
  local candidate_sha current_base_sha pr_head_sha parent_line commit_sha parent1 parent2 extra

  git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "not a Git repository: $root"
  candidate_sha="$(resolve_commit "$root" "$candidate" 'merge candidate')"
  current_base_sha="$(resolve_commit "$root" "$current_base" 'current target base')"
  pr_head_sha="$(resolve_commit "$root" "$pr_head" 'PR head')"
  parent_line="$(git -C "$root" rev-list --parents -n 1 "$candidate_sha")" || fail "cannot read merge candidate parents: $candidate_sha"
  read -r commit_sha parent1 parent2 extra <<< "$parent_line"

  [[ "$commit_sha" == "$candidate_sha" ]] || fail 'Git returned an unexpected merge-candidate identity'
  [[ -n "${parent1:-}" && -n "${parent2:-}" && -z "${extra:-}" ]] || \
    fail "merge candidate must have exactly two parents: $candidate_sha"
  [[ "$parent1" == "$current_base_sha" ]] || \
    fail "merge candidate first parent is not the live target base: $parent1 != $current_base_sha"
  [[ "$parent2" == "$pr_head_sha" ]] || \
    fail "merge candidate second parent is not the PR head: $parent2 != $pr_head_sha"

  printf '[pr-merge-candidate] validated candidate %s (live base %s, PR head %s)\n' \
    "${candidate_sha:0:12}" "${current_base_sha:0:12}" "${pr_head_sha:0:12}"
}

self_test() {
  local tmp base_branch event_base feature_commit current_base pr_head tree
  local valid_candidate stale_base_candidate wrong_head_candidate single_parent_candidate octopus_candidate
  tmp="$(mktemp -d)"
  trap 'rm -rf -- "$tmp"' RETURN
  git -C "$tmp" init -q
  git -C "$tmp" config user.name 'Harness Test'
  git -C "$tmp" config user.email 'harness-test@example.invalid'

  printf 'base\n' > "$tmp/base.txt"
  git -C "$tmp" add base.txt
  git -C "$tmp" commit -q -m 'Event-time target base'
  base_branch="$(git -C "$tmp" branch --show-current)"
  event_base="$(git -C "$tmp" rev-parse HEAD)"

  git -C "$tmp" checkout -q -b feature
  printf 'feature\n' > "$tmp/feature.txt"
  git -C "$tmp" add feature.txt
  git -C "$tmp" commit -q -m 'PR feature head'
  feature_commit="$(git -C "$tmp" rev-parse HEAD)"

  git -C "$tmp" checkout -q "$base_branch"
  printf 'live base update\n' > "$tmp/live-base.txt"
  git -C "$tmp" add live-base.txt
  git -C "$tmp" commit -q -m 'Advance current target base'
  current_base="$(git -C "$tmp" rev-parse HEAD)"

  git -C "$tmp" checkout -q feature
  printf 'PR head refresh\n' > "$tmp/refresh.txt"
  git -C "$tmp" add refresh.txt
  git -C "$tmp" commit -q -m 'Refresh PR head'
  pr_head="$(git -C "$tmp" rev-parse HEAD)"
  tree="$(git -C "$tmp" rev-parse "$pr_head^{tree}")"

  valid_candidate="$(printf 'Valid merge candidate\n' | git -C "$tmp" commit-tree "$tree" -p "$current_base" -p "$pr_head")"
  check_candidate "$tmp" "$valid_candidate" "$current_base" "$pr_head" >/dev/null || \
    fail 'valid candidate with an advanced live base was rejected'

  stale_base_candidate="$(printf 'Stale event-base candidate\n' | git -C "$tmp" commit-tree "$tree" -p "$event_base" -p "$pr_head")"
  if (check_candidate "$tmp" "$stale_base_candidate" "$current_base" "$pr_head") >/dev/null 2>&1; then
    fail 'candidate with the stale event-time base was accepted'
  fi

  wrong_head_candidate="$(printf 'Wrong PR head candidate\n' | git -C "$tmp" commit-tree "$tree" -p "$current_base" -p "$feature_commit")"
  if (check_candidate "$tmp" "$wrong_head_candidate" "$current_base" "$pr_head") >/dev/null 2>&1; then
    fail 'candidate with the wrong PR head parent was accepted'
  fi

  single_parent_candidate="$(printf 'Single-parent candidate\n' | git -C "$tmp" commit-tree "$tree" -p "$current_base")"
  if (check_candidate "$tmp" "$single_parent_candidate" "$current_base" "$pr_head") >/dev/null 2>&1; then
    fail 'single-parent candidate was accepted'
  fi

  octopus_candidate="$(printf 'Octopus candidate\n' | git -C "$tmp" commit-tree "$tree" -p "$current_base" -p "$pr_head" -p "$event_base")"
  if (check_candidate "$tmp" "$octopus_candidate" "$current_base" "$pr_head") >/dev/null 2>&1; then
    fail 'octopus candidate was accepted'
  fi

  printf '[pr-merge-candidate] self-test passed (advanced live base, stale base, wrong head, single parent, octopus)\n'
}

if ((SELF_TEST)); then
  self_test
else
  [[ -n "$CURRENT_BASE" ]] || fail '--current-base is required'
  [[ -n "$PR_HEAD" ]] || fail '--pr-head is required'
  check_candidate "$ROOT" "$MERGE_CANDIDATE" "$CURRENT_BASE" "$PR_HEAD"
fi
