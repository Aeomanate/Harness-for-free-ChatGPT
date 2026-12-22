#!/usr/bin/env bash
set -Eeuo pipefail

usage() { printf 'Usage: %s PATCH_FOLDER_OR_ZIP\n' "${0##*/}"; }
fail() { printf '[patch-applier] ERROR: %s\n' "$*" >&2; exit 1; }
info() { printf '[patch-applier] %s\n' "$*"; }
(( BASH_VERSINFO[0] >= 4 )) || fail "Bash 4.0 or newer is required (found $BASH_VERSION)"
safe_relative_path() {
  local path=$1
  [[ -n "$path" && "$path" != /* && "$path" != *$'\n'* && "$path" != *$'\r'* ]] || return 1
  [[ "$path" != *'\'* ]] || return 1
  case "/$path/" in *'//'*|*'/./'*|*'/../'*) return 1 ;; esac
}

[[ $# -eq 1 ]] || { usage >&2; fail 'Provide exactly one patch folder or ZIP archive'; }
for tool in git sha256sum awk sort uniq unzip zipinfo find sed dirname basename mktemp cp mkdir rm; do command -v "$tool" >/dev/null 2>&1 || fail "Required tool missing: $tool"; done
INPUT=$1
if [[ -d "$INPUT" ]]; then INPUT="$(cd "$INPUT" && pwd -P)"; elif [[ -f "$INPUT" ]]; then INPUT="$(cd "$(dirname "$INPUT")" && pwd -P)/$(basename "$INPUT")"; fi
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || fail 'Run inside the local target Git repository'
cd "$ROOT"
[[ -z "$(git status --porcelain)" ]] || fail 'Working tree must be clean'
REMOTE=origin
git remote get-url "$REMOTE" >/dev/null 2>&1 || fail "Git remote '$REMOTE' does not exist"
mapfile -t FETCH_URLS < <(git remote get-url --all "$REMOTE") || fail "Cannot resolve fetch URL for '$REMOTE'"
mapfile -t PUSH_URLS < <(git remote get-url --push --all "$REMOTE") || fail "Cannot resolve push URL for '$REMOTE'"
((${#FETCH_URLS[@]} == 1 && ${#PUSH_URLS[@]} == 1)) || fail "Remote '$REMOTE' must have exactly one fetch URL and one push URL"
[[ "${FETCH_URLS[0]}" == "${PUSH_URLS[0]}" ]] || fail "Fetch and push URLs for '$REMOTE' must match exactly"
GIT_USER_NAME=$(git config user.name || true)
GIT_USER_EMAIL=$(git config user.email || true)
[[ -n "$GIT_USER_NAME" && -n "$GIT_USER_EMAIL" ]] || fail 'Configure git user.name and user.email first'
TMP_DIR=$(mktemp -d)
FETCH_HEAD_PATH=$(git rev-parse --git-path FETCH_HEAD)
[[ "$FETCH_HEAD_PATH" == /* ]] || FETCH_HEAD_PATH="$ROOT/$FETCH_HEAD_PATH"
FETCH_HEAD_EXISTED=0
if [[ -f "$FETCH_HEAD_PATH" ]]; then cp -- "$FETCH_HEAD_PATH" "$TMP_DIR/original-FETCH_HEAD"; FETCH_HEAD_EXISTED=1; fi
declare -a WORKTREES=() TARGETS=() SERIES_FILES=() CANDIDATES=()
declare -A TARGET_INDEX=() PARENT_BY_CHILD=() CANDIDATE_BY_BRANCH=()
cleanup() {
  status=$?
  set +e
  for wt in "${WORKTREES[@]}"; do
    git -C "$ROOT" worktree remove --force "$wt" >/dev/null 2>&1 || printf '[patch-applier] WARNING: could not remove temporary worktree %s\n' "$wt" >&2
  done
  if [[ $FETCH_HEAD_EXISTED -eq 1 ]]; then cp -- "$TMP_DIR/original-FETCH_HEAD" "$FETCH_HEAD_PATH" || printf "[patch-applier] WARNING: could not restore FETCH_HEAD\n" >&2; else rm -f -- "$FETCH_HEAD_PATH" || printf "[patch-applier] WARNING: could not restore the original FETCH_HEAD state\n" >&2; fi
  rm -rf -- "$TMP_DIR"
  exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if [[ -d "$INPUT" ]]; then
  BUNDLE="$INPUT"
elif [[ -f "$INPUT" ]]; then
  ZIP="$INPUT"
  BUNDLE="$TMP_DIR/bundle"
  mkdir -p "$BUNDLE"
  ZIP_NAMES=$(zipinfo -1 "$ZIP") || fail 'Cannot list ZIP contents'
  [[ -n "$ZIP_NAMES" ]] || fail 'Bundle ZIP is empty'
  while IFS= read -r entry; do
    [[ -n "$entry" ]] || fail 'ZIP contains an empty path'
    safe_relative_path "${entry%/}" || fail "Unsafe ZIP path: $entry"
    if [[ "$entry" == */ ]]; then
      [[ "$entry" =~ ^patches(/[A-Za-z0-9._-]+)*/$ ]] || fail "Unexpected ZIP directory: $entry"
    else
      [[ "$entry" == patches.conf || "$entry" == MANIFEST.sha256 || "$entry" =~ ^patches/[A-Za-z0-9._/-]+$ ]] || fail "Unexpected ZIP entry: $entry"
    fi
  done <<< "$ZIP_NAMES"
  [[ -z "$(printf '%s\n' "$ZIP_NAMES" | sort | uniq -d)" ]] || fail 'ZIP contains duplicate entries'
  [[ -z "$(zipinfo -l "$ZIP" | awk 'substr($1,1,1)=="l" {print; exit}')" ]] || fail 'ZIP symlinks are not allowed'
  unzip -q "$ZIP" -d "$BUNDLE" || fail 'ZIP extraction failed'
else
  fail "Patch bundle not found: $INPUT"
fi

[[ -f "$BUNDLE/patches.conf" && -f "$BUNDLE/MANIFEST.sha256" && -d "$BUNDLE/patches" ]] || fail 'Bundle must contain patches.conf, MANIFEST.sha256 and patches/'
[[ ! -L "$BUNDLE/patches.conf" && ! -L "$BUNDLE/MANIFEST.sha256" && ! -L "$BUNDLE/patches" ]] || fail 'Bundle entries must not be symbolic links'
[[ -z "$(find "$BUNDLE" -type l -print -quit)" ]] || fail 'Bundle contains symbolic links'
[[ -z "$(find "$BUNDLE" ! -type f ! -type d -print -quit)" ]] || fail 'Bundle contains a special file; only regular files and directories are allowed'

# The manifest must cover every payload file exactly once; sha256sum alone does
# not reject omitted files, so compare its path set with the extracted bundle.
EXPECTED_FILES=$(cd "$BUNDLE" && find . -type f ! -name MANIFEST.sha256 -print | sed "s#^\./##" | LC_ALL=C sort)
while IFS= read -r path; do
  case "$path" in
    patches.conf|MANIFEST.sha256) ;;
    patches/*.tsv|patches/*.patch) safe_relative_path "$path" || fail "Unsafe bundle path: $path" ;;
    *) fail "Unexpected bundle file: $path" ;;
  esac
done <<< "$EXPECTED_FILES"
MANIFEST_FILES=$(awk 'length($0)>=67 && substr($0,65,2)=="  " {print substr($0,67)}' "$BUNDLE/MANIFEST.sha256" | LC_ALL=C sort)
[[ -n "$EXPECTED_FILES" && "$EXPECTED_FILES" == "$MANIFEST_FILES" ]] || fail 'MANIFEST.sha256 must cover every payload file exactly once and no other path'
(cd "$BUNDLE" && sha256sum --strict -c MANIFEST.sha256) >/dev/null || fail 'Bundle checksum validation failed'

# Parse ordered branch series and optional dependency edges. A child branch is
# prepared on top of the prepared parent branch, preserving stacked PR history.
while IFS=$'\t' read -r kind target value extra || [[ -n "${kind:-}${target:-}${value:-}${extra:-}" ]]; do
  [[ -z "${kind:-}" || "$kind" == \#* ]] && continue
  [[ -z "${extra:-}" ]] || fail 'Unexpected extra tab-separated field in patches.conf'
  case "$kind" in
    branch)
      [[ -n "${target:-}" && -n "${value:-}" ]] || fail 'Invalid branch record; expected branch<TAB>target<TAB>series'
      [[ "$target" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ ]] || fail "Invalid target branch: $target"
      git check-ref-format --branch "$target" >/dev/null 2>&1 || fail "Invalid target branch: $target"
      [[ "$value" == patches/*.tsv ]] && safe_relative_path "$value" || fail "Invalid series path: $value"
      [[ -f "$BUNDLE/$value" && ! -L "$BUNDLE/$value" ]] || fail "Series file missing or unsafe: $value"
      [[ -z "${TARGET_INDEX[$target]+x}" ]] || fail "Duplicate target branch: $target"
      TARGET_INDEX[$target]=${#TARGETS[@]}
      TARGETS+=("$target")
      SERIES_FILES+=("$BUNDLE/$value")
      ;;
    depends)
      [[ "$target" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ && "$value" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ ]] || fail "Invalid dependency branch name: $target -> $value"
      git check-ref-format --branch "$target" >/dev/null 2>&1 || fail "Invalid dependency child branch: $target"
      git check-ref-format --branch "$value" >/dev/null 2>&1 || fail "Invalid dependency parent branch: $value"
      [[ -n "${target:-}" && -n "${value:-}" ]] || fail 'Invalid dependency; expected depends<TAB>child<TAB>parent'
      [[ -z "${PARENT_BY_CHILD[$target]+x}" ]] || fail "Duplicate dependency for $target"
      PARENT_BY_CHILD[$target]=$value
      ;;
    *) fail "Unknown patches.conf record type: $kind" ;;
  esac
done < "$BUNDLE/patches.conf"
((${#TARGETS[@]} > 0)) || fail 'patches.conf contains no branch records'

for child in "${!PARENT_BY_CHILD[@]}"; do
  parent=${PARENT_BY_CHILD[$child]}
  [[ -n "${TARGET_INDEX[$child]+x}" && -n "${TARGET_INDEX[$parent]+x}" ]] || fail "Dependency references an unknown branch: $child -> $parent"
  (( TARGET_INDEX[$parent] < TARGET_INDEX[$child] )) || fail "Dependency parent must appear before child: $child -> $parent"
done

# Validate every patch record before fetching or creating any worktree.
for i in "${!TARGETS[@]}"; do
  count=0
  while IFS=$'\t' read -r patch message extra || [[ -n "${patch:-}${message:-}${extra:-}" ]]; do
    [[ -z "${patch:-}" || "$patch" == \#* ]] && continue
    [[ -z "${extra:-}" && "$patch" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*\.patch$ ]] && safe_relative_path "$patch" || fail "Invalid patch record in ${SERIES_FILES[$i]}"
    [[ -n "${message:-}" && "$message" == "${message# }" && "$message" == "${message% }" && "$message" != *$'\n'* ]] || fail "Invalid commit message for $patch"
    [[ -f "$BUNDLE/patches/$patch" && ! -L "$BUNDLE/patches/$patch" ]] || fail "Patch file missing or unsafe: $patch"
    count=$((count + 1))
  done < "${SERIES_FILES[$i]}"
  ((count > 0)) || fail "No patches listed for ${TARGETS[$i]}"
done

mkdir -p "$TMP_DIR/worktrees"
for i in "${!TARGETS[@]}"; do
  target=${TARGETS[$i]}
  info "Fetch origin/$target"
  git fetch --no-tags "$REMOTE" "refs/heads/$target" || fail "Cannot fetch target branch: $target"
  base=$(git rev-parse --verify FETCH_HEAD) || fail "Cannot resolve fetched branch: $target"
  wt="$TMP_DIR/worktrees/$i"
  git worktree add --detach "$wt" "$base" >/dev/null || fail "Cannot create temporary worktree for $target"
  WORKTREES+=("$wt")

  if [[ -n "${PARENT_BY_CHILD[$target]+x}" ]]; then
    parent=${PARENT_BY_CHILD[$target]}
    info "Integrate prepared $parent into $target"
    git -C "$wt" merge --no-edit --no-ff "${CANDIDATE_BY_BRANCH[$parent]}" >/dev/null || fail "Cannot integrate $parent into $target; resolve the conflict in the bundle before retrying"
  fi

  while IFS=$'\t' read -r patch message extra || [[ -n "${patch:-}${message:-}${extra:-}" ]]; do
    [[ -z "${patch:-}" || "$patch" == \#* ]] && continue
    info "Apply $target: $patch"
    git -C "$wt" apply --check --index "$BUNDLE/patches/$patch" || fail "Patch does not match $target: $patch"
    git -C "$wt" apply --index "$BUNDLE/patches/$patch"
    git -C "$wt" diff --cached --check || fail "Whitespace check failed: $patch"
    git -C "$wt" diff --cached --quiet && fail "Patch made no changes: $patch"
    git -C "$wt" -c user.name="$GIT_USER_NAME" -c user.email="$GIT_USER_EMAIL" commit -m "$message" >/dev/null
  done < "${SERIES_FILES[$i]}"

  candidate=$(git -C "$wt" rev-parse HEAD)
  CANDIDATES+=("$candidate")
  CANDIDATE_BY_BRANCH[$target]=$candidate
  info "Prepared $target at ${candidate:0:12}"
done

PUSH_REFS=()
for i in "${!TARGETS[@]}"; do PUSH_REFS+=("${CANDIDATES[$i]}:refs/heads/${TARGETS[$i]}"); done
info 'Publish all branches atomically'
git push --atomic "$REMOTE" "${PUSH_REFS[@]}" >/dev/null || fail 'Atomic push rejected; no target branch was updated. Check remote changes and retry.'
info "Success: ${#TARGETS[@]} branch series published"
for i in "${!TARGETS[@]}"; do printf '  %s %s\n' "${TARGETS[$i]}" "${CANDIDATES[$i]}"; done
