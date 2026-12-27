#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage:
  create_work_context.sh [--target-dir DIR] [--harness-dir DIR] [--harness-ref main|dev] [--harness-commit SHA] [--output FILE]

Run from a target repository containing the Harness repository as a Git submodule.
The package contains:
  target/   exact committed target-repository snapshot (Git archive; no .git data)
  harness/  exact selected Harness snapshot, identified by its source ref when known
  INDEX.md  authoritative directory map and per-file inventory
  manifest.json  source revisions, hashes and package metadata

The harness submodule must be initialized and registered in .gitmodules.
By default the script fetches origin/main without changing the submodule checkout. Pass --harness-ref main|dev with --harness-commit to identify the exact source ref selected by CI. An explicit commit without a ref is recorded without a branch claim.
USAGE
}

fail() { printf '[work-context] ERROR: %s\n' "$*" >&2; exit 2; }
TARGET_DIR="${HARNESS_WORKSPACE_ROOT:-$(git rev-parse --show-toplevel 2>/dev/null)}" || fail 'Run inside a target Git repository or set HARNESS_WORKSPACE_ROOT'
HARNESS_DIR=".harness"
HARNESS_COMMIT=""
HARNESS_REF=""
OUTPUT=""
while (($#)); do
  case "$1" in
    --target-dir) (($# >= 2)) || fail '--target-dir requires a value'; TARGET_DIR="$2"; shift 2 ;;
    --harness-dir) (($# >= 2)) || fail '--harness-dir requires a value'; HARNESS_DIR="$2"; shift 2 ;;
    --harness-commit) (($# >= 2)) || fail '--harness-commit requires a value'; HARNESS_COMMIT="$2"; shift 2 ;;
    --harness-ref) (($# >= 2)) || fail '--harness-ref requires a value'; HARNESS_REF="$2"; shift 2 ;;
    --output) (($# >= 2)) || fail '--output requires a value'; OUTPUT="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) fail "Unknown argument: $1" ;;
  esac
done

if [[ -n "$HARNESS_REF" && "$HARNESS_REF" != main && "$HARNESS_REF" != dev ]]; then fail '--harness-ref must be main or dev'; fi

for tool in git tar zip unzip jq sha256sum sed; do command -v "$tool" >/dev/null 2>&1 || fail "Required utility missing: $tool"; done
TARGET_DIR="$(cd "$TARGET_DIR" && pwd -P)"
if [[ "$HARNESS_DIR" = /* ]]; then HARNESS_INPUT="$HARNESS_DIR"; else HARNESS_INPUT="$TARGET_DIR/$HARNESS_DIR"; fi
[[ ! -L "$HARNESS_INPUT" ]] || fail 'Harness submodule path must not be a symbolic link'
HARNESS_ABS="$(cd "$HARNESS_INPUT" 2>/dev/null && pwd -P)" || fail "Harness submodule path is missing: $HARNESS_DIR"
TARGET_REMOTE="$(git -C "$TARGET_DIR" remote get-url origin 2>/dev/null)" || fail 'Target repository has no origin remote'
HARNESS_REMOTE="$(git -C "$HARNESS_ABS" remote get-url origin 2>/dev/null)" || fail 'Harness submodule has no origin remote'
[[ -n "$TARGET_REMOTE" && -n "$HARNESS_REMOTE" ]] || fail 'Target and Harness origin remotes must be non-empty'
sanitize_remote() {
  printf '%s' "$1" | sed -E 's#^([[:alpha:]][[:alnum:]+.-]*://)[^/@]+@#\1#; s#^([^/@:]+@)([^/:]+:)#\2#'
}
TARGET_REPOSITORY="$(sanitize_remote "$TARGET_REMOTE")"
HARNESS_REPOSITORY="$(sanitize_remote "$HARNESS_REMOTE")"
case "$HARNESS_ABS/" in "$TARGET_DIR/"*) ;; *) fail 'Harness submodule must be inside the target repository' ;; esac
HARNESS_REL="${HARNESS_ABS#"$TARGET_DIR"/}"
[[ -f "$TARGET_DIR/.gitmodules" ]] || fail 'Target repository has no .gitmodules'
git -C "$TARGET_DIR" ls-files --stage -- "$HARNESS_REL" | grep -q '^160000 ' || fail "Not a registered submodule path: $HARNESS_REL"
git -C "$HARNESS_ABS" rev-parse --show-toplevel >/dev/null 2>&1 || fail 'Harness submodule is not a Git worktree'
git -C "$TARGET_DIR" diff --quiet HEAD -- ":!$HARNESS_REL" || fail 'Target tracked files have unstaged changes; commit or stash them first'
git -C "$TARGET_DIR" diff --cached --quiet HEAD -- ":!$HARNESS_REL" || fail 'Target tracked files have staged changes; commit or stash them first'

TARGET_SHA="$(git -C "$TARGET_DIR" rev-parse HEAD)"
TARGET_GIT_DIR="$(git -C "$TARGET_DIR" rev-parse --absolute-git-dir)"
PINNED_HARNESS_SHA="$(git -C "$TARGET_DIR" ls-tree HEAD -- "$HARNESS_REL" | awk '{print $3}')"
[[ "$PINNED_HARNESS_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'Cannot resolve the recorded harness submodule commit'
if [[ -n "$HARNESS_COMMIT" ]]; then
  [[ "$HARNESS_COMMIT" =~ ^[0-9a-f]{40}$ ]] || fail '--harness-commit must be a full 40-character commit SHA'
  git -C "$HARNESS_ABS" cat-file -e "$HARNESS_COMMIT^{commit}" 2>/dev/null || fail "Harness commit is unavailable locally: $HARNESS_COMMIT"
  HARNESS_SHA="$(git -C "$HARNESS_ABS" rev-parse --verify "$HARNESS_COMMIT^{commit}")"
  [[ "$HARNESS_SHA" == "$HARNESS_COMMIT" ]] || fail 'Resolved Harness commit does not match requested SHA'
  printf '[work-context] use exact Harness commit %s\n' "$HARNESS_SHA"
else
  [[ -n "$HARNESS_REF" ]] || HARNESS_REF="main"
  printf '[work-context] fetch Harness origin/%s\n' "$HARNESS_REF"
  git -C "$HARNESS_ABS" fetch --quiet origin "$HARNESS_REF" || fail "Unable to fetch Harness origin/$HARNESS_REF"
  HARNESS_SHA="$(git -C "$HARNESS_ABS" rev-parse FETCH_HEAD)"
fi
[[ "$HARNESS_SHA" =~ ^[0-9a-f]{40}$ ]] || fail 'Invalid Harness commit'

if [[ -z "$OUTPUT" ]]; then OUTPUT="${TMPDIR:-/tmp}/work-context-${TARGET_SHA:0:12}-${HARNESS_SHA:0:12}.zip"; fi
case "$OUTPUT" in /*) OUTPUT_ABS="$OUTPUT" ;; *) OUTPUT_ABS="$TARGET_DIR/$OUTPUT" ;; esac
OUTPUT_PARENT="$(dirname "$OUTPUT_ABS")"
[[ -d "$OUTPUT_PARENT" ]] || fail "Output parent directory must already exist: $OUTPUT_PARENT"
OUTPUT_PARENT="$(cd "$OUTPUT_PARENT" && pwd -P)"
OUTPUT_NAME="$(basename "$OUTPUT_ABS")"
[[ -n "$OUTPUT_NAME" && "$OUTPUT_NAME" != . && "$OUTPUT_NAME" != .. ]] || fail 'Invalid output filename'
[[ "$OUTPUT_NAME" != *$'\n'* && "$OUTPUT_NAME" != *$'\r'* ]] || fail 'Control character in output filename'
OUTPUT_ABS="$OUTPUT_PARENT/$OUTPUT_NAME"
case "$OUTPUT_ABS/" in "$TARGET_DIR/"*) fail 'Output cannot be inside the target working tree' ;; esac
[[ ! -L "$OUTPUT_ABS" ]] || fail "Output path is a symbolic link: $OUTPUT_ABS"
[[ ! -e "$OUTPUT_ABS" ]] || fail "Output already exists; refusing to overwrite: $OUTPUT_ABS"
case "$OUTPUT_ABS/" in "$TARGET_GIT_DIR/"*) fail 'Output cannot be inside the target Git directory' ;; esac
case "$OUTPUT_ABS/" in "$HARNESS_ABS/"*) fail 'Output cannot be inside the Harness submodule' ;; esac
TMP="$(mktemp -d "$OUTPUT_PARENT/.work-context.XXXXXX")"
cleanup() { rm -rf -- "$TMP"; }
trap cleanup EXIT
mkdir -p "$TMP/package/target" "$TMP/package/harness"
collect_submodules() {
  local repository="$1" revision="$2" output="$3" record meta path mode type sha
  : > "$output"
  while IFS= read -r -d '' record; do
    meta="${record%%$'\t'*}"
    path="${record#*$'\t'}"
    read -r mode type sha <<< "$meta"
    if [[ "$type" == commit && "$mode" == 160000 ]]; then
      [[ "$path" != *$'\n'* && "$path" != *$'\r'* && "$path" != *$'\t'* ]] || fail "Control character in submodule path: $path"
      jq -cn --arg path "$path" --arg commit "$sha" '{path:$path,commit:$commit}' >> "$output"
    fi
  done < <(git -C "$repository" ls-tree -r -z --full-tree "$revision")
}
printf '[work-context] record target and Harness gitlink pins\n'
collect_submodules "$TARGET_DIR" "$TARGET_SHA" "$TMP/target-submodules.jsonl"
collect_submodules "$HARNESS_ABS" "$HARNESS_SHA" "$TMP/harness-submodules.jsonl"

printf '[work-context] archive target commit %s\n' "$TARGET_SHA"
git -C "$TARGET_DIR" archive --format=tar "$TARGET_SHA" | tar -xf - -C "$TMP/package/target"
if [[ -n "$HARNESS_REF" ]]; then
  printf '[work-context] archive Harness %s %s (submodule pin %s)\n' "$HARNESS_REF" "$HARNESS_SHA" "$PINNED_HARNESS_SHA"
else
  printf '[work-context] archive exact Harness commit %s (submodule pin %s)\n' "$HARNESS_SHA" "$PINNED_HARNESS_SHA"
fi
git -C "$HARNESS_ABS" archive --format=tar "$HARNESS_SHA" | tar -xf - -C "$TMP/package/harness"
SYMLINK_PATH="$(find "$TMP/package/target" "$TMP/package/harness" -type l -print -quit)"
[[ -z "$SYMLINK_PATH" ]] || fail "Tracked symlink cannot be represented in the work-context manifest: ${SYMLINK_PATH#"$TMP/package/"}"

: > "$TMP/files.jsonl"
while IFS= read -r -d '' file; do
  rel="${file#"$TMP/package/"}"
  [[ "$rel" != *$'\n'* && "$rel" != *$'\r'* ]] || fail "Unsupported control character in path: $rel"
  size="$(wc -c < "$file" | tr -d ' ')"
  digest="$(sha256sum "$file" | awk '{print $1}')"
  owner="${rel%%/*}"
  jq -cn --arg path "$rel" --arg owner "$owner" --arg sha256 "$digest" --argjson size "$size" '{path:$path,owner:$owner,size_bytes:$size,sha256:$sha256}' >> "$TMP/files.jsonl"
done < <(find "$TMP/package/target" "$TMP/package/harness" -type f -print0 | LC_ALL=C sort -z)

FILE_COUNT="$(wc -l < "$TMP/files.jsonl" | tr -d ' ')"
jq -s --arg target_repo "$TARGET_REPOSITORY" --arg target_commit "$TARGET_SHA" --arg harness_repo "$HARNESS_REPOSITORY" --arg harness_commit "$HARNESS_SHA" --arg harness_branch "$HARNESS_REF" --arg harness_submodule_path "$HARNESS_REL" --arg harness_pinned_commit "$PINNED_HARNESS_SHA" --arg generated_at "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --slurpfile target_submodules "$TMP/target-submodules.jsonl" --slurpfile harness_submodules "$TMP/harness-submodules.jsonl" '{schema_version:1,generated_at_utc:$generated_at,target:{repository:$target_repo,commit:$target_commit,snapshot:"Git archive of committed HEAD; excludes Git internals and submodule contents",submodules:$target_submodules},harness:{repository:$harness_repo,branch:(if $harness_branch=="" then null else $harness_branch end),commit:$harness_commit,submodule_path:$harness_submodule_path,pinned_commit:$harness_pinned_commit,submodules:$harness_submodules},file_count:length,files:.}' "$TMP/files.jsonl" > "$TMP/package/manifest.json"

{
  printf '# Work Context Package Index\n\n'
  printf 'This index is authoritative. Do not infer ownership or instructions from filenames alone.\n\n'
  printf '## Package roots\n\n'
  printf '| Root | Ownership | Purpose |\n|---|---|---|\n'
  printf '| `target/` | Target repository | Exact committed target snapshot at `%s`. |\n' "$TARGET_SHA"
  if [[ -n "$HARNESS_REF" ]]; then
    printf '| `harness/` | Shared Harness | Snapshot of Harness `%s` at `%s`; not the pinned submodule checkout. |\n' "$HARNESS_REF" "$HARNESS_SHA"
  else
    printf '| `harness/` | Shared Harness | Exact selected Harness commit `%s`; source ref not supplied. |\n' "$HARNESS_SHA"
  fi
  printf '| `manifest.json` | Generated metadata | Exact source revisions and per-file SHA-256/size records. |\n'
  printf '| `INDEX.md` | Generated navigation | This ownership map and complete file listing. |\n\n'
  printf '## Reading order\n\n'
  printf '1. Read this package index and `manifest.json`; verify the target commit, selected Harness commit and pinned gitlink against the intended task/CI event.\n2. Read both root `INDEX.md` files (`harness/INDEX.md` and target `INDEX.md`, when present) and both root `AGENTS.md` entrypoints (when present) as one paired preflight. This puts consumer agent instructions beside Harness entrypoints before task-specific work; do not treat either instruction tree as optional.\n3. Resolve consumer submodule paths in this package: target `.harness/...` links refer to the sibling `harness/...` root. `target/.harness/` is intentionally excluded; the selected Harness snapshot is stored once under `harness/`.\n4. Follow the complete Harness root-index order: read `harness/README.md`, `harness/AGENTS.md`, the assistant-operations and standards/workflow indexes, every listed standard and every listed workflow.\n5. Read the canonical Harness consumer [integration guide](harness/tools/harness/integration/README.md). It is mandatory for every consumer work-context task and defines instruction authority, conflict handling, consumer ownership and package path mapping.\n6. Follow the target `INDEX.md` mandatory reading order in full, including its README, specifications, standards, workflows and task conventions. Always inspect root and nested `AGENTS.md`, `CLAUDE.md`, editor/agent and tool-specific instruction files in the target; load each before acting in its documented scope. If target `INDEX.md` is absent, read every file under target `.ai/standards/` and `.ai/workflows/`. Do not assume the root entrypoint is the entire instruction set.\n7. Only after both mandatory instruction sets and the integration guide are loaded, read target status, active task records and project documentation relevant to the current task.\n\n'
  printf '## Instruction authority\n\nFollow `harness/tools/harness/integration/README.md` for the mandatory authority and conflict-resolution rules. This generated index points to that canonical owner and does not restate or override those rules.\n\n'
  printf '## Complete file index\n\n'
  printf '| Owner | Path | Size (bytes) | SHA-256 |\n|---|---|---:|---|\n'
  jq -s -r '.[] | "| \(.owner) | `\(.path)` | \(.size_bytes) | `\(.sha256)` |"' "$TMP/files.jsonl"
  printf '\nFiles: **%s**. Git metadata and submodule contents are excluded; direct gitlink pins are recorded in `manifest.json`. The selected Harness snapshot is packaged separately under `harness/`.\n' "$FILE_COUNT"
} > "$TMP/package/INDEX.md"

printf '[work-context] create staged archive\n'
(cd "$TMP/package" && zip -qr "$TMP/work-context.zip" target harness manifest.json INDEX.md)
unzip -tq "$TMP/work-context.zip" >/dev/null || fail 'ZIP integrity check failed'
printf '[work-context] publish without overwriting %s\n' "$OUTPUT_ABS"
ln "$TMP/work-context.zip" "$OUTPUT_ABS" || fail "Unable to publish output; destination may already exist: $OUTPUT_ABS"
rm "$TMP/work-context.zip"
printf '[work-context] OK files=%s target=%s harness=%s pinned=%s bytes=%s\n' "$FILE_COUNT" "$TARGET_SHA" "$HARNESS_SHA" "$PINNED_HARNESS_SHA" "$(wc -c < "$OUTPUT_ABS" | tr -d ' ')"
printf '[work-context] archive=%s\n' "$OUTPUT_ABS"
