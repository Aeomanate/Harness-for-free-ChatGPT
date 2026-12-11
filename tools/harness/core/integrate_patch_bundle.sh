#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  printf 'Usage: %s PATCH_FOLDER_OR_ZIP\n' "$(basename "$0")"
}
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
info() { printf '\n==> %s\n' "$*"; }

[[ $# -eq 1 ]] || { usage >&2; fail 'Provide exactly one patch folder or ZIP archive'; }
INPUT=$1
if [[ -d "$INPUT" ]]; then INPUT="$(cd "$INPUT" && pwd)"; elif [[ -f "$INPUT" ]]; then INPUT="$(cd "$(dirname "$INPUT")" && pwd)/$(basename "$INPUT")"; fi
ROOT=$(git rev-parse --show-toplevel 2>/dev/null) || fail 'Run inside the target Git repository'
cd "$ROOT"
[[ -z "$(git status --porcelain)" ]] || fail 'Working tree must be clean before applying a multi-branch bundle'
REMOTE=origin
git remote get-url "$REMOTE" >/dev/null 2>&1 || fail "Git remote '$REMOTE' does not exist"
GIT_USER_NAME=$(git config user.name || true)
GIT_USER_EMAIL=$(git config user.email || true)
[[ -n "$GIT_USER_NAME" && -n "$GIT_USER_EMAIL" ]] || fail 'Configure git user.name and user.email first'
command -v sha256sum >/dev/null || fail 'sha256sum is required'

TMP_DIR=$(mktemp -d)
ORIGINAL_BRANCH=$(git branch --show-current)
ORIGINAL_COMMIT=$(git rev-parse --verify HEAD)
RESTORE_NEEDED=0
cleanup() {
  status=$?
  if [[ $RESTORE_NEEDED -eq 1 ]]; then
    if [[ -n "$ORIGINAL_BRANCH" ]]; then
      git switch "$ORIGINAL_BRANCH" >/dev/null 2>&1 || printf 'WARNING: Could not restore branch %s\n' "$ORIGINAL_BRANCH" >&2
    else
      git switch --detach "$ORIGINAL_COMMIT" >/dev/null 2>&1 || printf 'WARNING: Could not restore original detached checkout\n' >&2
    fi
  fi
  rm -rf -- "$TMP_DIR"
  exit "$status"
}
trap cleanup EXIT

if [[ -d "$INPUT" ]]; then
  BUNDLE=$(cd "$INPUT" && pwd)
elif [[ -f "$INPUT" ]]; then
  command -v unzip >/dev/null || fail 'unzip is required for ZIP bundles'
  command -v zipinfo >/dev/null || fail 'zipinfo is required for ZIP bundles'
  BUNDLE="$TMP_DIR/bundle"
  mkdir -p "$BUNDLE"
  ZIP_NAMES=$(zipinfo -1 "$INPUT") || fail 'Cannot list ZIP contents'
  [[ -n "$ZIP_NAMES" ]] || fail 'Bundle ZIP is empty'
  while IFS= read -r entry; do
    [[ "$entry" =~ ^(patches.conf|MANIFEST.sha256|patches/[A-Za-z0-9._/-]+)$ ]] || fail "Unsafe or unexpected ZIP entry: $entry"
    [[ "$entry" != *../* && "$entry" != /* ]] || fail "Unsafe ZIP path: $entry"
  done <<< "$ZIP_NAMES"
  [[ -z "$(zipinfo -l "$INPUT" | awk 'substr($1,1,1)=="l" {print; exit}')" ]] || fail 'ZIP symlinks are not allowed'
  unzip -q "$INPUT" -d "$BUNDLE" || fail 'ZIP extraction failed'
else
  fail "Patch bundle not found: $INPUT"
fi

[[ -f "$BUNDLE/patches.conf" && -f "$BUNDLE/MANIFEST.sha256" && -d "$BUNDLE/patches" ]] || fail 'Bundle must contain patches.conf, MANIFEST.sha256 and patches/'
(cd "$BUNDLE" && sha256sum -c MANIFEST.sha256) || fail 'Bundle checksum validation failed'

declare -a TARGETS=() SERIES_FILES=() BRANCHES=() PUSH_REFS=()
while IFS=$'\t' read -r kind target series extra || [[ -n "${kind:-}${target:-}${series:-}${extra:-}" ]]; do
  [[ -z "${kind:-}" || "$kind" == \#* ]] && continue
  [[ "$kind" == branch && -z "${extra:-}" ]] || fail 'Invalid patches.conf record; expected: branch<TAB>target-branch<TAB>series-path'
  [[ "$target" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*$ && "$target" != *..* ]] || fail "Invalid target branch: $target"
  [[ "$series" =~ ^patches/[A-Za-z0-9._/-]+\.tsv$ && "$series" != *..* ]] || fail "Invalid series path: $series"
  for seen in "${TARGETS[@]}"; do [[ "$seen" != "$target" ]] || fail "Duplicate target branch: $target"; done
  [[ -f "$BUNDLE/$series" ]] || fail "Series file not found: $series"
  TARGETS+=("$target")
  SERIES_FILES+=("$BUNDLE/$series")
done < "$BUNDLE/patches.conf"
(("${#TARGETS[@]}" > 0)) || fail 'patches.conf contains no target branches'

# Validate every series before changing branches.
for i in "${!TARGETS[@]}"; do
  count=0
  while IFS=$'\t' read -r patch message extra || [[ -n "${patch:-}${message:-}${extra:-}" ]]; do
    [[ -z "${patch:-}" || "$patch" == \#* ]] && continue
    [[ -z "${extra:-}" && "$patch" =~ ^[A-Za-z0-9][A-Za-z0-9._/-]*\.patch$ && "$patch" != *..* && "$patch" != *//* ]] || fail "Invalid patch record in ${SERIES_FILES[$i]}"
    [[ -n "${message:-}" && "$message" == "${message# }" && "$message" == "${message% }" && "$message" != *$'\n'* ]] || fail "Invalid commit message for $patch"
    [[ -f "$BUNDLE/patches/$patch" ]] || fail "Patch file missing: $patch"
    count=$((count + 1))
  done < "${SERIES_FILES[$i]}"
  ((count > 0)) || fail "No patches listed for ${TARGETS[$i]}"
done

# Apply and commit against each branch's current remote content. No base SHA or
# caller-checked-out branch is part of the bundle contract.
for i in "${!TARGETS[@]}"; do
  target=${TARGETS[$i]}
  info "Fetching current $REMOTE/$target"
  git fetch --no-tags "$REMOTE" "refs/heads/$target:refs/remotes/$REMOTE/$target" || fail "Cannot fetch target branch: $target"
  if git show-ref --verify --quiet "refs/heads/$target"; then
    git switch "$target"
    RESTORE_NEEDED=1
    git merge --ff-only "refs/remotes/$REMOTE/$target" || fail "Local branch $target diverges from its remote; reconcile it first"
  else
    git switch --track -c "$target" "refs/remotes/$REMOTE/$target"
    RESTORE_NEEDED=1
  fi

  while IFS=$'\t' read -r patch message extra || [[ -n "${patch:-}${message:-}${extra:-}" ]]; do
    [[ -z "${patch:-}" || "$patch" == \#* ]] && continue
    info "Applying $target: $patch"
    git apply --check "$BUNDLE/patches/$patch" || fail "Patch does not match current $target content: $patch"
    git apply "$BUNDLE/patches/$patch"
    git add -A
    git diff --cached --check || fail "Whitespace check failed: $patch"
    git diff --cached --quiet && fail "Patch made no changes (already applied or empty): $patch"
    git commit -m "$message"
  done < "${SERIES_FILES[$i]}"
  BRANCHES+=("$target")
  PUSH_REFS+=("refs/heads/$target:refs/heads/$target")
done

info 'Publishing all updated branches in one atomic push'
git push --atomic "$REMOTE" "${PUSH_REFS[@]}" || fail 'Atomic push failed; no target branch should have been updated'
info "Applied ${#BRANCHES[@]} branch series successfully"
for branch in "${BRANCHES[@]}"; do printf '  %s\n' "$branch"; done
