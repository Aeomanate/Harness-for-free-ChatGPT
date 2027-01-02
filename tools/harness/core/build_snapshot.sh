#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="${HARNESS_WORKSPACE_ROOT:-${GITHUB_WORKSPACE:-$(git rev-parse --show-toplevel)}}"
ROOT="$(cd "$ROOT" && pwd -P)" || { printf 'ERROR: Workspace root is unavailable\n' >&2; exit 1; }
cd "$ROOT"

REPO_CLONE=0
usage() {
  printf 'Usage: build_snapshot.sh [--repo-clone]\\n'
}
while (($#)); do
  case "$1" in
    --repo-clone) REPO_CLONE=1; shift;;
    -h|--help) usage; exit 0;;
    *) printf 'ERROR: Unknown argument: %s\\n' "$1" >&2; exit 2;;
  esac
done

fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
command -v tar >/dev/null 2>&1 || fail 'Required utility missing: tar'
git rev-parse --verify HEAD >/dev/null 2>&1 || fail 'Not inside a Git worktree'
git diff --quiet HEAD -- || fail 'Tracked worktree differs from HEAD; refusing a non-exact snapshot'
git diff --cached --quiet HEAD -- || fail 'Index differs from HEAD; refusing a non-exact snapshot'
: "${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is required}"
: "${GITHUB_REF_NAME:?GITHUB_REF_NAME is required}"

OUT="$ROOT/snapshot"
[[ ! -L "$OUT" ]] || fail "Snapshot output directory must not be a symbolic link: $OUT"
[[ ! -e "$OUT" || -d "$OUT" ]] || fail "Snapshot output path is not a directory: $OUT"
printf '[snapshot] prepare exact-head output directory\n'
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd -P)" || fail "Cannot resolve snapshot output directory: $OUT"
[[ "$OUT" == "$ROOT/snapshot" ]] || fail "Snapshot output escaped the workspace: $OUT"
for name in files.jsonl submodules.jsonl paths.list source.tar.gz snapshot.json repo-clone.tar.gz repo-clone.json; do
  [[ ! -L "$OUT/$name" ]] || fail "Snapshot output file must not be a symbolic link: $OUT/$name"
done
: > "$OUT/files.jsonl"
: > "$OUT/submodules.jsonl"
: > "$OUT/paths.list"
printf '[snapshot] enumerate committed blobs and submodule pins\n'
while IFS= read -r -d '' record; do
  meta="${record%%$'\t'*}"
  path="${record#*$'\t'}"
  read -r mode type sha <<< "$meta"
  [[ "$path" != *$'\n'* && "$path" != *$'\r'* && "$path" != *$'\t'* ]] || fail "Control character in tracked path: $path"
  case "$type:$mode" in
    blob:100644|blob:100755)
      printf '%s\0' "$path" >> "$OUT/paths.list"
      size="$(git cat-file -s "$sha")"
      jq -cn --arg path "$path" --arg mode "$mode" --arg blob_sha "$sha" --argjson size "$size" '{path:$path,mode:$mode,blob_sha:$blob_sha,size:$size}' >> "$OUT/files.jsonl"
      ;;
    commit:160000)
      jq -cn --arg path "$path" --arg commit "$sha" '{path:$path,commit:$commit}' >> "$OUT/submodules.jsonl"
      ;;
    *)
      fail "Unsupported tracked object or mode: $path ($type/$mode)"
      ;;
  esac
done < <(git ls-tree -r -z --full-tree HEAD)

printf '[snapshot] archive committed files; submodule contents are excluded\n'
tar -czf "$OUT/source.tar.gz" --null -T "$OUT/paths.list"
printf '[snapshot] build Git-blob and submodule manifest\n'
jq -s --arg repository "$GITHUB_REPOSITORY" --arg ref "$GITHUB_REF_NAME" --arg commit "$(git rev-parse HEAD)" --arg tree "$(git rev-parse 'HEAD^{tree}')" --slurpfile submodules "$OUT/submodules.jsonl" '{schema_version:1,repository:$repository,ref:$ref,commit:$commit,tree:$tree,files:.,submodules:$submodules}' "$OUT/files.jsonl" > "$OUT/snapshot.json"

rm "$OUT/paths.list" "$OUT/files.jsonl" "$OUT/submodules.jsonl"
printf '[snapshot] commit=%s files=%s submodules=%s archive_bytes=%s\n' "$(git rev-parse HEAD)" "$(jq '.files|length' "$OUT/snapshot.json")" "$(jq '.submodules|length' "$OUT/snapshot.json")" "$(wc -c < "$OUT/source.tar.gz" | tr -d ' ')"
