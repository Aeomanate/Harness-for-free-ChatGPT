#!/usr/bin/env bash
set -euo pipefail

ROOT="\${GITHUB_WORKSPACE:-$PWD}"
MERGE_COMMIT="HEAD"
SELF_TEST=0

fail() {
  printf '[merge-tree-check] ERROR: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'USAGE'
Usage:
  check_merge_tree_preserves_base.sh [--root REPO] [--merge-commit COMMIT]
  check_merge_tree_preserves_base.sh --self-test

For merge commits, reject paths deleted from the first parent unless the
feature side explicitly deleted those paths relative to the merge base.
Non-merge commits are reported and skipped.
USAGE
}

while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --merge-commit) (($# >= 2)) || fail '--merge-commit requires a commit'; MERGE_COMMIT="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "unknown argument: $1" ;;
  esac
done

check_merge() {
  local root="$1" merge="$2" parent_line p1 p2 extra merge_base path
  local -a base_deleted=() feature_deleted=() unexpected=()
  local -A feature_deleted_set=()

  git -C "$root" rev-parse --is-inside-work-tree >/dev/null 2>&1 || fail "not a git repository: $root"
  merge="$(git -C "$root" rev-parse --verify "$merge^{commit}")" || fail "merge commit not found: $merge"
  parent_line="$(git -C "$root" rev-list --parents -n 1 "$merge")"
  read -r _ p1 p2 extra <<< "$parent_line"

  if [[ -z "\${p2:-}" ]]; then
    printf '[merge-tree-check] skip non-merge commit %s\n' "\${merge:0:12}"
    return 0
  fi
  [[ -z "\${extra:-}" ]] || fail "octopus merges are not supported: \${merge:0:12}"

  merge_base="$(git -C "$root" merge-base "$p1" "$p2")" || fail "unable to find merge base for \${merge:0:12}"
  mapfile -d '' -t base_deleted < <(git -C "$root" diff --name-only -z --diff-filter=D "$p1" "$merge")
  mapfile -d '' -t feature_deleted < <(git -C "$root" diff --name-only -z --diff-filter=D "$merge_base" "$p2")

  for path in "\${feature_deleted[@]}"; do
    feature_deleted_set["$path"]=1
  done
  for path in "\${base_deleted[@]}"; do
    [[ -n "\${feature_deleted_set[$path]+x}" ]] || unexpected+=("$path")
  done

  if (("\${#unexpected[@]}")); then
    printf '[merge-tree-check] ERROR: merge %s dropped base-owned paths not deleted by the feature branch:\n' "\${merge:0:12}" >&2
    printf '  - %s\n' "\${unexpected[@]}" >&2
    return 1
  fi
  printf '[merge-tree-check] validated merge %s; no base-owned paths were dropped\n' "\${merge:0:12}"
}

self_test() {
  local tmp base_branch feature_head base_head good_merge bad_tree bad_merge delete_head delete_tree delete_merge
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  git -C "$tmp" init -q
  git -C "$tmp" config user.name 'Harness Test'
  git -C "$tmp" config user.email 'harness-test@example.invalid'
  printf 'base\n' > "$tmp/base.txt"
  git -C "$tmp" add base.txt
  git -C "$tmp" commit -q -m 'Initial base'
  base_branch="$(git -C "$tmp" branch --show-current)"
  git -C "$tmp" checkout -q -b feature
  printf 'feature\n' > "$tmp/feature.txt"
  git -C "$tmp" add feature.txt
  git -C "$tmp" commit -q -m 'Feature change'
  feature_head="$(git -C "$tmp" rev-parse HEAD)"
  git -C "$tmp" checkout -q "$base_branch"
  printf 'base-only\n' > "$tmp/base-only.txt"
  git -C "$tmp" add base-only.txt
  git -C "$tmp" commit -q -m 'Base branch update'
  base_head="$(git -C "$tmp" rev-parse HEAD)"
  git -C "$tmp" checkout -q "$base_branch"
  git -C "$tmp" -c core.editor=true merge --no-ff -q --no-edit feature
  good_merge="$(git -C "$tmp" rev-parse HEAD)"
  check_merge "$tmp" "$good_merge" >/dev/null || fail 'valid merge was rejected'

  git -C "$tmp" checkout -q --detach "$good_merge"
  git -C "$tmp" rm -q base-only.txt
  bad_tree="$(git -C "$tmp" write-tree)"
  bad_merge="$(printf 'Bad stale-tree merge\n' | git -C "$tmp" commit-tree "$bad_tree" -p "$base_head" -p "$feature_head")"
  if check_merge "$tmp" "$bad_merge" >/dev/null 2>&1; then
    fail 'stale-tree merge that drops a base-only file was accepted'
  fi

  git -C "$tmp" checkout -q "$base_branch"
  git -C "$tmp" checkout -q -b feature-delete
  git -C "$tmp" rm -q base-only.txt
  git -C "$tmp" commit -q -m 'Feature intentionally deletes base-only file'
  delete_head="$(git -C "$tmp" rev-parse HEAD)"
  delete_tree="$(git -C "$tmp" rev-parse "$delete_head^{tree}")"
  delete_merge="$(printf 'Intentional deletion merge\n' | git -C "$tmp" commit-tree "$delete_tree" -p "$base_head" -p "$delete_head")"
  check_merge "$tmp" "$delete_merge" >/dev/null || fail 'intentional feature deletion was rejected'

  printf '[merge-tree-check] self-test passed (3 merge-tree scenarios)\n'
}

if ((SELF_TEST)); then
  self_test
else
  check_merge "$ROOT" "$MERGE_COMMIT"
fi
