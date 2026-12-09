#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
HARNESS_ROOT="${HARNESS_DIR:-$(cd -- "$SCRIPT_DIR/../.." && pwd -P)}"
TARGET_ROOT="${GITHUB_WORKSPACE:-$HARNESS_ROOT}"
fail(){ printf '[workflow-check] ERROR: %s\n' "$*" >&2; exit 2; }
[[ -d "$HARNESS_ROOT/.github/workflows" ]] || fail "Harness workflow directory missing: $HARNESS_ROOT/.github/workflows"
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
  find "$workflow_dir" -type f \( -name '*.yml' -o -name '*.yaml' \) -print0 > "$TMP/workflows.list" || fail "Cannot enumerate workflows under $workflow_dir"
  while IFS= read -r -d '' file; do
    duplicate=0
    for existing in "${files[@]}"; do [[ "$existing" == "$file" ]] && duplicate=1 && break; done
    ((duplicate)) || files+=("$file")
  done < "$TMP/workflows.list"
done
example="$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example"
[[ ! -f "$example" ]] || files+=("$example")
(("${#files[@]} > 0")) || fail 'No workflow definitions found'
printf '[workflow-check] validate %s workflow definitions\n' "${#files[@]}"
"$TMP/bin/actionlint" "${files[@]}"
printf '[workflow-check] PASS\n'
