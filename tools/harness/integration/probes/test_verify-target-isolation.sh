#!/usr/bin/env bash
set -Eeuo pipefail

SCRIPT="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)/verify-target-isolation.sh}"
ROOT="$(mktemp -d)"
cleanup(){ rm -rf -- "$ROOT"; }
trap cleanup EXIT
TARGET="$ROOT/target"
RUNNER="$ROOT/runner"
mkdir -p "$TARGET/.harness/snapshot" "$RUNNER"

run_probe(){
  env -i PATH="$PATH" GITHUB_WORKSPACE="$TARGET" RUNNER_TEMP="$RUNNER" HARNESS_DIR=.harness \
    GITHUB_TOKEN= GH_TOKEN= ACTIONS_RUNTIME_TOKEN= ACTIONS_RUNTIME_URL= ACTIONS_RESULTS_URL= \
    ACTIONS_ID_TOKEN_REQUEST_URL= ACTIONS_ID_TOKEN_REQUEST_TOKEN= GITHUB_ENV= GITHUB_OUTPUT= GITHUB_PATH= GITHUB_STATE= GITHUB_STEP_SUMMARY= \
    "$@" bash "$SCRIPT"
}

run_probe > "$ROOT/pass.log" 2>&1
grep -Fq 'PASS: isolated target container has no write-capable credentials, mutable Harness evidence or host runner command files' "$ROOT/pass.log" || { cat "$ROOT/pass.log" >&2; exit 1; }
printf '[consumer-isolation-test] PASS: clean target environment accepted\n'
CUSTOM_HARNESS=shared/harness
mkdir -p "$TARGET/$CUSTOM_HARNESS/snapshot"
env -i PATH="$PATH" GITHUB_WORKSPACE="$TARGET" RUNNER_TEMP="$RUNNER" HARNESS_DIR="$CUSTOM_HARNESS" \
  GITHUB_TOKEN= GH_TOKEN= ACTIONS_RUNTIME_TOKEN= ACTIONS_RUNTIME_URL= ACTIONS_RESULTS_URL= \
  ACTIONS_ID_TOKEN_REQUEST_URL= ACTIONS_ID_TOKEN_REQUEST_TOKEN= GITHUB_ENV= GITHUB_OUTPUT= GITHUB_PATH= GITHUB_STATE= GITHUB_STEP_SUMMARY= \
  bash "$SCRIPT" > "$ROOT/custom.log" 2>&1
grep -Fq 'PASS: isolated target container has no write-capable credentials, mutable Harness evidence or host runner command files' "$ROOT/custom.log" || { cat "$ROOT/custom.log" >&2; exit 1; }
printf '[consumer-isolation-test] PASS: configured Harness path accepted\n'


for name in GITHUB_TOKEN GH_TOKEN ACTIONS_RUNTIME_TOKEN ACTIONS_RUNTIME_URL ACTIONS_RESULTS_URL ACTIONS_ID_TOKEN_REQUEST_URL ACTIONS_ID_TOKEN_REQUEST_TOKEN GITHUB_ENV GITHUB_OUTPUT GITHUB_PATH GITHUB_STATE GITHUB_STEP_SUMMARY; do
  if run_probe "$name=probe-value" > "$ROOT/fail.log" 2>&1; then
    printf '[consumer-isolation-test] ERROR: %s was not rejected\n' "$name" >&2
    exit 1
  fi
  grep -Fq "$name must be empty or unset" "$ROOT/fail.log" || { cat "$ROOT/fail.log" >&2; exit 1; }
  if grep -Fq 'probe-value' "$ROOT/fail.log"; then printf '[consumer-isolation-test] ERROR: probe value leaked into diagnostics\n' >&2; exit 1; fi
  printf '[consumer-isolation-test] PASS: %s rejected without printing its value\n' "$name"
done

touch "$TARGET/.harness/snapshot/repetition-report.md"
if run_probe > "$ROOT/report.log" 2>&1; then printf '[consumer-isolation-test] ERROR: exposed snapshot report was not rejected\n' >&2; exit 1; fi
grep -Fq 'snapshot repetition report remains accessible' "$ROOT/report.log" || { cat "$ROOT/report.log" >&2; exit 1; }
rm "$TARGET/.harness/snapshot/repetition-report.md"
printf '[consumer-isolation-test] PASS: exposed snapshot report rejected\n'

mkdir -p "$RUNNER/harness-ci"
if run_probe > "$ROOT/evidence.log" 2>&1; then printf '[consumer-isolation-test] ERROR: exposed evidence workspace was not rejected\n' >&2; exit 1; fi
grep -Fq 'Private Harness evidence workspace remains accessible' "$ROOT/evidence.log" || { cat "$ROOT/evidence.log" >&2; exit 1; }
printf '[consumer-isolation-test] PASS: exposed private evidence workspace rejected\n'
rm -rf -- "$RUNNER/harness-ci"

mkdir -p "$RUNNER/_runner_file_commands"
touch "$RUNNER/_runner_file_commands/set_env_fixture"
if run_probe > "$ROOT/commands.log" 2>&1; then printf '[consumer-isolation-test] ERROR: exposed runner command-file directory was not rejected\n' >&2; exit 1; fi
grep -Fq 'Runner command-file directory remains accessible' "$ROOT/commands.log" || { cat "$ROOT/commands.log" >&2; exit 1; }
printf '[consumer-isolation-test] PASS: exposed runner command-file directory rejected\n'

if command -v docker >/dev/null 2>&1; then
  HARNESS_ROOT="$(cd "$(dirname "$SCRIPT")/../../../.." && pwd -P)"
  printf '[consumer-isolation-test] run probe inside a workspace-only container\n'
  docker pull ubuntu:24.04 >/dev/null
  docker run --rm --network none \
    --cap-drop ALL --security-opt no-new-privileges --read-only \
    --volume "$HARNESS_ROOT:/workspace:ro" \
    --tmpfs /tmp:rw,nosuid,size=32m \
    --workdir /workspace --user 65534:65534 \
    --env GITHUB_WORKSPACE=/workspace --env HARNESS_DIR=tools/harness \
    --env RUNNER_TEMP=/tmp --env HOME=/tmp \
    --env GITHUB_TOKEN= --env GH_TOKEN= \
    --env ACTIONS_RUNTIME_TOKEN= --env ACTIONS_RUNTIME_URL= --env ACTIONS_RESULTS_URL= \
    --env ACTIONS_ID_TOKEN_REQUEST_URL= --env ACTIONS_ID_TOKEN_REQUEST_TOKEN= \
    --env GITHUB_ENV= --env GITHUB_OUTPUT= --env GITHUB_PATH= --env GITHUB_STATE= --env GITHUB_STEP_SUMMARY= \
    ubuntu:24.04 bash tools/harness/integration/probes/verify-target-isolation.sh
  printf '[consumer-isolation-test] PASS: host command files are not mounted in the target container\n'
elif [[ "${REQUIRE_DOCKER:-0}" == 1 ]]; then
  printf '[consumer-isolation-test] ERROR: Docker is required for the container-isolation test\n' >&2
  exit 1
else
  printf '[consumer-isolation-test] SKIP: Docker is unavailable outside the hosted CI runner\n'
fi
