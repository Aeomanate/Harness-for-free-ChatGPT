#!/usr/bin/env bash
set -Eeuo pipefail

MODE="${1:-}"
HARNESS_ROOT_INPUT="${2:-}"
TARGET_ROOT_INPUT="${3:-}"
TARGET_CONFIG=".github/harness/ci.json"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
RUNNER="$SCRIPT_DIR/run-adapter-checks.sh"

fail() { printf '[harness-ci] ERROR: %s\n' "$*" >&2; exit 2; }

self_test() {
  command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'
  local tmp output example utility
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/harness-consumer-test.XXXXXX")"
  trap 'rm -rf "$tmp"' RETURN
  mkdir -p "$tmp/harness/tools/harness/adapters/standard" "$tmp/target/.github/harness"

  example="$SCRIPT_DIR/../integration/examples/consumer-ci.json"
  jq -e '.schema_version == 1 and (.fast | type == "array") and (.full | type == "array") and (.pr | type == "array")' "$example" >/dev/null || fail 'Consumer overlay example is not a valid adapter config'
  jq -e '.fast | any(.[]; .name == "shared English policy for target documentation" and .command == ["bash", ".harness/tools/harness/utilities/check_english_only.sh", "--root", "."])' "$example" >/dev/null || fail 'Consumer example must scope the shared English policy utility to the target root'

  utility="$SCRIPT_DIR/../utilities/check_english_only.sh"
  printf 'Target test: %b\n' '\xD0\x90' > "$tmp/target/README.md"
  if bash "$utility" --root "$tmp/target" > "$tmp/utility.log" 2>&1; then
    fail 'Shared utility did not detect non-Latin target content'
  fi
  grep -Fq 'Non-Latin text remains' "$tmp/utility.log" || fail 'Shared utility failure was not reported'
  printf 'Target documentation is Latin-script English.\n' > "$tmp/target/README.md"
  bash "$utility" --root "$tmp/target" > "$tmp/utility.log" 2>&1 || fail 'Shared utility rejected valid target content'

  jq -cn '{schema_version:1,adapter:"standard-fixture",fast:[{name:"baseline marker",command:["bash","-c","printf harness-baseline-ok"]}],full:[],pr:[]}' > "$tmp/harness/tools/harness/adapters/standard/ci.json"
  jq -cn '{schema_version:1,adapter:"target-fixture",fast:[{name:"target marker",command:["bash","-c","printf target-overlay-ok"]}],full:[],pr:[]}' > "$tmp/target/.github/harness/ci.json"
  output="$(bash "$SCRIPT_DIR/run-consumer-checks.sh" fast "$tmp/harness" "$tmp/target")" || fail 'Combined baseline and target overlay did not pass'
  grep -Fq 'harness-baseline-ok' <<< "$output" || fail 'Harness baseline did not execute'
  grep -Fq 'target-overlay-ok' <<< "$output" || fail 'Target overlay did not execute'

  rm "$tmp/target/.github/harness/ci.json"
  output="$(bash "$SCRIPT_DIR/run-consumer-checks.sh" fast "$tmp/harness" "$tmp/target")" || fail 'Harness-only mode did not pass without an overlay'
  grep -Fq 'no target overlay' <<< "$output" || fail 'Missing overlay was not reported'
  grep -Fq 'harness-baseline-ok' <<< "$output" || fail 'Harness baseline did not execute when overlay was absent'

  jq -cn '{schema_version:1,adapter:"standard-fixture",fast:[{name:"intentional baseline failure",command:["bash","-c","exit 31"]}],full:[],pr:[]}' > "$tmp/harness/tools/harness/adapters/standard/ci.json"
  jq -cn '{schema_version:1,adapter:"target-fixture",fast:[{name:"target after baseline failure",command:["bash","-c","printf target-ran-after-baseline-failure"]}],full:[],pr:[]}' > "$tmp/target/.github/harness/ci.json"
  if output="$(bash "$SCRIPT_DIR/run-consumer-checks.sh" fast "$tmp/harness" "$tmp/target" 2>&1)"; then
    fail 'Combined validation swallowed a baseline failure'
  fi
  grep -Fq 'target-ran-after-baseline-failure' <<< "$output" || fail 'Target overlay did not run after baseline failure'
  grep -Fq 'phase failed: Harness baseline' <<< "$output" || fail 'Baseline failure was not reported'
  printf '[harness-ci] consumer composition self-test passed (example config, target-root utility, baseline, optional overlay, missing overlay and aggregated failures)\n'
}

if [[ "$MODE" == --self-test ]]; then
  self_test
  exit 0
fi

case "$MODE" in fast|full|pr) ;; *) fail 'mode must be fast, full or pr';; esac
[[ -n "$HARNESS_ROOT_INPUT" && -n "$TARGET_ROOT_INPUT" ]] || fail 'usage: run-consumer-checks.sh <fast|full|pr> <harness-root> <target-root>'
[[ -d "$HARNESS_ROOT_INPUT" && -d "$TARGET_ROOT_INPUT" ]] || fail 'Harness root and target root must both exist'
HARNESS_ROOT="$(cd "$HARNESS_ROOT_INPUT" && pwd -P)"
TARGET_ROOT="$(cd "$TARGET_ROOT_INPUT" && pwd -P)"
[[ "$HARNESS_ROOT" != "$TARGET_ROOT" ]] || fail 'Harness and target roots must be different directories'
[[ -f "$RUNNER" && ! -L "$RUNNER" ]] || fail "adapter runner missing or unsafe: $RUNNER"
command -v jq >/dev/null 2>&1 || fail 'Required utility missing: jq'

overall_status=0
run_config() {
  local label="$1" root="$2" config="$3" status=0
  printf '[harness-ci] phase=%s mode=%s root=%s config=%s\n' "$label" "$MODE" "$root" "$config"
  if HARNESS_WORKSPACE_ROOT="$root" bash "$RUNNER" "$MODE" "$config"; then
    printf '[harness-ci] phase passed: %s\n' "$label"
  else
    status=$?
    overall_status=1
    printf '[harness-ci] phase failed: %s (exit %s); continuing to the next phase\n' "$label" "$status" >&2
  fi
}

run_config "Harness baseline" "$HARNESS_ROOT" "tools/harness/adapters/standard/ci.json"

overlay_path="$TARGET_ROOT/$TARGET_CONFIG"
if [[ -L "$overlay_path" ]]; then
  fail "target overlay must not be a symlink: $TARGET_CONFIG"
elif [[ -e "$overlay_path" ]]; then
  [[ -f "$overlay_path" ]] || fail "target overlay exists but is not a regular file: $TARGET_CONFIG"
  run_config "Target overlay" "$TARGET_ROOT" "$TARGET_CONFIG"
else
  printf '[harness-ci] no target overlay at %s; running Harness baseline only\n' "$TARGET_CONFIG"
fi

if ((overall_status)); then
  printf '[harness-ci] combined validation failed\n' >&2
  exit 1
fi
printf '[harness-ci] combined validation passed\n'
