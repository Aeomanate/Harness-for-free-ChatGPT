#!/usr/bin/env bash
set -Eeuo pipefail
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
HERE="$(cd "$(dirname "$0")" && pwd -P)"
TARGET="$TMP/target"
HARNESS="$TMP/harness"
PACKAGE="$TMP/package"
mkdir -p "$PACKAGE"
printf '# Generated package index\n' > "$PACKAGE/INDEX.md"
printf '{"target_revision":"fixture","harness_revision":"fixture"}\n' > "$PACKAGE/manifest.json"

# Target fixture deliberately has no INDEX.md; integration fallback must read every standards/workflows file and nested agent instructions.
mkdir -p "$TARGET/.ai/standards" "$TARGET/.ai/workflows" "$TARGET/.ai/tasks/demo" "$TARGET/src" "$HARNESS/.ai/standards" "$HARNESS/.ai/workflows" "$HARNESS/tools/harness/utilities"
cp "$HERE/record_preflight_receipt.sh" "$HARNESS/tools/harness/utilities/record_preflight_receipt.sh"
printf '# Target README\n' > "$TARGET/README.md"
printf '# Target agent instructions\n' > "$TARGET/AGENTS.md"
printf '# Target standard\n' > "$TARGET/.ai/standards/domain.md"
printf '# Target workflow\n' > "$TARGET/.ai/workflows/build.md"
printf '# Nested agent instructions\n' > "$TARGET/src/CLAUDE.md"
printf '# Harness index\n\n## Mandatory reading before any response or repository action\n\n1. [README](README.md)\n2. [AGENTS](AGENTS.md)\n3. [Assistant operations](.ai/README.md)\n4. [Standards](.ai/standards/README.md)\n5. [Workflows](.ai/workflows/README.md)\n' > "$HARNESS/INDEX.md"
printf '# Harness README\n' > "$HARNESS/README.md"
printf '# Harness agent instructions\n' > "$HARNESS/AGENTS.md"
printf '# Harness assistant operations\n' > "$HARNESS/.ai/README.md"
printf '# Standards\n\n- [Repository standard](repository-standards.md)\n' > "$HARNESS/.ai/standards/README.md"
printf '# Workflows\n\n- [Session workflow](WORKFLOW.md)\n' > "$HARNESS/.ai/workflows/README.md"
printf '# Harness standard\n' > "$HARNESS/.ai/standards/repository-standards.md"
printf '# Harness workflow\n' > "$HARNESS/.ai/workflows/WORKFLOW.md"
for root in "$TARGET" "$HARNESS"; do
  git -C "$root" init -q -b main
  git -C "$root" config user.name "Harness Test"
  git -C "$root" config user.email "harness-test@example.invalid"
  git -C "$root" add .
  git -C "$root" commit -qm "Preflight fixture"
done
printf '# Active task source\n' > "$TARGET/.ai/tasks/demo/README.md"
printf 'Additional required baseline\n' > "$TARGET/additional.md"
printf 'External reference source\n' > "$TMP/external.txt"
git -C "$TARGET" add .ai/tasks/demo/README.md additional.md
git -C "$TARGET" commit -qm "Add task fixture"

OUTPUT="$(python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" --package-root "$PACKAGE" --task-record .ai/tasks/demo/README.md --source extra-baseline=additional.md --external-source external-reference=reference="$TMP/external.txt")"
for expected in 'Generated package index' 'target_revision' 'Target README' 'Target agent instructions' 'Target standard' 'Target workflow' 'Nested agent instructions' 'Harness index' 'Harness README' 'Harness standard' 'Harness workflow' 'Active task source' 'Additional required baseline' 'External reference source'; do
  grep -Fq "$expected" <<< "$OUTPUT" || { echo "source content missing: $expected" >&2; exit 1; }
done
package_index_line="$(grep -n 'Generated package index' <<< "$OUTPUT" | cut -d: -f1)"
package_manifest_line="$(grep -n 'target_revision' <<< "$OUTPUT" | cut -d: -f1)"
target_line="$(grep -n 'Target README' <<< "$OUTPUT" | cut -d: -f1)"
harness_line="$(grep -n 'Harness index' <<< "$OUTPUT" | cut -d: -f1)"
task_line="$(grep -n 'Active task source' <<< "$OUTPUT" | cut -d: -f1)"
(( package_index_line < package_manifest_line && package_manifest_line < target_line && target_line < harness_line && harness_line < task_line )) || { echo "preflight source order is incorrect" >&2; exit 1; }
jq -e '.summary.complete == true and .manifest.invocation_id != null and any(.sources[]; .id == "work-context-index" and .type == "external") and any(.sources[]; .id == "target-active-task" and .status == "opened")' "$TARGET/snapshot/preflight-receipt.json" >/dev/null
jq -e '.summary.complete == true and .manifest.invocation_id != null' "$HARNESS/snapshot/preflight-receipt.json" >/dev/null
if grep -Fq 'External reference source' "$TARGET/snapshot/preflight-receipt.json"; then echo "receipt leaked source contents" >&2; exit 1; fi
printf 'PASS: package-first reading, paired roots, target fallback, nested instructions, task and external inputs\n'

# Installed CI snapshots have no .git metadata; the verified manifest supplies the revision.
SNAPSHOT_TARGET="$TMP/snapshot-target"
cp -a "$TARGET" "$SNAPSHOT_TARGET"
rm -rf "$SNAPSHOT_TARGET/.git" "$SNAPSHOT_TARGET/snapshot"
SNAPSHOT_REVISION="$(git -C "$TARGET" rev-parse HEAD)"
jq -n --arg revision "$SNAPSHOT_REVISION" --arg ref "snapshot-ref" --arg repository "fixture/target" \
  '{schema_version:1,repository:$repository,ref:$ref,commit:$revision,tree:"0000000000000000000000000000000000000000"}' > "$SNAPSHOT_TARGET/_snapshot_manifest.json"
[[ ! -e "$SNAPSHOT_TARGET/.git" ]] || { echo "snapshot fixture unexpectedly contains Git metadata" >&2; exit 1; }
SNAPSHOT_OUTPUT="$(python3 "$HERE/run_preflight.py" --root "$SNAPSHOT_TARGET" --paired-root "$HARNESS" --package-root "$PACKAGE" --task-record .ai/tasks/demo/README.md)"
for expected in 'Generated package index' 'Target README' 'Harness index' 'Active task source'; do
  grep -Fq "$expected" <<< "$SNAPSHOT_OUTPUT" || { echo "snapshot preflight source missing: $expected" >&2; exit 1; }
done
jq -e --arg revision "$SNAPSHOT_REVISION" '.repository.revision == $revision and .repository.branch == "snapshot-ref" and .summary.complete == true' "$SNAPSHOT_TARGET/snapshot/preflight-receipt.json" >/dev/null || { echo "manifest-backed snapshot receipt failed" >&2; exit 1; }
printf 'PASS: installed snapshot preflight uses manifest revision without Git metadata\n'

rm "$TARGET/.ai/workflows/build.md"
if python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" --package-root "$PACKAGE" --source missing-workflow=.ai/workflows/build.md >/dev/null 2>&1; then
  echo "missing mandatory workflow source was accepted" >&2
  exit 1
fi
[[ ! -e "$TARGET/snapshot/preflight-receipt.json" ]] || { echo "stale success receipt survived failed preflight" >&2; exit 1; }
printf 'PASS: missing mandatory source fails closed and invalidates prior receipt\n'

if python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" >/dev/null 2>&1; then
  echo "paired preflight accepted without generated package index/manifest" >&2
  exit 1
fi
printf 'PASS: paired preflight requires the generated work-context package\n'

mkdir -p "$TMP/outside"
printf 'preserve this file\n' > "$TMP/outside/preflight-receipt.json"
rm -rf "$TARGET/snapshot"
ln -s "$TMP/outside" "$TARGET/snapshot"
if python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" --package-root "$PACKAGE" >/dev/null 2>&1; then
  echo "symlinked receipt directory was accepted" >&2
  exit 1
fi
grep -Fq 'preserve this file' "$TMP/outside/preflight-receipt.json" || { echo "external receipt target was modified" >&2; exit 1; }
printf 'PASS: symlinked receipt directory is rejected without touching external files\n'
