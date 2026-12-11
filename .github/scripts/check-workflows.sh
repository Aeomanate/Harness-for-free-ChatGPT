#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
HARNESS_ROOT="${HARNESS_DIR:-$(cd -- "$SCRIPT_DIR/../.." && pwd -P)}"
TARGET_ROOT="${GITHUB_WORKSPACE:-$HARNESS_ROOT}"
fail(){ printf '[workflow-check] ERROR: %s\n' "$*" >&2; exit 2; }
[[ -d "$HARNESS_ROOT" ]] || fail "Harness root missing: $HARNESS_ROOT"
[[ -d "$TARGET_ROOT" ]] || fail "Target root missing: $TARGET_ROOT"
HARNESS_ROOT="$(cd "$HARNESS_ROOT" && pwd -P)" || fail "Cannot resolve Harness root"
TARGET_ROOT="$(cd "$TARGET_ROOT" && pwd -P)" || fail "Cannot resolve target root"
[[ -d "$HARNESS_ROOT/.github/workflows" ]] || fail "Harness workflow directory missing: $HARNESS_ROOT/.github/workflows"
command -v realpath >/dev/null 2>&1 || fail "Required utility missing: realpath"
command -v go >/dev/null 2>&1 || fail 'Go is required to install the pinned actionlint validator'
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
mkdir -p "$TMP/bin"
printf '[workflow-check] install actionlint v1.7.12\n'
GOBIN="$TMP/bin" go install github.com/rhysd/actionlint/cmd/actionlint@v1.7.12
files=()
for root in "$HARNESS_ROOT" "$TARGET_ROOT"; do
  workflow_dir="$root/.github/workflows"
  [[ -d "$workflow_dir" ]] || continue
  [[ ! -L "$root/.github" && ! -L "$workflow_dir" ]] || fail "Workflow directory contains a symlink: $workflow_dir"
  resolved_dir="$(realpath -e -- "$workflow_dir")" || fail "Cannot resolve workflow directory: $workflow_dir"
  [[ "$resolved_dir" == "$root/"* ]] || fail "Workflow directory escapes repository root: $workflow_dir"
  find "$workflow_dir" -type f \( -name '*.yml' -o -name '*.yaml' \) -print0 | LC_ALL=C sort -z > "$TMP/workflows.list" || fail "Cannot enumerate workflows under $workflow_dir"
  find "$workflow_dir" -type l -print -quit > "$TMP/workflow-symlink" || fail "Cannot inspect workflow symlinks under $workflow_dir"
  [[ ! -s "$TMP/workflow-symlink" ]] || fail "Workflow files may not be symlinks: $(cat "$TMP/workflow-symlink")"
  while IFS= read -r -d '' file; do
    duplicate=0
    for existing in "${files[@]}"; do [[ "$existing" == "$file" ]] && duplicate=1 && break; done
    ((duplicate)) || files+=("$file")
  done < "$TMP/workflows.list"
done
example="$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example"
[[ ! -f "$example" ]] || files+=("$example")
(( ${#files[@]} > 0 )) || fail 'No workflow definitions found'
printf '[workflow-check] validate %s workflow definitions\n' "${#files[@]}"
# actionlint v1.7.12 predates GitHub's documented job.workflow_* properties.
# Ignore only these three schema false positives; GitHub evaluates them in reusable workflows.
"$TMP/bin/actionlint" -ignore 'property "workflow_(repository|ref|sha)" is not defined in object type' "${files[@]}"
printf '[workflow-check] PASS\n'
