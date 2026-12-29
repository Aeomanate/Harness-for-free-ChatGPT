#!/usr/bin/env bash
set -Eeuo pipefail
TMP="$(mktemp -d)"; trap 'rm -rf -- "$TMP"' EXIT
HERE="$(cd "$(dirname "$0")" && pwd -P)"
TARGET="$TMP/target"; HARNESS="$TMP/harness"
for root in "$TARGET" "$HARNESS"; do
 mkdir -p "$root/.ai/standards" "$root/.ai/workflows" "$root/tools/harness/utilities"
 cp "$HERE/run_preflight.py" "$root/tools/harness/utilities/run_preflight.py"
 cp "$HERE/record_preflight_receipt.sh" "$root/tools/harness/utilities/record_preflight_receipt.sh"
 printf '# Index\n\n## Mandatory reading before any response or repository action\n\n1. [README](README.md)\n2. [AGENTS](AGENTS.md)\n3. [Assistant operations](.ai/README.md)\n4. [Standards](.ai/standards/README.md)\n5. [Workflows](.ai/workflows/README.md)\n' > "$root/INDEX.md"
 printf '# Root README %s\n' "$(basename "$root")" > "$root/README.md"
 printf '# Agent instructions %s\n' "$(basename "$root")" > "$root/AGENTS.md"
 printf '# Assistant operations %s\n' "$(basename "$root")" > "$root/.ai/README.md"
 printf '# Standards\n\n- [Repository standard](repository-standards.md)\n' > "$root/.ai/standards/README.md"
 printf '# Workflows\n\n- [Session workflow](WORKFLOW.md)\n' > "$root/.ai/workflows/README.md"
 printf '# Standard %s\n' "$(basename "$root")" > "$root/.ai/standards/repository-standards.md"
 printf '# Workflow %s\n' "$(basename "$root")" > "$root/.ai/workflows/WORKFLOW.md"
 git -C "$root" init -q -b main; git -C "$root" config user.name "Harness Test"; git -C "$root" config user.email "harness-test@example.invalid"
 git -C "$root" add .; git -C "$root" commit -qm "Preflight fixture"
done
mkdir -p "$TARGET/.ai/tasks/demo"
printf '# Active task source\n' > "$TARGET/.ai/tasks/demo/README.md"
printf 'Additional required baseline\n' > "$TARGET/additional.md"
printf 'External reference source\n' > "$TMP/external.txt"
git -C "$TARGET" add .ai/tasks/demo/README.md additional.md; git -C "$TARGET" commit -qm "Add task fixture"
OUTPUT="$(python3 "$HERE/run_preflight.py" --root "$TARGET" --paired-root "$HARNESS" --task-record .ai/tasks/demo/README.md --source extra-baseline=additional.md --external-source external-reference=reference="$TMP/external.txt")"
for expected in 'Root README target' 'Standard target' 'Workflow target' 'Active task source' 'Additional required baseline' 'External reference source' 'Root README harness' 'Standard harness' 'Workflow harness'; do
 grep -Fq "$expected" <<< "$OUTPUT" || { echo "source content missing: $expected" >&2; exit 1; }
done
jq -e '.summary.complete == true and .manifest.invocation_id != null and any(.sources[]; .id == "external-reference" and .type == "external") and any(.sources[]; .id == "target-active-task" and .status == "opened")' "$TARGET/snapshot/preflight-receipt.json" >/dev/null
jq -e '.summary.complete == true and .manifest.invocation_id != null' "$HARNESS/snapshot/preflight-receipt.json" >/dev/null
if grep -Fq 'External reference source' "$TARGET/snapshot/preflight-receipt.json"; then echo "receipt leaked source contents" >&2; exit 1; fi
printf 'PASS: paired indexed sources, task inputs, external sources and metadata-only receipts\n'
rm "$TARGET/.ai/workflows/WORKFLOW.md"
if python3 "$HERE/run_preflight.py" --root "$TARGET" --task-record .ai/tasks/demo/README.md >/dev/null 2>&1; then echo "missing mandatory workflow source was accepted" >&2; exit 1; fi
[[ ! -e "$TARGET/snapshot/preflight-receipt.json" ]] || { echo "stale success receipt survived failed preflight" >&2; exit 1; }
printf 'PASS: missing mandatory source fails closed and invalidates prior receipt\n'
