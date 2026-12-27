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
consumer_workflow="$HARNESS_ROOT/.github/workflows/consumer-ci.yml"
release_workflow="$HARNESS_ROOT/.github/workflows/publish-version.yml"
for workflow in "$ci_workflow" "$consumer_workflow" "$release_workflow"; do
  if grep -Eq 'convertPullRequestToDraft|convertPullRequestToReadyForReview|pauseDevFeaturePullRequests' "$workflow"; then
    fail "CI/release workflow must not mutate PR draft/ready state: $workflow"
  fi
done
for script in "$HARNESS_ROOT"/.github/scripts/*.js; do
  if grep -Eq 'convertPullRequestToDraft|convertPullRequestToReadyForReview|pauseDevFeaturePullRequests' "$script"; then
    fail "PR-state mutation helper remains: $script"
  fi
done
[[ ! -e "$HARNESS_ROOT/.github/scripts/pause-dev-feature-prs.js" ]] || fail 'Obsolete PR-pause helper must be removed'
[[ ! -e "$HARNESS_ROOT/.github/scripts/pause-dev-feature-prs.test.js" ]] || fail 'Obsolete PR-pause tests must be removed'
grep -Fq 'pull-requests: read' "$ci_workflow" || fail 'Harness CI must retain read-only PR context access'
if grep -Fq 'pull-requests: write' "$ci_workflow" "$release_workflow"; then
  fail 'Harness CI and release publisher must not retain PR write permission for state mutation'
fi
publisher_script="$HARNESS_ROOT/tools/harness/utilities/publish_version.sh"
grep -Fq 'refs/tags/' "$publisher_script" || fail 'Release publisher must publish immutable tag refs'
grep -Fq 'verify_initial_tag' "$publisher_script" || fail 'Release publisher must verify immutable historical tag 1.0'
grep -Fq 'ensure_release "$version" true' "$publisher_script" || fail 'Every counted dev merge must create its GitHub pre-release immediately'
if grep -Fq 'defer GitHub pre-release' "$publisher_script"; then fail 'Dev pre-release publication must not be deferred until main'; fi
if grep -Eq 'push .*refs/heads|git add VERSION|commit_version' "$publisher_script"; then fail 'Release publisher must never write protected branch refs or VERSION commits'; fi
node --test "$HARNESS_ROOT/.github/scripts/build-release-notes.test.js"
version_workflow="$HARNESS_ROOT/.github/workflows/version-check.yml"
grep -Fq 'test_versioning.sh' "$version_workflow" || fail 'Hosted version workflow must execute release lifecycle tests'
grep -Fq '  push:' "$version_workflow" || fail 'Version lifecycle tests must run on branch pushes'
grep -Fq "      - '!main'" "$version_workflow" || fail 'Version checks must not run on stable main pushes'
grep -Fq 'types: [ready_for_review]' "$version_workflow" || fail 'Version PR validation must run only when a PR becomes ready'
grep -Fq "if: github.event_name == 'pull_request' || steps.pr_context.outputs.number != ''" "$version_workflow" || fail 'Baseline VERSION comparison must run on associated pushes and ready PR events'
grep -Fq 'github.paginate(github.rest.pulls.list' "$version_workflow" || fail 'Version checks must resolve the associated PR on branch pushes'
grep -Fq 'pull-requests: read' "$version_workflow" || fail 'Version PR resolution requires pull-request read permission'
route_helper="$HARNESS_ROOT/.github/scripts/route-consumer-ci.js"
route_tests="$HARNESS_ROOT/.github/scripts/route-consumer-ci.test.js"
route_event_helper="$HARNESS_ROOT/.github/scripts/route-consumer-ci-event.js"
route_event_tests="$HARNESS_ROOT/.github/scripts/route-consumer-ci-event.test.js"
[[ -f "$route_helper" && -f "$route_tests" ]] || fail 'Consumer CI event routing helper or behavior tests are missing'
grep -Fq 'routeConsumerCiEvent' "$consumer_workflow" || fail 'Consumer CI workflow must use the tested event lookup helper'
node --test "$route_tests"
pr_context_helper="$HARNESS_ROOT/.github/scripts/resolve-pr-context.js"
[[ -f "$pr_context_helper" ]] || fail 'PR context resolver helper is missing'
grep -Fq 'resolvePrContext' "$ci_workflow" || fail 'CI must use the tested PR context resolver'

grep -Fq 'check_pr_commits.sh --range "$PR_BASE_SHA..$PR_HEAD_SHA"' "$ci_workflow" || fail 'CI must validate the complete PR commit range'
grep -Fq 'COMMIT_MESSAGES_OUTCOME: ${{ steps.commit_messages.outcome }}' "$ci_workflow" || fail 'CI must aggregate commit-message validation outcome'
grep -Fq 'PR_BODY_OUTCOME: ${{ steps.pr_body.outcome }}' "$ci_workflow" || fail 'CI must aggregate PR-body validation outcome'
dev_release_table_script="$HARNESS_ROOT/.github/scripts/check-dev-release-table.js"
dev_release_table_tests="$HARNESS_ROOT/.github/scripts/check-dev-release-table.test.js"
[[ -f "$dev_release_table_script" && -f "$dev_release_table_tests" ]] || fail 'Development release-table checker or tests are missing'
grep -Fq 'checkDevReleaseTable' "$ci_workflow" || fail 'CI must invoke the canonical dev release-table checker'
grep -Fq 'DEV_RELEASE_TABLE_OUTCOME' "$ci_workflow" || fail 'Ready dev promotion validation must enforce the release-table result'
grep -Fq "github.event.action == 'ready_for_review' || (github.event.action == 'edited' && github.event.changes.body)" "$ci_workflow" || fail 'Dev promotion table validation must run on ready and body-edited events'
if grep -Eq 'sourcePr|validateDescriptionAgainstSource|extractOriginalTask|normalizeSourceTitle|pulls\.get' "$dev_release_table_script"; then
  fail 'Dev promotion release-table validation must not inspect source PR titles or bodies'
fi
grep -Fq "Change must be non-empty" "$dev_release_table_script" || fail 'Dev promotion Change cells must be non-empty'
grep -Fq "Change must be at most 120 characters" "$dev_release_table_script" || fail 'Dev promotion Change cells must retain the display-length limit'
printf '[workflow-check] PR format gates run on associated pushes, ready events and edits; full checks skip body-only edits\n'
printf '[workflow-check] PR commit and body format gates run on associated pushes and ready/edited events\n'
grep -Fq '  push:' "$ci_workflow" || fail 'Harness fast CI must run on branch pushes'
grep -Fq "      - '**'" "$ci_workflow" || fail 'Harness push validation must cover short-lived branches'
grep -Fq "      - '!main'" "$ci_workflow" || fail 'Harness validation must exclude main pushes after merge'
grep -Fq "github.ref == 'refs/heads/dev'" "$ci_workflow" || fail 'Dev pushes must run the development release-table check'
if grep -Fq 'workflow_dispatch:' "$ci_workflow"; then fail 'CI acceptance must be exercised by repository events, not manual workflow dispatch'; fi
grep -Fq "github.event_name == 'push' || (steps.pr_context.outputs.number != '' && steps.pr_context.outputs.draft == 'true')" "$ci_workflow" || fail 'Push events must build and upload an exact-head source snapshot'
grep -Fq "github.event_name == 'push'" "$ci_workflow" || fail 'Fast repository checks must run on push events'
grep -Fq "(github.event_name == 'pull_request' || github.event_name == 'push')" "$ci_workflow" || fail 'Changed-file repetition review must run on push events'
grep -Fq "github.event_name == 'push') && hashFiles('snapshot/fast-checks.log')" "$ci_workflow" || fail 'Fast validation report must be uploaded on push events'
grep -Fq "(github.event_name == 'pull_request' || github.event_name == 'push') && hashFiles('snapshot/fast-repetition-report.md')" "$ci_workflow" || fail 'Fast repetition report must be uploaded on push events'
format_gate_condition="github.event_name != 'pull_request' || github.event.action == 'ready_for_review' || github.event.action == 'edited'"
format_gate_count="$(grep -Fc "$format_gate_condition" "$ci_workflow" || true)"
[[ "$format_gate_count" -ge 2 ]] || fail 'PR commit and body format gates must skip opened, synchronize and reopened events'
grep -Fq "(github.event.action != 'edited' || !github.event.changes.body || github.event.changes.title || github.event.changes.base)" "$ci_workflow" || fail 'Only body-only PR edits may skip full repository checks'
grep -Fq "github.event.action == 'edited' && github.event.changes.body && !github.event.changes.title && !github.event.changes.base && 'success' || steps.full_checks.outcome" "$ci_workflow" || fail 'Body-only PR edits must not fail on the intentionally skipped full-check step'
grep -Fq "if: github.event_name != 'pull_request' || github.event.action != 'synchronize' || github.event.pull_request.head.repo.full_name != github.repository || github.event.pull_request.head.ref == 'main' || github.event.pull_request.head.ref == 'dev'" "$ci_workflow" || fail 'Skip duplicate synchronize jobs only when a matching push run exists; preserve main/dev PR synchronization and fork coverage'
refresh_merge_tree_helper="$HARNESS_ROOT/.github/scripts/should-skip-source-merge-tree-check.sh"
[[ -f "$refresh_merge_tree_helper" ]] || fail 'Exact-dev refresh merge-tree classifier is missing'
grep -Fq 'should-skip-source-merge-tree-check.sh' "$ci_workflow" || fail 'CI must use the exact-dev refresh merge-tree classifier'
bash "$refresh_merge_tree_helper" --self-test
merge_deleter="$HARNESS_ROOT/.github/workflows/merge-deleter.yml"
merge_deleter_reusable="$HARNESS_ROOT/.github/workflows/merge-deleter-reusable.yml"
merge_deleter_script="$HARNESS_ROOT/.github/scripts/merge-deleter.js"
[[ -f "$merge_deleter" ]] || fail 'Harness closed-PR cleanup caller is missing'
[[ -f "$merge_deleter_reusable" ]] || fail 'Reusable merge-deleter workflow is missing'
[[ -f "$merge_deleter_script" ]] || fail 'Merge-deleter implementation is missing'
grep -Fq 'types: [closed]' "$merge_deleter" || fail 'Merge deleter must handle normal PR close events'
grep -Fq 'issue_comment:' "$merge_deleter" || fail 'Merge deleter must accept explicit connector cleanup comments'
grep -Fq 'types: [created]' "$merge_deleter" || fail 'Merge deleter must run on newly created cleanup comments'
grep -Fq "'/delete-branch'" "$merge_deleter_script" || fail 'Merge deleter must require the exact /delete-branch command'
grep -Fq 'author_association' "$merge_deleter_script" || fail 'Merge deleter must restrict cleanup commands to trusted repository collaborators'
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
grep -Fq "context.payload.action !== 'closed'" "$merge_deleter_script" || fail 'Merge deleter must reject non-close events'
merge_deleter_example="$HARNESS_ROOT/tools/harness/integration/workflows/merge-deleter.yml.example"
[[ -f "$merge_deleter_example" ]] || fail 'Consumer merge-deleter example is missing'
grep -Fq 'types: [closed]' "$merge_deleter_example" || fail 'Consumer merge-deleter example must listen for normal PR closure'
grep -Fq 'issue_comment:' "$merge_deleter_example" || fail 'Consumer merge-deleter example must support connector cleanup comments'
grep -Fq 'types: [created]' "$merge_deleter_example" || fail 'Consumer merge-deleter example must listen for newly created cleanup comments'
grep -Fq 'cache-mode: none' "$merge_deleter_example" || fail 'Consumer merge-deleter example must restrict reusable workflow cache access'
grep -Fq 'protected_branches:' "$merge_deleter_example" || fail 'Consumer merge-deleter example must configure protected branches'
grep -Fq 'types: [closed]' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must show the normal close trigger'
grep -Fq 'issue_comment:' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must document connector cleanup comments'
grep -Fq '/delete-branch' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must document the explicit cleanup command'
grep -Fq 'protected_branches:' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must expose protected branches'
command -v node >/dev/null 2>&1 || fail 'Node.js is required for merge-deleter tests'
node --test "$HARNESS_ROOT/.github/scripts/merge-deleter.test.js"
node --test "$HARNESS_ROOT/.github/scripts/resolve-pr-context.test.js"
node --test "$HARNESS_ROOT/.github/scripts/check-dev-release-table.test.js"
[[ -f "$HARNESS_ROOT/.github/scripts/notify-stale-consumer-prs.test.js" ]] || fail 'Consumer freshness scanner regression tests are missing'
node --test "$HARNESS_ROOT/.github/scripts/notify-stale-consumer-prs.test.js"
[[ -f "$HARNESS_ROOT/.github/scripts/notify-stale-harness-prs.test.js" ]] || fail 'Harness dev-push freshness scanner tests are missing'
node --test "$HARNESS_ROOT/.github/scripts/notify-stale-harness-prs.test.js"
merge_tree_checker="$HARNESS_ROOT/tools/harness/utilities/check_merge_tree_preserves_base.sh"
[[ -f "$merge_tree_checker" ]] || fail 'Merge-tree preservation checker is missing'
grep -Fq 'check_merge_tree_preserves_base.sh' "$ci_workflow" || fail 'CI must validate merge commits against the current target tree'
grep -Fq -- '--base-ref "refs/remotes/origin/$PR_BASE_REF"' "$ci_workflow" || fail 'Merge-tree validation must identify the target-side parent using the current target ref'
bash "$merge_tree_checker" --self-test
dev_sync_checker="$HARNESS_ROOT/tools/harness/utilities/check_dev_sync_complete.sh"
[[ -f "$dev_sync_checker" ]] || fail 'Development synchronization gate is missing'
grep -Fq 'check_dev_sync_complete.sh' "$ci_workflow" || fail 'CI must run the dev-only merge-routing gate'
grep -Fq 'name: Enforce dev-only merge routing and branch synchronization' "$ci_workflow" || fail 'CI must name the mandatory dev-only merge-routing gate'
grep -Fq "(steps.pr_context.outputs.base_ref == 'dev' || steps.pr_context.outputs.base_ref == 'main')" "$ci_workflow" || fail 'Development synchronization gate must run for PRs targeting both dev and main'
grep -Fq 'DEV_SYNC_GATE_OUTCOME' "$ci_workflow" || fail 'Development synchronization gate must contribute to the final CI result'
grep -Fq "(steps.pr_context.outputs.base_ref == 'dev' || steps.pr_context.outputs.base_ref == 'main') && steps.dev_sync_gate.outcome || 'success'" "$ci_workflow" || fail "The merge-routing gate must be aggregated for both protected PR bases"
grep -Fq 'PR_HEAD_SHA: ${{ steps.pr_context.outputs.head_sha }}' "$ci_workflow" || fail 'Synchronization exemptions must verify the exact PR head SHA'
grep -Fq -- '--head-sha "$PR_HEAD_SHA"' "$ci_workflow" || fail 'Synchronization gate must receive the exact PR head SHA'
bash "$dev_sync_checker" --self-test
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
