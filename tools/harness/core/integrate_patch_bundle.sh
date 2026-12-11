#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REMOTE="origin"
BASE_BRANCH=""
BUNDLE=""
BRANCH=""
DRY_RUN=0

usage() {
  cat <<USAGE
Usage: $(basename "$0") --bundle PATH [options]

Prepare and publish a patch-only Harness archive. The archive contains commits.txt,
patches/*.patch and MANIFEST.sha256; this runner stays in the repository.

  --bundle PATH       Patch-only ZIP archive (required)
  --remote NAME       Git remote (default: origin)
  --base-branch NAME  Base branch (default: main)
  --branch NAME       Integration branch name (optional; fixed at preparation)
  --dry-run           Build and retain the ordered commits in a detached worktree
  -h, --help          Show this help

Run --dry-run first, then run again with the same bundle to push the prepared
commit chain. The original checkout remains on the selected base branch throughout.
The script never pushes to main, force-pushes, merges, resets or overwrites files.
USAGE
}
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
info() { printf '\n==> %s\n' "$*"; }

while (($#)); do
  case "$1" in
    --bundle) (($# >= 2)) || fail '--bundle requires a path'; BUNDLE="$2"; shift 2 ;;
    --remote) (($# >= 2)) || fail '--remote requires a value'; REMOTE="$2"; shift 2 ;;
    --base-branch) (($# >= 2)) || fail '--base-branch requires a value'; BASE_BRANCH="$2"; shift 2 ;;
    --branch) (($# >= 2)) || fail '--branch requires a value'; BRANCH="$2"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown argument: $1" ;;
  esac
done
[[ -n "$BUNDLE" ]] || fail 'Provide --bundle PATH'
[[ -f "$BUNDLE" ]] || fail "Bundle not found: $BUNDLE"
BUNDLE="$(cd -- "$(dirname -- "$BUNDLE")" && pwd)/$(basename -- "$BUNDLE")"
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || fail 'Run this script inside the target Git repository'
cd "$ROOT"
[[ -n "$BASE_BRANCH" ]] || BASE_BRANCH="$(git branch --show-current)"
[[ -n "$BASE_BRANCH" ]] || fail "Detached HEAD: provide --base-branch NAME"
[[ "$(git branch --show-current)" == "$BASE_BRANCH" ]] || fail "Check out the intended base branch '$BASE_BRANCH' before running this script"
[[ -z "$(git status --porcelain)" ]] || fail 'Working tree is not clean; commit or stash changes first'
git remote get-url "$REMOTE" >/dev/null 2>&1 || fail "Git remote '$REMOTE' does not exist"
GIT_USER_NAME="$(git config user.name || true)"
GIT_USER_EMAIL="$(git config user.email || true)"
[[ -n "$GIT_USER_NAME" ]] || fail 'Git user.name is not configured'
[[ -n "$GIT_USER_EMAIL" ]] || fail 'Git user.email is not configured'

TMP_DIR="$(mktemp -d)"
PREPARING_WT=""
PREPARED_STATE_WRITTEN=0
cleanup() {
  if [[ -n "$PREPARING_WT" && "$PREPARED_STATE_WRITTEN" -eq 0 && -d "$PREPARING_WT" ]]; then
    git worktree remove --force "$PREPARING_WT" >/dev/null 2>&1 || true
  fi
  rm -rf -- "$TMP_DIR"
}
trap cleanup EXIT
EXTRACTED="$TMP_DIR/bundle"
mkdir -p "$EXTRACTED"

# Validate archive paths and entries before extraction; verify payload hashes after extraction.
command -v zipinfo >/dev/null || fail 'zipinfo is required'
command -v unzip >/dev/null || fail 'unzip is required'
command -v sha256sum >/dev/null || fail 'sha256sum is required'
ZIP_LIST="$(zipinfo -1 "$BUNDLE")" || fail 'Cannot list ZIP contents'
[[ -n "$ZIP_LIST" ]] || fail 'Bundle is empty'
mapfile -t ZIP_NAMES <<<"$ZIP_LIST"
(( ${#ZIP_NAMES[@]} > 0 )) || fail 'Bundle is empty'
DUPLICATES="$(printf '%s\n' "${ZIP_NAMES[@]}" | LC_ALL=C sort | uniq -d)"
[[ -z "$DUPLICATES" ]] || fail "Bundle contains duplicate ZIP entries: $DUPLICATES"
for entry in "${ZIP_NAMES[@]}"; do
  [[ "$entry" =~ ^(commits\.txt|MANIFEST\.sha256|patches/[A-Za-z0-9][A-Za-z0-9._-]*\.patch)$ ]] || fail "Unexpected or unsafe ZIP entry: $entry"
done
ZIP_LONG="$(zipinfo -l "$BUNDLE")" || fail 'Cannot inspect ZIP metadata'
if awk 'substr($1,1,1)=="l" { found=1 } END { exit !found }' <<<"$ZIP_LONG"; then
  fail 'ZIP symlinks are not allowed'
fi
unzip -q "$BUNDLE" -d "$EXTRACTED"
[[ -f "$EXTRACTED/commits.txt" && -f "$EXTRACTED/MANIFEST.sha256" && -d "$EXTRACTED/patches" ]] || fail 'Bundle must contain commits.txt, MANIFEST.sha256 and patches/'
[[ -z "$(find "$EXTRACTED" -mindepth 1 -maxdepth 1 ! -name commits.txt ! -name MANIFEST.sha256 ! -name patches -print -quit)" ]] || fail 'Unexpected top-level bundle entry'
[[ -z "$(find "$EXTRACTED/patches" -mindepth 1 -maxdepth 1 ! -type f -print -quit)" ]] || fail 'Unexpected non-file entry in patches/'
[[ -z "$(find "$EXTRACTED/patches" -mindepth 1 -maxdepth 1 -type f ! -name '*.patch' -print -quit)" ]] || fail 'Unexpected non-patch file in patches/'
[[ -z "$(find "$EXTRACTED" -type l -print -quit)" ]] || fail 'Extracted symlink is not allowed'
declare -A MANIFEST_PATHS=()
while IFS='  ' read -r digest name; do
  [[ "$digest" =~ ^[0-9a-f]{64}$ ]] || fail 'Invalid digest in MANIFEST.sha256'
  [[ "$name" =~ ^(commits\.txt|patches/[A-Za-z0-9][A-Za-z0-9._-]*\.patch)$ ]] || fail "Unsafe manifest path: $name"
  [[ -z "${MANIFEST_PATHS[$name]+x}" ]] || fail "Duplicate manifest path: $name"
  MANIFEST_PATHS[$name]=1
done < "$EXTRACTED/MANIFEST.sha256"
[[ -n "${MANIFEST_PATHS[commits.txt]+x}" ]] || fail 'Manifest omits commits.txt'
for patch_file in "$EXTRACTED"/patches/*.patch; do
  manifest_name="patches/$(basename "$patch_file")"
  [[ -n "${MANIFEST_PATHS[$manifest_name]+x}" ]] || fail "Manifest omits $manifest_name"
done
EXPECTED_MANIFEST=$(( $(find "$EXTRACTED/patches" -maxdepth 1 -type f -name '*.patch' | wc -l) + 1 ))
[[ "${#MANIFEST_PATHS[@]}" -eq "$EXPECTED_MANIFEST" ]] || fail 'Manifest file set does not exactly match bundle payload'
(cd "$EXTRACTED" && sha256sum -c MANIFEST.sha256) || fail 'Bundle SHA-256 manifest validation failed'
BUNDLE_SHA="$(sha256sum "$BUNDLE" | awk '{print $1}')"

PATCHES=()
MESSAGES=()
BUNDLE_BASE_COMMIT=""
BUNDLE_BASE_TREE=""
while IFS=$'\t' read -r patch message || [[ -n "${patch:-}${message:-}" ]]; do
  if [[ "${patch:-}" == "# base-commit:"* ]]; then
    [[ -z "$BUNDLE_BASE_COMMIT" ]] || fail 'Duplicate # base-commit metadata'
    BUNDLE_BASE_COMMIT="${patch#"# base-commit: "}"
    continue
  fi
  if [[ "${patch:-}" == "# base-tree:"* ]]; then
    [[ -z "$BUNDLE_BASE_TREE" ]] || fail 'Duplicate # base-tree metadata'
    BUNDLE_BASE_TREE="${patch#"# base-tree: "}"
    continue
  fi
  [[ -z "${patch:-}" || "$patch" == \#* ]] && continue
  [[ "$patch" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*\.patch$ ]] || fail "Invalid patch filename in commits.txt: $patch"
  [[ -n "${message:-}" && "$message" == "${message# }" && "$message" == "${message% }" ]] || fail "Invalid commit message for $patch"
  [[ "$message" != *$'\n'* ]] || fail "Commit message must be one line: $patch"
  [[ -f "$EXTRACTED/patches/$patch" ]] || fail "Patch listed but missing: $patch"
  PATCHES+=("$EXTRACTED/patches/$patch")
  MESSAGES+=("$message")
done < "$EXTRACTED/commits.txt"
((${#PATCHES[@]} > 0)) || fail 'commits.txt contains no patch records'
[[ "$BUNDLE_BASE_COMMIT" =~ ^[0-9a-f]{40}$ ]] || fail 'commits.txt must contain one valid # base-commit: SHA'
[[ "$BUNDLE_BASE_TREE" =~ ^[0-9a-f]{40}$ ]] || fail 'commits.txt must contain one valid # base-tree: SHA'
EXPECTED_PATCHES="$(find "$EXTRACTED/patches" -maxdepth 1 -type f -name '*.patch' | wc -l | tr -d ' ')"
[[ "$EXPECTED_PATCHES" -eq "${#PATCHES[@]}" ]] || fail 'commits.txt and patches/ do not contain the same patch set'

info "Fetching $REMOTE/$BASE_BRANCH"
git fetch "$REMOTE" "refs/heads/$BASE_BRANCH:refs/remotes/$REMOTE/$BASE_BRANCH"
BASE_SHA="$(git rev-parse "refs/remotes/$REMOTE/$BASE_BRANCH")"
BASE_TREE_SHA="$(git rev-parse "$BASE_SHA^{tree}")"
[[ "$BUNDLE_BASE_COMMIT" == "$BASE_SHA" ]] || fail "Bundle base commit mismatch: expected $BUNDLE_BASE_COMMIT, fetched $BASE_SHA"
[[ "$BUNDLE_BASE_TREE" == "$BASE_TREE_SHA" ]] || fail "Bundle base tree mismatch: expected $BUNDLE_BASE_TREE, fetched $BASE_TREE_SHA"
[[ "$(git rev-parse HEAD)" == "$BASE_SHA" ]] || fail "Local $BASE_BRANCH is not at fetched origin/$BASE_BRANCH; fast-forward it manually, then retry"
GIT_COMMON_DIR="$(git rev-parse --git-common-dir)"
[[ "$GIT_COMMON_DIR" = /* ]] || GIT_COMMON_DIR="$ROOT/$GIT_COMMON_DIR"
STATE_DIR="$GIT_COMMON_DIR/harness-prepared-series"
WORKTREE_DIR="$GIT_COMMON_DIR/harness-prepared-worktrees"
mkdir -p "$STATE_DIR" "$WORKTREE_DIR"
STATE_FILE="$STATE_DIR/$BUNDLE_SHA.state"

if ((DRY_RUN)); then
  if [[ -f "$STATE_FILE" ]]; then
    fail 'This exact bundle already has prepared state. Run without --dry-run to publish it, or remove its prepared state/worktree deliberately.'
  fi
  [[ -z "$BRANCH" ]] && BRANCH="integrate/harness-session-$(date +%Y%m%d-%H%M%S)"
  git check-ref-format --branch "$BRANCH" >/dev/null || fail "Invalid branch name: $BRANCH"
  if git ls-remote --exit-code --heads "$REMOTE" "refs/heads/$BRANCH" >/dev/null 2>&1; then fail "Remote branch already exists: $BRANCH"; fi
  if git show-ref --verify --quiet "refs/heads/$BRANCH"; then fail "Local branch already exists: $BRANCH"; fi
  WT="$WORKTREE_DIR/$BUNDLE_SHA"
  [[ ! -e "$WT" ]] || fail "Prepared worktree path already exists: $WT"
  PREPARING_WT="$WT"
  info "Preparing detached worktree at $BASE_SHA"
  git worktree add --detach "$WT" "$BASE_SHA"
  for i in "${!PATCHES[@]}"; do
    patch="${PATCHES[$i]}"
    info "Applying and committing patch $((i+1))/${#PATCHES[@]}: $(basename "$patch")"
    git -C "$WT" apply --check "$patch" || fail "Patch does not apply after its predecessors: $(basename "$patch")"
    git -C "$WT" apply "$patch"
    git -C "$WT" add -A
    git -C "$WT" diff --cached --check || fail "Whitespace validation failed: $(basename "$patch")"
    git -C "$WT" diff --cached --quiet && fail "Patch produced no changes: $(basename "$patch")"
    git -C "$WT" commit -m "${MESSAGES[$i]}"
  done
  FINAL_SHA="$(git -C "$WT" rev-parse HEAD)"
  git -C "$WT" diff --check "$BASE_SHA"..HEAD || fail 'Final diff check failed'
  printf '%s\n%s\n%s\n%s\n%s\n%s\n' "$BASE_SHA" "$BRANCH" "$WT" "$FINAL_SHA" "$REMOTE" "$BASE_BRANCH" > "$STATE_FILE"
  PREPARED_STATE_WRITTEN=1
  info 'Prepared commit chain; nothing was pushed and the main checkout was not changed'
  printf 'Base: %s\nFinal: %s\nBranch: %s\nPrepared worktree: %s\n' "$BASE_SHA" "$FINAL_SHA" "$BRANCH" "$WT"
  printf '\nRun the same command without --dry-run to push these exact commits.\n'
  exit 0
fi

[[ -f "$STATE_FILE" ]] || fail 'No prepared chain exists for this exact archive. Run --dry-run with the same bundle first.'
mapfile -t STATE < "$STATE_FILE"
((${#STATE[@]} == 6)) || fail 'Prepared state is malformed; do not delete it until inspected'
STATE_BASE="${STATE[0]}"; STATE_BRANCH="${STATE[1]}"; WT="${STATE[2]}"; FINAL_SHA="${STATE[3]}"; STATE_REMOTE="${STATE[4]}"; STATE_BASE_BRANCH="${STATE[5]}"
[[ "$STATE_REMOTE" == "$REMOTE" && "$STATE_BASE_BRANCH" == "$BASE_BRANCH" ]] || fail 'Remote/base options differ from the prepared run'
[[ -z "$BRANCH" || "$BRANCH" == "$STATE_BRANCH" ]] || fail 'Requested branch differs from the prepared branch'
[[ "$BASE_SHA" == "$STATE_BASE" ]] || fail "Remote base advanced since preparation ($STATE_BASE -> $BASE_SHA); rebuild the entire chain with --dry-run"
[[ -d "$WT" ]] || fail "Prepared worktree is missing: $WT"
[[ "$(git -C "$WT" rev-parse HEAD)" == "$FINAL_SHA" ]] || fail 'Prepared worktree HEAD changed; refusing to push'
[[ -z "$(git -C "$WT" status --porcelain)" ]] || fail 'Prepared worktree has uncommitted changes; refusing to push'
if git ls-remote --exit-code --heads "$REMOTE" "refs/heads/$STATE_BRANCH" >/dev/null 2>&1; then fail "Remote branch already exists: $STATE_BRANCH"; fi

info "Rechecking $REMOTE/$BASE_BRANCH before publication"
git fetch "$REMOTE" "refs/heads/$BASE_BRANCH:refs/remotes/$REMOTE/$BASE_BRANCH"
LATEST_BASE_SHA="$(git rev-parse "refs/remotes/$REMOTE/$BASE_BRANCH")"
[[ "$LATEST_BASE_SHA" == "$STATE_BASE" ]] || fail "Remote base advanced during publication preflight ($STATE_BASE -> $LATEST_BASE_SHA); rebuild the entire chain"
info "Pushing the already-prepared commit chain to $REMOTE/$STATE_BRANCH"
git -C "$WT" push -u "$REMOTE" "HEAD:refs/heads/$STATE_BRANCH"
info 'Push completed; original checkout remains on the base branch'
git worktree remove "$WT"
rm -f "$STATE_FILE"
printf '\nSuccess. Pushed %d commit(s) to %s/%s. Checkout remains on %s.\n' "${#PATCHES[@]}" "$REMOTE" "$STATE_BRANCH" "$BASE_BRANCH"
