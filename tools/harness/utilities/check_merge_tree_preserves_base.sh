#!/usr/bin/env bash
set -euo pipefail

ROOT="${GITHUB_WORKSPACE:-$PWD}"
MERGE_COMMIT="HEAD"
BASE_REF=""
SELF_TEST=0

fail() {
  printf '[merge-tree-check] ERROR: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage:
  check_merge_tree_preserves_base.sh --base-ref REF [--root REPO] [--merge-commit COMMIT]
  check_merge_tree_preserves_base.sh --self-test

For merge commits, identify the target-side parent by ancestry against --base-ref.
Reject target-side path or content changes unless the feature side explicitly changed
those paths relative to the merge base. Non-merge commits are reported and skipped.
USAGE
}

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --merge-commit) (($# >= 2)) || fail '--merge-commit requires a commit'; MERGE_COMMIT="$2"; shift 2 ;;
    --base-ref) (($# >= 2)) || fail '--base-ref requires a ref'; BASE_REF="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

check_merge() {
  local root="$1" merge="$2" base_ref="$3" parent_line p1 p2 extra merge_base base_parent feature_parent
  local p1_is_base=0 p2_is_base=0 path
  local -a base_changed=() feature_changed=() unexpected=()
  local -A feature_changed_set=()

  git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "not a git repository: $root"
  merge="$(git -C "$root" rev-parse --verify "$merge^{commit}")" || fail "merge commit not found: $merge"
  parent_line="$(git -C "$root" rev-list --parents -n 1 "$merge")"
  read -r _ p1 p2 extra <<< "$parent_line"

  if [[ -z "${p2:-}" ]]; then
    printf '[merge-tree-check] skip non-merge commit %s\n' "${merge:0:12}"
    return 0
  fi
  [[ -z "${extra:-}" ]] || fail "octopus merges are not supported: ${merge:0:12}"
  [[ -n "$base_ref" ]] || fail '--base-ref is required for merge commits'
  base_ref="$(git -C "$root" rev-parse --verify "$base_ref^{commit}")" || fail "base ref not found: $base_ref"

  if git -C "$root" merge-base --is-ancestor "$p1" "$base_ref"; then p1_is_base=1; fi
  if git -C "$root" merge-base --is-ancestor "$p2" "$base_ref"; then p2_is_base=1; fi
  if (( p1_is_base == p2_is_base )); then
    fail "cannot uniquely identify target-side parent for merge ${merge:0:12} against ${base_ref:0:12}"
  fi
  if (( p1_is_base )); then
    base_parent="$p1"
    feature_parent="$p2"
  else
    base_parent="$p2"
    feature_parent="$p1"
  fi

  merge_base="$(git -C "$root" merge-base "$base_parent" "$feature_parent")" || fail "unable to find merge base for ${merge:0:12}"
  mapfile -d '' -t base_changed < <(git -C "$root" diff --name-only -z "$base_parent" "$merge")
  mapfile -d '' -t feature_changed < <(git -C "$root" diff --name-only -z "$merge_base" "$feature_parent")

  for path in "${feature_changed[@]}"; do
    feature_changed_set["$path"]=1
  done
  for path in "${base_changed[@]}"; do
    [[ -n "${feature_changed_set[$path]+x}" ]] || unexpected+=("$path")
  done

  if (("${#unexpected[@]}")); then
    printf '[merge-tree-check] ERROR: merge %s dropped or overwrote target-side paths not changed by the feature branch:\n' "${merge:0:12}" >&2
    printf '  - %s\n' "${unexpected[@]}" >&2
    return 1
  fi
  printf '[merge-tree-check] validated merge %s (target parent %s); no target-side paths were dropped or overwritten\n' "${merge:0:12}" "${base_parent:0:12}"
}

self_test() {
  local tmp base_branch feature_head base_head good_merge bad_tree bad_merge base_first_tree base_first_merge
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  git -C "$tmp" init -q
  git -C "$tmp" config user.name 'Harness Test'
  git -C "$tmp" config user.email 'harness-test@example.invalid'
  printf 'base\n' > "$tmp/base.txt"
  printf 'shared\n' > "$tmp/shared.txt"
  printf 'base version\n' > "$tmp/target-updated.txt"
  git -C "$tmp" add base.txt shared.txt target-updated.txt
  git -C "$tmp" commit -q -m 'Initial base'
  base_branch="$(git -C "$tmp" branch --show-current)"
  git -C "$tmp" checkout -q -b feature
  git -C "$tmp" rm -q shared.txt
  printf 'feature\n' > "$tmp/feature.txt"
  git -C "$tmp" add feature.txt
  git -C "$tmp" commit -q -m 'Feature deletes shared file'
  feature_head="$(git -C "$tmp" rev-parse HEAD)"
  git -C "$tmp" checkout -q "$base_branch"
  printf 'base-only\n' > "$tmp/base-only.txt"
  printf 'target update\n' > "$tmp/target-updated.txt"
  git -C "$tmp" add base-only.txt target-updated.txt
  git -C "$tmp" commit -q -m 'Base branch update'
  base_head="$(git -C "$tmp" rev-parse HEAD)"

  git -C "$tmp" checkout -q feature
  git -C "$tmp" -c core.editor=true merge --no-ff -q --no-edit "$base_branch"
  good_merge="$(git -C "$tmp" rev-parse HEAD)"
  check_merge "$tmp" "$good_merge" "$base_branch" >/dev/null || fail 'valid feature-first merge with an intentional feature deletion was rejected'

  git -C "$tmp" checkout -q --detach "$good_merge"
  git -C "$tmp" rm -q base-only.txt
  printf 'base version\n' > "$tmp/target-updated.txt"
  git -C "$tmp" add target-updated.txt
  bad_tree="$(git -C "$tmp" write-tree)"
  bad_merge="$(printf 'Bad stale-tree merge\n' | git -C "$tmp" commit-tree "$bad_tree" -p "$feature_head" -p "$base_head")"
  if check_merge "$tmp" "$bad_merge" "$base_branch" >/dev/null 2>&1; then
    fail 'stale feature-first merge that drops or overwrites target-side content was accepted'
  fi

  base_first_tree="$(git -C "$tmp" rev-parse "$good_merge^{tree}")"
  base_first_merge="$(printf 'Base-first valid merge\n' | git -C "$tmp" commit-tree "$base_first_tree" -p "$base_head" -p "$feature_head")"
  check_merge "$tmp" "$base_first_merge" "$base_branch" >/dev/null || fail 'valid base-first merge was rejected'

  check_merge "$tmp" "$feature_head" "$base_branch" >/dev/null || fail 'non-merge commit was not skipped'
  printf '[merge-tree-check] self-test passed (4 merge-tree scenarios)\n'
}

if ((SELF_TEST)); then
  self_test
else
  check_merge "$ROOT" "$MERGE_COMMIT" "$BASE_REF"
fi
