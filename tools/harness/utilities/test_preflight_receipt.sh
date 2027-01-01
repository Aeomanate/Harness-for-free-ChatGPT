#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(mktemp -d)"
trap 'rm -rf -- "$ROOT"' EXIT
REPO="$ROOT/repo"
OUTSIDE="$ROOT/outside"
mkdir -p "$REPO/tools/harness/utilities" "$OUTSIDE"
SCRIPT="$(cd "$(dirname "$0")" && pwd -P)/record_preflight_receipt.sh"
cp "$SCRIPT" "$REPO/tools/harness/utilities/record_preflight_receipt.sh"
git -C "$REPO" init -q -b main
git -C "$REPO" config user.name "Harness Test"
git -C "$REPO" config user.email "harness-test@example.invalid"
printf 'required baseline\n' > "$REPO/INDEX.md"
printf 'external reference\n' > "$OUTSIDE/reference.txt"
git -C "$REPO" add INDEX.md
git -C "$REPO" commit -qm "Receipt fixture"
REVISION="$(git -C "$REPO" rev-parse HEAD)"
INDEX_HASH="$(sha256sum "$REPO/INDEX.md" | awk '{print $1}')"
EXTERNAL_HASH="$(sha256sum "$OUTSIDE/reference.txt" | awk '{print $1}')"

jq -n --arg revision "$REVISION" --arg index_hash "$INDEX_HASH" --arg external_path "$OUTSIDE/reference.txt" --arg external_hash "$EXTERNAL_HASH" \
  '{schema_version:1,revision:$revision,sources:[{id:"root-index",path:"INDEX.md",required:true,read_status:"opened",expected_sha256:$index_hash},{id:"external-reference",external_path:$external_path,label:"user reference",required:true,read_status:"opened",expected_sha256:$external_hash},{id:"optional-source",path:"optional.txt",required:false,read_status:"opened",expected_sha256:("0"*64)}]}' > "$REPO/manifest.json"
(cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest manifest.json --output snapshot/receipt.json)
jq -e '.summary.complete == true and .summary.required_count == 2 and .summary.required_opened_count == 2 and .sources[1].type == "external" and .sources[2].status == "missing"' "$REPO/snapshot/receipt.json" >/dev/null || { echo "complete/optional receipt failed" >&2; exit 1; }
printf 'PASS: complete receipt and optional missing source\n'

WRONG_HASH="$(printf 'wrong' | sha256sum | awk '{print $1}')"
jq --arg hash "$WRONG_HASH" '.sources[0].expected_sha256=$hash' "$REPO/manifest.json" > "$REPO/stale.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest stale.json --output snapshot/stale.json >/dev/null 2>&1); then echo "stale source was accepted" >&2; exit 1; fi
jq -e '.summary.complete == false and .sources[0].status == "stale"' "$REPO/snapshot/stale.json" >/dev/null || { echo "stale source status missing" >&2; exit 1; }
printf 'PASS: stale source rejected\n'

jq '.sources[0].read_status="not_opened"' "$REPO/manifest.json" > "$REPO/partial.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest partial.json --output snapshot/partial.json >/dev/null 2>&1); then echo "partial source set was accepted" >&2; exit 1; fi
jq -e '.summary.complete == false and .sources[0].status == "not_opened"' "$REPO/snapshot/partial.json" >/dev/null || { echo "partial source status missing" >&2; exit 1; }
printf 'PASS: partial source set rejected\n'

jq '.sources[0].path="missing.txt"' "$REPO/manifest.json" > "$REPO/missing.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest missing.json --output snapshot/missing.json >/dev/null 2>&1); then echo "missing required source was accepted" >&2; exit 1; fi
jq -e '.summary.complete == false and .sources[0].status == "missing"' "$REPO/snapshot/missing.json" >/dev/null || { echo "missing source status missing" >&2; exit 1; }
printf 'PASS: missing required source rejected\n'

jq '.revision="0000000000000000000000000000000000000000"' "$REPO/manifest.json" > "$REPO/stale-revision.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest stale-revision.json --output snapshot/stale-revision.json >/dev/null 2>&1); then echo "stale repository revision was accepted" >&2; exit 1; fi
jq -e '.summary.complete == false and .manifest.revision_status == "stale"' "$REPO/snapshot/stale-revision.json" >/dev/null || { echo "stale revision status missing" >&2; exit 1; }
printf 'PASS: stale repository revision rejected\n'

ln -s "$OUTSIDE" "$REPO/escape"
jq '.sources[0].path="escape/reference.txt"' "$REPO/manifest.json" > "$REPO/escape.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest escape.json --output snapshot/escape.json >/dev/null 2>&1); then echo "symlink escape source was accepted" >&2; exit 1; fi
jq -e '.summary.complete == false and .sources[0].status == "inaccessible"' "$REPO/snapshot/escape.json" >/dev/null || { echo "symlink escape status missing" >&2; exit 1; }
printf 'PASS: symlink escape rejected\n'

if grep -Fq "required baseline" "$REPO/snapshot/receipt.json"; then echo "receipt leaked source contents" >&2; exit 1; fi
printf 'PASS: receipt contains source metadata only\n'


# A Harness utility invoked from a nested submodule must validate target-repository paths.
TARGET="$ROOT/target"
SUBMODULE="$TARGET/.harness"
mkdir -p "$SUBMODULE/tools/harness/utilities"
git -C "$TARGET" init -q -b main
git -C "$TARGET" config user.name "Harness Test"
git -C "$TARGET" config user.email "harness-test@example.invalid"
printf 'target repository baseline\\n' > "$TARGET/README.md"
git -C "$TARGET" add README.md
git -C "$TARGET" commit -qm "Target fixture"
git -C "$SUBMODULE" init -q -b main
git -C "$SUBMODULE" config user.name "Harness Test"
git -C "$SUBMODULE" config user.email "harness-test@example.invalid"
cp "$REPO/tools/harness/utilities/record_preflight_receipt.sh" "$SUBMODULE/tools/harness/utilities/record_preflight_receipt.sh"
git -C "$SUBMODULE" add tools
git -C "$SUBMODULE" commit -qm "Harness submodule fixture"
TARGET_REVISION="$(git -C "$TARGET" rev-parse HEAD)"
TARGET_HASH="$(sha256sum "$TARGET/README.md" | awk '{print $1}')"
jq -n --arg revision "$TARGET_REVISION" --arg hash "$TARGET_HASH" '{schema_version:1,revision:$revision,sources:[{id:"target-readme",path:"README.md",required:true,read_status:"opened",expected_sha256:$hash}]}' > "$TARGET/manifest.json"
HARNESS_WORKSPACE_ROOT="$TARGET" bash "$SUBMODULE/tools/harness/utilities/record_preflight_receipt.sh" --manifest "$TARGET/manifest.json" --output snapshot/target-receipt.json
jq -e --arg revision "$TARGET_REVISION" '.repository.name == "target" and .repository.revision == $revision and .summary.complete == true and .sources[0].path == "README.md"' "$TARGET/snapshot/target-receipt.json" >/dev/null || { echo "target workspace receipt failed" >&2; exit 1; }
printf 'PASS: nested Harness utility uses the target workspace root\\n'

# Reject dot-dot components even when the normalized path remains inside the repository.
mkdir -p "$REPO/sub"
jq '.sources[0].path="sub/../INDEX.md"' "$REPO/manifest.json" > "$REPO/traversal.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest traversal.json --output snapshot/traversal.json >/dev/null 2>&1); then echo "dot-dot source path was accepted" >&2; exit 1; fi
printf 'PASS: dot-dot path components rejected before resolution\\n'

jq '.sources[1].id="root-index"' "$REPO/manifest.json" > "$REPO/duplicate.json"
if (cd "$REPO" && HARNESS_WORKSPACE_ROOT="$REPO" bash tools/harness/utilities/record_preflight_receipt.sh --manifest duplicate.json --output snapshot/duplicate.json >/dev/null 2>&1); then echo "duplicate source identifier was accepted" >&2; exit 1; fi
printf 'PASS: duplicate source identifiers rejected\\n'


# Installed CI snapshots have no Git metadata; receipt revision and branch come from the verified snapshot manifest.
SNAPSHOT_REPO="$ROOT/snapshot-repo"
cp -a "$REPO" "$SNAPSHOT_REPO"
rm -rf "$SNAPSHOT_REPO/.git" "$SNAPSHOT_REPO/snapshot"
jq -n --arg revision "$REVISION" --arg ref "snapshot-ref" --arg repository "fixture/repo" \
  '{schema_version:1,repository:$repository,ref:$ref,commit:$revision,tree:"0000000000000000000000000000000000000000"}' > "$SNAPSHOT_REPO/_snapshot_manifest.json"
HARNESS_WORKSPACE_ROOT="$SNAPSHOT_REPO" bash "$SNAPSHOT_REPO/tools/harness/utilities/record_preflight_receipt.sh" --manifest "$SNAPSHOT_REPO/manifest.json" --output snapshot/snapshot-mode.json
jq -e --arg revision "$REVISION" '.repository.revision == $revision and .repository.branch == "snapshot-ref" and .summary.complete == true' "$SNAPSHOT_REPO/snapshot/snapshot-mode.json" >/dev/null || { echo "manifest-backed receipt failed without Git metadata" >&2; exit 1; }
printf 'PASS: receipt revision and branch resolve from installed snapshot manifest\n'
