#!/usr/bin/env bash
set -Eeuo pipefail
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
HERE="$(cd "$(dirname "$0")" && pwd -P)"
ROOT="$(cd "$HERE/../../.." && pwd -P)"
for pattern in '/snapshot/' '__pycache__/' '*.py[cod]'; do
  if ! grep -Fqx "$pattern" "$ROOT/.gitignore"; then
    echo "Harness .gitignore is missing required entry: $pattern" >&2
    exit 1
  fi
done
TARGET="$TMP/target"
HARNESS="$TMP/harness"
PACKAGE="$TMP/package"
mkdir -p "$PACKAGE"
printf '# Generated package index\n' > "$PACKAGE/INDEX.md"
printf '{"target_revision":"fixture","harness_revision":"fixture"}\n' > "$PACKAGE/manifest.json"

# Target fixture deliberately has no INDEX.md; integration fallback must read every standards/workflows file and nested agent instructions.
mkdir -p "$TARGET/.ai/standards" "$TARGET/.ai/workflows" "$TARGET/.ai/tasks/demo" "$TARGET/src" "$HARNESS/.ai/standards" "$HARNESS/.ai/workflows" "$HARNESS/tools/harness/utilities" "$HARNESS/tools/harness/integration"
cp "$ROOT/.gitignore" "$TARGET/.gitignore"
cp "$ROOT/.gitignore" "$HARNESS/.gitignore"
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
git -C "$TARGET" check-ignore -q snapshot/preflight-receipt.json
git -C "$HARNESS" check-ignore -q snapshot/preflight-receipt.json

# Consumer package mode must resolve .harness links through the paired root.
cat > "$TARGET/INDEX.md" <<'EOF'
# Target index

## Mandatory reading order

1. [Harness index](.harness/INDEX.md)
2. [Harness integration guide](.harness/tools/harness/integration/README.md)
3. [Target README](README.md)
4. [Target agent instructions](AGENTS.md)
5. [Target standards](.ai/standards/README.md)
6. [Target workflows](.ai/workflows/README.md)
EOF
cat > "$TARGET/.ai/standards/README.md" <<'EOF'
# Target standards

- [Domain standard](domain.md)
EOF
cat > "$TARGET/.ai/workflows/README.md" <<'EOF'
# Target workflows

- [Build workflow](build.md)
EOF
cat > "$HARNESS/tools/harness/integration/README.md" <<'EOF'
# Harness integration guide

Consumer integration contract fixture.
EOF
git -C "$TARGET" add INDEX.md .ai/standards/README.md .ai/workflows/README.md
git -C "$TARGET" commit -qm 'Add linked consumer index fixture'
git -C "$HARNESS" add tools/harness/integration/README.md
git -C "$HARNESS" commit -qm 'Add Harness integration guide fixture'
INDEXED_OUTPUT="$(python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" --package-root "$PACKAGE" --task-record .ai/tasks/demo/README.md)"
printf '%s\n' "$INDEXED_OUTPUT" | grep -q 'target/.harness/INDEX.md'
printf '%s\n' "$INDEXED_OUTPUT" | grep -q 'target/.harness/tools/harness/integration/README.md'
jq -e 'any(.sources[]; .label == ".harness/INDEX.md" and .type == "external") and any(.sources[]; .label == ".harness/tools/harness/integration/README.md" and .type == "external")' "$TARGET/snapshot/preflight-receipt.json" >/dev/null
git -C "$TARGET" check-ignore -q snapshot/preflight-receipt.json
git -C "$HARNESS" check-ignore -q snapshot/preflight-receipt.json
printf 'PASS: consumer .harness links resolve through the paired Harness root\n'
if python3 "$HERE/run_preflight.py" --root "$TARGET" --package-root "$PACKAGE" --task-record .ai/tasks/demo/README.md >/dev/null 2>&1; then
  echo "preflight accepted .harness links without a paired root" >&2
  exit 1
fi
MAPPED_SOURCE="$HARNESS/tools/harness/integration/README.md"
mv "$MAPPED_SOURCE" "$MAPPED_SOURCE.missing"
if python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" --package-root "$PACKAGE" --task-record .ai/tasks/demo/README.md >/dev/null 2>&1; then
  echo "preflight accepted a missing mapped Harness source" >&2
  exit 1
fi
mv "$MAPPED_SOURCE.missing" "$MAPPED_SOURCE"
printf 'PASS: missing paired roots and mapped Harness sources fail closed\n'
python3 - "$HERE/run_preflight.py" "$TARGET" <<'PYTEST'
import contextlib
import io
import pathlib
import runpy
import sys

namespace = runpy.run_path(sys.argv[1])
with contextlib.redirect_stderr(io.StringIO()):
    try:
        namespace["safe_file"](pathlib.Path(sys.argv[2]), "../outside.md")
    except SystemExit:
        pass
    else:
        raise SystemExit("preflight accepted a path-traversal component")
PYTEST
printf 'PASS: unsafe mapped paths fail closed\n'

# Installed paired CI snapshots have no .git metadata; each verified manifest supplies its revision.
SNAPSHOT_TARGET="$TMP/snapshot-target"
SNAPSHOT_HARNESS="$TMP/snapshot-harness"
cp -a "$TARGET" "$SNAPSHOT_TARGET"
cp -a "$HARNESS" "$SNAPSHOT_HARNESS"
rm -rf "$SNAPSHOT_TARGET/.git" "$SNAPSHOT_TARGET/snapshot" "$SNAPSHOT_HARNESS/.git" "$SNAPSHOT_HARNESS/snapshot"
SNAPSHOT_TARGET_REVISION="$(git -C "$TARGET" rev-parse HEAD)"
SNAPSHOT_HARNESS_REVISION="$(git -C "$HARNESS" rev-parse HEAD)"
jq -n --arg revision "$SNAPSHOT_TARGET_REVISION" --arg ref "snapshot-target-ref" --arg repository "fixture/target" \
  '{schema_version:1,repository:$repository,ref:$ref,commit:$revision,tree:"0000000000000000000000000000000000000000"}' > "$SNAPSHOT_TARGET/_snapshot_manifest.json"
jq -n --arg revision "$SNAPSHOT_HARNESS_REVISION" --arg ref "snapshot-harness-ref" --arg repository "fixture/harness" \
  '{schema_version:1,repository:$repository,ref:$ref,commit:$revision,tree:"0000000000000000000000000000000000000000"}' > "$SNAPSHOT_HARNESS/_snapshot_manifest.json"
[[ ! -e "$SNAPSHOT_TARGET/.git" && ! -e "$SNAPSHOT_HARNESS/.git" ]] || { echo "snapshot fixture unexpectedly contains Git metadata" >&2; exit 1; }
SNAPSHOT_OUTPUT="$(python3 "$HERE/run_preflight.py" --root "$SNAPSHOT_TARGET" --paired-root "$SNAPSHOT_HARNESS" --package-root "$PACKAGE" --task-record .ai/tasks/demo/README.md)"
for expected in 'Generated package index' 'Target README' 'target/.harness/INDEX.md' 'Harness index' 'Active task source'; do
  grep -Fq "$expected" <<< "$SNAPSHOT_OUTPUT" || { echo "snapshot preflight source missing: $expected" >&2; exit 1; }
done
jq -e --arg revision "$SNAPSHOT_TARGET_REVISION" '.repository.revision == $revision and .repository.branch == "snapshot-target-ref" and .summary.complete == true' "$SNAPSHOT_TARGET/snapshot/preflight-receipt.json" >/dev/null || { echo "target snapshot receipt failed" >&2; exit 1; }
jq -e --arg revision "$SNAPSHOT_HARNESS_REVISION" '.repository.revision == $revision and .repository.branch == "snapshot-harness-ref" and .summary.complete == true' "$SNAPSHOT_HARNESS/snapshot/preflight-receipt.json" >/dev/null || { echo "Harness snapshot receipt failed" >&2; exit 1; }
printf 'PASS: paired installed snapshots use both manifest revisions without Git metadata\n'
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
