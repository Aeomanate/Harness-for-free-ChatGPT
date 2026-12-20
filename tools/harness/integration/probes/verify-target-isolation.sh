#!/usr/bin/env bash
set -Eeuo pipefail

fail(){ printf '[consumer-isolation] ERROR: %s\n' "$*" >&2; exit 2; }
info(){ printf '[consumer-isolation] %s\n' "$*"; }

: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE is required}"
: "${RUNNER_TEMP:?RUNNER_TEMP is required}"
HARNESS_DIR="${HARNESS_DIR:-.harness}"

[[ "$HARNESS_DIR" != /* && "$HARNESS_DIR" != *\\* && "$HARNESS_DIR" != *$'\n'* && "$HARNESS_DIR" != *$'\r'* ]] || fail 'HARNESS_DIR must be a safe target-relative path'
IFS='/' read -r -a parts <<< "$HARNESS_DIR"
for part in "${parts[@]}"; do
  [[ -n "$part" && "$part" != . && "$part" != .. ]] || fail 'HARNESS_DIR contains an unsafe path segment'
done

for name in GITHUB_TOKEN GH_TOKEN ACTIONS_RUNTIME_TOKEN ACTIONS_RUNTIME_URL ACTIONS_RESULTS_URL ACTIONS_ID_TOKEN_REQUEST_URL ACTIONS_ID_TOKEN_REQUEST_TOKEN GITHUB_ENV GITHUB_OUTPUT GITHUB_PATH GITHUB_STATE; do
  value="$(printenv "$name" 2>/dev/null || true)"
  [[ -z "$value" ]] || fail "$name must be empty or unset for target-controlled commands"
  info "$name is empty"
done

snapshot_report="$GITHUB_WORKSPACE/$HARNESS_DIR/snapshot/repetition-report.md"
[[ ! -e "$snapshot_report" && ! -L "$snapshot_report" ]] || fail 'Harness snapshot repetition report remains accessible in the target workspace'

evidence_dir="$RUNNER_TEMP/harness-ci"
[[ ! -e "$evidence_dir" && ! -L "$evidence_dir" ]] || fail 'Private Harness evidence workspace remains accessible to target commands'

for command_dir in "$RUNNER_TEMP/_runner_file_commands" /github/file_commands /home/runner/work/_temp/_runner_file_commands; do
  [[ ! -e "$command_dir" && ! -L "$command_dir" ]] || fail "Runner command-file directory remains accessible: $command_dir"
done

info 'PASS: isolated target container has no write-capable credentials, mutable Harness evidence or host runner command files'
