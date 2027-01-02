#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="${HARNESS_WORKSPACE_ROOT:-${GITHUB_WORKSPACE:-$(git rev-parse --show-toplevel)}}"
ROOT="$(cd "$ROOT" && pwd -P)" || { printf 'ERROR: Workspace root is unavailable\n' >&2; exit 1; }
cd "$ROOT"

REPO_CLONE=0
usage() {
  printf 'Usage: build_snapshot.sh [--repo-clone]\n'
}
while (($#)); do
  case "$1" in
    --repo-clone) REPO_CLONE=1; shift;;
    -h|--help) usage; exit 0;;
    *) printf 'ERROR: Unknown argument: %s\n' "$1" >&2; exit 2;;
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
for name in files.jsonl submodules.jsonl paths.list source.tar.gz snapshot.json; do
  [[ ! -L "$OUT/$name" ]] || fail "Snapshot output file must not be a symbolic link: $OUT/$name"
done
if ((REPO_CLONE)); then
  for name in repo-clone.tar.gz repo-clone.json; do
    [[ ! -L "$OUT/$name" ]] || fail "Repo-clone output file must not be a symbolic link: $OUT/$name"
  done
fi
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

if ((REPO_CLONE)); then
  command -v sha256sum >/dev/null 2>&1 || fail 'Required utility missing: sha256sum'
  SOURCE_HEAD="$(git rev-parse HEAD)"
  SOURCE_TREE="$(git rev-parse 'HEAD^{tree}')"
  COMMON_GIT_DIR="$(git rev-parse --path-format=absolute --git-common-dir)"
  [[ -d "$COMMON_GIT_DIR" && ! -L "$COMMON_GIT_DIR" ]] || fail "Git common directory is missing or unsafe: $COMMON_GIT_DIR"

  if git -C "$ROOT" config --local --no-includes --get-regexp '^(http\..*extraheader|credential\.)' >/dev/null 2>&1; then
    fail 'CI checkout contains credential-bearing Git configuration; refusing to archive it'
  fi
  if git -C "$ROOT" remote | while IFS= read -r remote; do git -C "$ROOT" remote get-url "$remote"; done | grep -Eq '^https?://[^/@]+@'; then
    fail 'CI checkout remote URL contains embedded credentials'
  fi

  printf '[repo-clone] create standalone full clone from CI Git object database\n'
  CLONE_PARENT="$(mktemp -d "${RUNNER_TEMP:-${TMPDIR:-/tmp}}/repo-clone.XXXXXX")"
  cleanup_clone() { [[ -z "${CLONE_PARENT:-}" ]] || rm -rf -- "$CLONE_PARENT"; }
  trap cleanup_clone EXIT
  CLONE_ROOT="$CLONE_PARENT/repository"
  git clone --no-hardlinks --no-checkout "$COMMON_GIT_DIR" "$CLONE_ROOT" >/dev/null
  git -C "$CLONE_ROOT" fetch --force --no-tags --update-head-ok "$COMMON_GIT_DIR" '+refs/*:refs/*' >/dev/null
  git -C "$CLONE_ROOT" checkout --detach "$SOURCE_HEAD" >/dev/null

  [[ "$(git -C "$CLONE_ROOT" rev-parse HEAD)" == "$SOURCE_HEAD" ]] || fail 'Full clone HEAD differs from the CI checkout'
  [[ "$(git -C "$CLONE_ROOT" rev-parse 'HEAD^{tree}')" == "$SOURCE_TREE" ]] || fail 'Full clone tree differs from the CI checkout'
  [[ -z "$(git -C "$CLONE_ROOT" status --porcelain)" ]] || fail 'Full clone worktree is not clean'

  while IFS=' ' read -r ref object symref; do
    [[ -n "$ref" ]] || continue
    if [[ -n "$symref" ]]; then
      git -C "$CLONE_ROOT" symbolic-ref --delete "$ref" >/dev/null 2>&1 || true
      git -C "$CLONE_ROOT" symbolic-ref "$ref" "$symref"
    else
      actual="$(git -C "$CLONE_ROOT" rev-parse --verify "$ref" 2>/dev/null || true)"
      [[ "$actual" == "$object" ]] || fail "Full clone is missing or has a mismatched ref: $ref"
    fi
  done < <(git for-each-ref --format='%(refname) %(objectname) %(symref)')

  if git -C "$CLONE_ROOT" config --local --get-regexp '^(http\..*extraheader|credential\.|includeIf\.)' >/dev/null 2>&1; then
    fail 'Full clone contains credential or external-include Git configuration'
  fi
  if git -C "$CLONE_ROOT" remote get-url origin | grep -Eq '^https?://[^/@]+@'; then
    fail 'Full clone origin URL contains embedded credentials'
  fi
  git -C "$CLONE_ROOT" remote set-url origin "${GITHUB_SERVER_URL:-https://github.com}/$GITHUB_REPOSITORY.git"

  REFS_JSON="$(git -C "$CLONE_ROOT" for-each-ref --format='%(refname) %(objectname) %(symref)' | jq -R 'split(" ") | {name:.[0],object:.[1],symbolic_target:(.[2] // "")}' | jq -s '.')"
  printf '[repo-clone] archive complete Git working tree and metadata\n'
  tar -czf "$OUT/repo-clone.tar.gz" -C "$CLONE_PARENT" repository
  ARCHIVE_SHA256="$(sha256sum "$OUT/repo-clone.tar.gz" | awk '{print $1}')"
  ARCHIVE_BYTES="$(wc -c < "$OUT/repo-clone.tar.gz" | tr -d ' ')"
  jq -n \
    --arg repository "$GITHUB_REPOSITORY" \
    --arg ref "$GITHUB_REF_NAME" \
    --arg commit "$SOURCE_HEAD" \
    --arg tree "$SOURCE_TREE" \
    --arg archive_sha256 "$ARCHIVE_SHA256" \
    --argjson archive_bytes "$ARCHIVE_BYTES" \
    --argjson refs "$REFS_JSON" \
    '{schema_version:1,repository:$repository,ref:$ref,commit:$commit,tree:$tree,archive:"repo-clone.tar.gz",archive_sha256:$archive_sha256,archive_bytes:$archive_bytes,refs:$refs}' \
    > "$OUT/repo-clone.json"
  printf '[repo-clone] commit=%s refs=%s archive_bytes=%s sha256=%s\n' "$SOURCE_HEAD" "$(jq '.refs|length' "$OUT/repo-clone.json")" "$ARCHIVE_BYTES" "$ARCHIVE_SHA256"
  rm -rf -- "$CLONE_PARENT"
  CLONE_PARENT=""
  trap - EXIT
fi
