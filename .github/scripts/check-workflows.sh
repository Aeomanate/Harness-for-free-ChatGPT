#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
HARNESS_ROOT="${HARNESS_DIR:-$(cd -- "$SCRIPT_DIR/../.." && pwd -P)}"
TARGET_ROOT="${GITHUB_WORKSPACE:-$HARNESS_ROOT}"
fail(){ printf '[workflow-check] ERROR: %s\n' "$*" >&2; exit 2; }
trap 'status=$?; printf "[workflow-check] ERROR line=%s status=%s command=%s\n" "$LINENO" "$status" "$BASH_COMMAND" >&2; exit "$status"' ERR
[[ -d "$HARNESS_ROOT" ]] || fail "Harness root missing: $HARNESS_ROOT"
[[ -d "$TARGET_ROOT" ]] || fail "Target root missing: $TARGET_ROOT"
HARNESS_ROOT="$(cd "$HARNESS_ROOT" && pwd -P)" || fail "Cannot resolve Harness root"
TARGET_ROOT="$(cd "$TARGET_ROOT" && pwd -P)" || fail "Cannot resolve target root"
[[ -d "$HARNESS_ROOT/.github/workflows" ]] || fail "Harness workflow directory missing: $HARNESS_ROOT/.github/workflows"
ci_workflow="$HARNESS_ROOT/.github/workflows/ci.yml"
[[ -f "$ci_workflow" ]] || fail "Harness CI workflow missing: $ci_workflow"
consumer_workflow="$HARNESS_ROOT/.github/workflows/consumer-ci.yml"
[[ -f "$consumer_workflow" ]] || fail "Reusable consumer CI workflow missing: $consumer_workflow"
if ! awk '
  /jq -cn --arg event/ { in_manifest=1 }
  in_manifest && /revisions\.json/ && />/ && $0 !~ /\\[[:space:]]*$/ { manifest_written=1 }
  in_manifest && /echo "harness_sha=/ { output_step=1; exit }
  END { exit !(manifest_written && output_step) }
' "$consumer_workflow"; then
  fail 'Consumer refresh must write the revision manifest before setting step outputs'
fi
grep -Fq "steps.work_context.outcome == 'success'" "$consumer_workflow" || fail 'Target overlay must wait for successful work-context verification'
stage_line="$(grep -nF 'name: Stage snapshot report in private evidence workspace' "$consumer_workflow" | cut -d: -f1)"
upload_line="$(grep -nF 'name: Preserve Harness-owned evidence before target commands' "$consumer_workflow" | cut -d: -f1)"
cleanup_line="$(grep -nF 'name: Remove Harness evidence workspace before target commands' "$consumer_workflow" | cut -d: -f1)"
[[ -n "$stage_line" && -n "$upload_line" && -n "$cleanup_line" ]] || fail 'Snapshot evidence stage, upload and cleanup steps are required'
(( stage_line < upload_line && upload_line < cleanup_line )) || fail 'Snapshot evidence must be staged before upload and cleaned after upload'
grep -Fq 'cp -- "$snapshot_report" "$RUNNER_TEMP/harness-ci/harness-repetition-report.md"' "$consumer_workflow" || fail 'Snapshot repetition evidence must be staged in the private evidence workspace'
grep -Fq 'rm -- "$snapshot_report"' "$consumer_workflow" || fail 'Snapshot repetition evidence must be removed from the target-visible workspace after upload'
grep -Fq 'HARNESS_DIR: ${{ inputs.harness-dir }}' "$consumer_workflow" || fail 'Evidence cleanup must resolve the configured Harness submodule path'
grep -Fq '${{ runner.temp }}/harness-ci/harness-repetition-report.md' "$consumer_workflow" || fail 'Snapshot repetition evidence must be uploaded from the private evidence workspace'
grep -Fq '      commit-check-mode:' "$consumer_workflow" || fail 'Reusable consumer CI must expose commit-check-mode'
grep -Fq '        default: auto' "$consumer_workflow" || fail 'Automatic per-commit policy must be the reusable-workflow default'
grep -Fq 'check_pr_commits.sh' "$consumer_workflow" || fail 'Reusable consumer CI must validate the complete PR commit range'
grep -Fq '::warning title=Legacy Harness commit validation::' "$consumer_workflow" || fail 'Warning mode must emit an explicit GitHub warning'
grep -Fq 'commit_check_mode:$commit_check_mode' "$consumer_workflow" || fail 'Revision evidence must record the selected commit-check mode'
grep -Fq -- '--arg harness_baseline "$harness_baseline"' "$consumer_workflow" || fail 'Consumer revision evidence must record the immutable Harness baseline marker'
grep -Fq 'harness_baseline:$harness_baseline' "$consumer_workflow" || fail 'Consumer revision manifest must name the baseline explicitly'
if grep -Eq '(^|[^[:alnum:]_])\$harness_version([^[:alnum:]_]|$)' "$consumer_workflow"; then fail 'Consumer workflow must not reference the removed current-version variable'; fi
grep -Fq 'uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@main' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller example must invoke the reusable consumer workflow'
grep -Fq '# with:' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller example must keep optional inputs optional'
if grep -Fq 'Consumer must call the reusable workflow from @main' "$consumer_workflow"; then fail 'Consumer CI must respect the caller-selected workflow ref'; fi
release_workflow="$HARNESS_ROOT/.github/workflows/publish-version.yml"
grep -Fq 'branches: [main, dev]' "$release_workflow" || fail 'Harness release publisher must run only on main and dev'
grep -Fq 'publish_version.sh' "$release_workflow" || fail 'Harness release publisher must invoke the canonical version tool'
grep -Fq 'GH_TOKEN: ${{ github.token }}' "$release_workflow" || fail 'Harness release publisher must authenticate GitHub Release creation'
publisher_script="$HARNESS_ROOT/tools/harness/utilities/publish_version.sh"
grep -Fq 'refs/tags/' "$publisher_script" || fail 'Release publisher must publish immutable tag refs'
grep -Fq 'verify_initial_tag' "$publisher_script" || fail 'Release publisher must verify immutable historical tag 1.0'
if grep -Eq 'push .*refs/heads|git add VERSION|commit_version' "$publisher_script"; then fail 'Release publisher must never write protected branch refs or VERSION commits'; fi
grep -Fq 'test_versioning.sh' "$HARNESS_ROOT/.github/workflows/version-check.yml" || fail 'Hosted version workflow must execute release lifecycle tests'
format_check_condition="        if: always() && steps.checkout.outcome == 'success' && steps.pr_context.outputs.number != ''"
format_check_count="$(grep -Fxc -- "$format_check_condition" "$ci_workflow" || true)"
[[ "$format_check_count" == 2 ]] || fail 'Commit-message and PR-body format checks must run on every PR event, including drafts'
grep -Fq 'github.rest.pulls.list' "$ci_workflow" || fail 'Push validation must resolve its associated PR through the GitHub API'
grep -Fq 'fs.writeFileSync(bodyFile' "$ci_workflow" || fail 'Push validation must retrieve the associated PR body'
grep -Fq 'check_pr_commits.sh --range "$PR_BASE_SHA..$PR_HEAD_SHA"' "$ci_workflow" || fail 'CI must validate the complete PR commit range'
grep -Fq 'COMMIT_MESSAGES_OUTCOME: ${{ steps.commit_messages.outcome }}' "$ci_workflow" || fail 'CI must aggregate commit-message validation outcome'
grep -Fq 'PR_BODY_OUTCOME: ${{ steps.pr_body.outcome }}' "$ci_workflow" || fail 'CI must aggregate PR-body validation outcome'
printf '[workflow-check] PR commit and body format gates are mandatory on every PR event\n'
grep -Fq '  push:' "$ci_workflow" || fail 'Harness fast CI must run on branch pushes'
grep -Fq "      - '**'" "$ci_workflow" || fail 'Harness push validation must cover short-lived branches'
grep -Fq "      - '!main'" "$ci_workflow" || fail 'Harness validation must exclude main pushes after merge'
grep -Fq "      - '!dev'" "$ci_workflow" || fail 'Harness validation must exclude dev pushes after merge'
if grep -Fq 'workflow_dispatch:' "$ci_workflow"; then fail 'CI acceptance must be exercised by repository events, not manual workflow dispatch'; fi
grep -Fq "github.event_name == 'push' || (steps.pr_context.outputs.number != '' && steps.pr_context.outputs.draft == 'true')" "$ci_workflow" || fail 'Push events must build and upload an exact-head source snapshot'
grep -Fq "github.event_name == 'push'" "$ci_workflow" || fail 'Fast repository checks must run on push events'
grep -Fq "(github.event_name == 'pull_request' || github.event_name == 'push')" "$ci_workflow" || fail 'Changed-file repetition review must run on push events'
grep -Fq "github.event_name == 'push') && hashFiles('snapshot/fast-checks.log')" "$ci_workflow" || fail 'Fast validation report must be uploaded on push events'
grep -Fq "(github.event_name == 'pull_request' || github.event_name == 'push') && hashFiles('snapshot/fast-repetition-report.md')" "$ci_workflow" || fail 'Fast repetition report must be uploaded on push events'
grep -Fq 'types: [opened, synchronize, reopened, ready_for_review]' "$ci_workflow" || fail 'PR lifecycle triggers must not depend on PR-description edits'
grep -Fq "if: github.event_name != 'pull_request' || github.event.action != 'synchronize' || github.event.pull_request.head.repo.full_name != github.repository || github.event.pull_request.head.ref == 'main' || github.event.pull_request.head.ref == 'dev'" "$ci_workflow" || fail 'Skip duplicate synchronize jobs only when a matching push run exists; preserve main/dev PR synchronization and fork coverage'
isolation_probe="$HARNESS_ROOT/tools/harness/integration/probes/verify-target-isolation.sh"
isolation_probe_test="$HARNESS_ROOT/tools/harness/integration/probes/test_verify-target-isolation.sh"
[[ -f "$isolation_probe" && ! -L "$isolation_probe" ]] || fail 'Portable target-overlay isolation probe is missing or unsafe'
[[ -f "$isolation_probe_test" && ! -L "$isolation_probe_test" ]] || fail 'Target-overlay isolation probe test is missing or unsafe'
bash "$isolation_probe_test" "$isolation_probe"
target_overlay_dockerfile="$HARNESS_ROOT/.github/docker/target-overlay.Dockerfile"
[[ -f "$target_overlay_dockerfile" && ! -L "$target_overlay_dockerfile" ]] || fail 'Isolated target-overlay Dockerfile is missing or unsafe'
grep -Fq 'name: Run optional target checks in an isolated container' "$consumer_workflow" || fail 'Target-controlled checks must run in the isolated container'
grep -Fq 'docker run --rm --network "$TARGET_CONTAINER_NETWORK"' "$consumer_workflow" || fail 'Target overlay must execute in an isolated Docker container'
grep -Fq -- '--volume "$GITHUB_WORKSPACE:/workspace"' "$consumer_workflow" || fail 'Target container must mount only the target workspace'
grep -Fq -- '--cap-drop ALL' "$consumer_workflow" || fail 'Target container must drop all Linux capabilities'
grep -Fq -- '--security-opt no-new-privileges' "$consumer_workflow" || fail 'Target container must prevent privilege escalation'
grep -Fq -- '--read-only' "$consumer_workflow" || fail 'Target container filesystem must be read-only'
grep -Fq -- '--user "$(id -u):$(id -g)"' "$consumer_workflow" || fail 'Target container must run as the host workspace UID/GID, not root'
grep -Fq -- '--tmpfs /tmp:rw,nosuid,size=512m' "$consumer_workflow" || fail 'Target container must use a bounded private no-suid temporary filesystem'
grep -Fq 'default: none' "$consumer_workflow" || fail 'Target container network must default to none'
grep -Fq 'case "$TARGET_CONTAINER_NETWORK" in none|bridge)' "$consumer_workflow" || fail 'Target container network opt-in must be restricted to none or bridge'
grep -Fq -- '--env RUNNER_TEMP=/tmp' "$consumer_workflow" || fail 'Target container must use a private temporary directory'
grep -Fq -- '--env GITHUB_STEP_SUMMARY=' "$consumer_workflow" || fail 'Target container must not inherit the runner step-summary command file'
grep -Fq 'target-container-image:' "$consumer_workflow" || fail 'Consumer workflow must support a target-specific container image'
if grep -Fq -- '--volume "$RUNNER_TEMP' "$consumer_workflow" || grep -Fq '/var/run/docker.sock' "$consumer_workflow"; then
  fail 'Target container must not mount runner temp or the Docker socket'
fi
merge_deleter="$HARNESS_ROOT/.github/workflows/merge-deleter.yml"
merge_deleter_reusable="$HARNESS_ROOT/.github/workflows/merge-deleter-reusable.yml"
merge_deleter_script="$HARNESS_ROOT/.github/scripts/merge-deleter.js"
[[ -f "$merge_deleter" ]] || fail 'Harness closed-PR cleanup caller is missing'
[[ -f "$merge_deleter_reusable" ]] || fail 'Reusable merge-deleter workflow is missing'
[[ -f "$merge_deleter_script" ]] || fail 'Merge-deleter implementation is missing'
grep -Fq 'types: [closed]' "$merge_deleter" || fail 'Merge deleter must run only on PR close events'
grep -Fq 'uses: ./.github/workflows/merge-deleter-reusable.yml' "$merge_deleter" || fail 'Harness merge-deleter caller must use the canonical reusable workflow'
grep -Fq 'protected_branches: main,dev' "$merge_deleter" || fail 'Harness merge deleter must protect both long-lived branches'
grep -Fq 'contents: write' "$merge_deleter_reusable" || fail 'Merge deleter requires contents write permission'
grep -Fq 'repository: ${{ job.workflow_repository }}' "$merge_deleter_reusable" || fail 'Merge deleter must check out its own reusable workflow repository'
grep -Fq 'ref: ${{ job.workflow_sha }}' "$merge_deleter_reusable" || fail 'Merge deleter must check out the exact reusable workflow revision'
grep -Fq 'pull-requests: read' "$merge_deleter_reusable" || fail 'Merge deleter requires pull request read permission'
grep -Fq 'github.rest.pulls.list' "$merge_deleter_script" || fail 'Merge deleter must check for other open PRs'
grep -Fq 'github.rest.git.getRef' "$merge_deleter_script" || fail 'Merge deleter must resolve the current source branch head'
grep -Fq 'github.rest.git.deleteRef' "$merge_deleter_script" || fail 'Merge deleter must delete the eligible source ref'
grep -Fq 'head.sha' "$merge_deleter_script" || fail 'Merge deleter must compare current and closed-PR heads'
grep -Fq 'headRepo.id !== baseRepo.id' "$merge_deleter_script" || fail 'Merge deleter must skip fork-owned branches'
grep -Fq 'default_branch' "$merge_deleter_script" || fail 'Merge deleter must protect the default branch'
grep -Fq 'context.payload.action !== "closed"' "$merge_deleter_script" || fail 'Merge deleter must reject non-close events'
grep -Fq 'merge-deleter-reusable.yml@main' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must document the reusable workflow'
merge_deleter_example="$HARNESS_ROOT/tools/harness/integration/workflows/merge-deleter.yml.example"
[[ -f "$merge_deleter_example" ]] || fail 'Consumer merge-deleter example is missing'
grep -Fq 'types: [closed]' "$merge_deleter_example" || fail 'Consumer merge-deleter example must listen only for PR closure'
grep -Fq 'merge-deleter-reusable.yml@main' "$merge_deleter_example" || fail 'Consumer merge-deleter example must call the reusable workflow'
grep -Fq 'protected_branches:' "$merge_deleter_example" || fail 'Consumer merge-deleter example must configure protected branches'
grep -Fq 'types: [closed]' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must show the close-only trigger'
grep -Fq 'protected_branches:' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must expose protected branches'
command -v node >/dev/null 2>&1 || fail 'Node.js is required for merge-deleter tests'
node --test "$HARNESS_ROOT/.github/scripts/merge-deleter.test.js"
command -v realpath >/dev/null 2>&1 || fail "Required utility missing: realpath"
command -v go >/dev/null 2>&1 || fail 'Go is required to install the pinned actionlint validator'
TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
mkdir -p "$TMP/bin"
printf '[workflow-check] install actionlint fork v1.17.1 (GitHub context schema support)\n'
GOBIN="$TMP/bin" go install actionlint.kjanat.dev/cmd/actionlint@v1.17.1
# Prove the validator accepts all documented reusable-workflow identity fields
# while still rejecting unknown job properties; no diagnostic suppression.
cat > "$TMP/known-context.yml" <<'YAML'
name: actionlint-known-job-context
on:
  workflow_call:
jobs:
  probe:
    runs-on: ubuntu-latest
    steps:
      - run: true
        env:
          WORKFLOW_REPOSITORY: ${{ job.workflow_repository }}
          WORKFLOW_REF: ${{ job.workflow_ref }}
          WORKFLOW_SHA: ${{ job.workflow_sha }}
          WORKFLOW_FILE_PATH: ${{ job.workflow_file_path }}
YAML
"$TMP/bin/actionlint" "$TMP/known-context.yml" || fail 'actionlint rejected documented job.workflow_* properties'
cat > "$TMP/unknown-context.yml" <<'YAML'
name: actionlint-unknown-job-context
on:
  workflow_call:
jobs:
  probe:
    runs-on: ubuntu-latest
    steps:
      - run: true
        env:
          TYPO: ${{ job.workflow_shaa }}
YAML
if "$TMP/bin/actionlint" "$TMP/unknown-context.yml" > "$TMP/unknown-context.log" 2>&1; then
  fail 'actionlint accepted unknown job.workflow_shaa property'
fi
grep -F 'property "workflow_shaa" is not defined in object type' "$TMP/unknown-context.log" >/dev/null || {
  cat "$TMP/unknown-context.log" >&2
  fail 'actionlint rejected the negative fixture for an unexpected reason'
}
printf '[workflow-check] actionlint context compatibility passed (4 documented fields accepted; typo rejected)\n'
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
[[ ! -f "$merge_deleter_example" ]] || files+=("$merge_deleter_example")
[[ ! -f "$example" ]] || files+=("$example")
(( ${#files[@]} > 0 )) || fail 'No workflow definitions found'
printf '[workflow-check] validate %s workflow definitions\n' "${#files[@]}"
"$TMP/bin/actionlint" "${files[@]}"
printf '[workflow-check] PASS\n'
