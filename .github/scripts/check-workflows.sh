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
release_workflow="$HARNESS_ROOT/.github/workflows/publish-version.yml"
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
grep -Fq '      commit-check-mode:' "$consumer_workflow" || fail 'Reusable consumer CI must expose commit-check-mode'
grep -Fq '        default: auto' "$consumer_workflow" || fail 'Automatic per-commit policy must be the reusable-workflow default'
grep -Fq 'check_pr_commits.sh' "$consumer_workflow" || fail 'Reusable consumer CI must validate the complete PR commit range'
grep -Fq '      synchronization-head-ref:' "$consumer_workflow" || fail 'Reusable consumer CI must expose a synchronization source ref'
grep -Fq '      synchronization-base-ref:' "$consumer_workflow" || fail 'Reusable consumer CI must expose a synchronization target ref'
grep -Fq 'check_sync_pr_exemption.sh' "$consumer_workflow" || fail 'Reusable consumer CI must classify synchronization PRs against current refs'
grep -Fq 'result=sync-exempt' "$consumer_workflow" || fail 'Synchronization exemption must be explicit in commit-check evidence'
grep -Fq 'COMMIT_CHECK_RESULT" == sync-exempt' "$consumer_workflow" || fail 'Final validation must recognize only the explicit synchronization exemption'
grep -Fq 'PR_BASE_REF: ${{ github.event.pull_request.base.ref }}' "$consumer_workflow" || fail 'Reusable consumer CI must resolve the current target branch name'
grep -Fq 'PR_BASE_REF: ${{ github.event.pull_request.base.ref ||' "$consumer_workflow" || fail 'Reusable consumer refresh must resolve the current target branch name'
grep -Fq 'current_base_sha' "$consumer_workflow" || fail 'Reusable consumer checkout must validate against the current base commit'
grep -Fq 'PR merge candidate base parent mismatch: $base_parent != event base $PR_BASE_SHA' "$consumer_workflow" || fail 'Reusable consumer must verify the merge candidate against the event base SHA'
grep -Fq 'check_harness_freshness.sh' "$consumer_workflow" || fail 'Reusable consumer must enforce Harness-scoped freshness against current base and stable release'
grep -Fq 'SYNC_HEAD_REF:' "$consumer_workflow" || fail 'Consumer stale scanner must receive the configured synchronization source ref'
grep -Fq 'inputs.synchronization-head-ref' "$consumer_workflow" || fail 'Consumer stale scanner must use the configured synchronization source ref'
grep -Fq 'syncHeadRef: process.env.SYNC_HEAD_REF' "$consumer_workflow" || fail 'Consumer stale scanner must validate the exact configured synchronization PR'
grep -Fq 'isExactCurrentSyncPr' "$HARNESS_ROOT/.github/scripts/notify-stale-consumer-prs.js" || fail 'Consumer stale scanner must skip only an exact current synchronization PR'
grep -Fq 'isExactCurrentSyncPr' "$HARNESS_ROOT/.github/scripts/notify-stale-harness-prs.js" || fail 'Harness stale scanner must skip only an exact current synchronization PR'
grep -Fq 'check_sync_pr_exemption.sh' "$HARNESS_ROOT/tools/harness/adapters/standard/ci.json" || fail 'Standard adapter must run exact synchronization classifier self-tests'
grep -Fq 'test_stale_pr_scanners.js' "$HARNESS_ROOT/tools/harness/adapters/standard/ci.json" || fail 'Standard adapter must run stale scanner exact-sync regression tests'
grep -Fq 'synchronization_pr=false' "$consumer_workflow" || fail 'Consumer refresh must default synchronization classification to false for non-PR events'
grep -Fq 'check_sync_pr_exemption.sh' "$HARNESS_ROOT/tools/harness/adapters/standard/ci.json" || fail 'Standard adapter must run exact synchronization classifier self-tests'
grep -Fq 'test_stale_pr_scanners.js' "$HARNESS_ROOT/tools/harness/adapters/standard/ci.json" || fail 'Standard adapter must run stale scanner exact-sync regression tests'
sync_classification_line="$(grep -nF 'check_sync_pr_exemption.sh' "$consumer_workflow" | head -n1 | cut -d: -f1 || true)"
freshness_gate_line="$(grep -nF 'check_harness_freshness.sh' "$consumer_workflow" | head -n1 | cut -d: -f1 || true)"
[[ -n "$sync_classification_line" && -n "$freshness_gate_line" ]] || fail 'Reusable consumer must classify synchronization PRs and run the freshness gate'
(( sync_classification_line < freshness_gate_line )) || fail 'Exact synchronization PR classification must precede the freshness gate'
grep -Fq 'freshness_args+=(--synchronization-pr)' "$consumer_workflow" || fail 'Exact current synchronization PRs must skip only the target-base freshness comparison'
grep -Fq -- '--synchronization-pr' "$HARNESS_ROOT/tools/harness/utilities/check_harness_freshness.sh" || fail 'Freshness utility must expose the narrow exact-sync option'
grep -Fq 'refs/remotes/origin/$PR_BASE_REF' "$consumer_workflow" || fail 'Reusable consumer CI must exclude commits already reachable from the current target branch'
grep -Fq -- '--base-ref CURRENT_BASE_REF' "$HARNESS_ROOT/tools/harness/utilities/check_pr_commits.sh" || fail 'PR commit validation must support the current target branch ref'
grep -Fq 'base_ref' "$ci_workflow" || fail 'CI must resolve the current PR target branch name'
grep -Fq 'refs/remotes/origin/$PR_BASE_REF' "$ci_workflow" || fail 'CI must exclude commits already reachable from the current target branch'
grep -Fq 'PR_NUMBER: ${{ steps.pr_context.outputs.number }}' "$ci_workflow" || fail 'CI must resolve the associated PR number for merge-tree validation'
grep -Fq 'PR_HEAD_REF: ${{ steps.pr_context.outputs.head_ref }}' "$ci_workflow" || fail 'CI must resolve the PR head branch for promotion-aware merge validation'
grep -Fq 'PR_HEAD_REF" == "dev" && "$PR_BASE_REF" == "main"' "$ci_workflow" || fail 'CI must skip internal dev merges when validating a dev-to-main promotion'
grep -Fq 'PR_HEAD_REF" == "main" && "$PR_BASE_REF" == "dev"' "$ci_workflow" || fail 'CI must skip ambiguous internal main merges when validating a main-to-dev synchronization'
grep -Fq 'refs/pull/$PR_NUMBER/merge:refs/remotes/pull/$PR_NUMBER/merge' "$ci_workflow" || fail "CI must fetch GitHub's proposed PR merge tree"
grep -Fq 'merge-tree-proposed-check.log' "$ci_workflow" || fail 'CI must validate the proposed merge tree against the current target branch'
task_commit_checker="$HARNESS_ROOT/tools/harness/utilities/check_pr_commits.sh"
commit_subject_checker="$HARNESS_ROOT/tools/harness/utilities/check_commit_message.sh"
task_commit_workflow="$HARNESS_ROOT/.ai/workflows/TASKS_AND_COMMITS.md"
grep -Fq '## Workflow improvement retrospective' "$task_commit_workflow" || fail 'Task workflow must require improvement suggestions after repeated work, mistakes or blockers'
grep -Fq 'find_unique_late_task_pair' "$commit_subject_checker" || fail 'Commit checker must accept one uniquely appended task item for a subjectless commit'
grep -Fq 'No history rewrite or per-SHA row required' "$commit_subject_checker" || fail 'Late task repair must not require history rewriting or a per-SHA row'
grep -Fq -- '--history-root "$HEAD_TASK_ROOT" --commit "$commit"' "$task_commit_checker" || fail 'PR commit validation must consult current task history only for exact-SHA reconciliation'
grep -Fq 'Historical commit mappings' "$commit_subject_checker" || fail 'Commit validation must support explicit historical task mappings'
grep -Fq 'Original request|Original task|Request' "$commit_subject_checker" || fail 'Commit validation must require non-empty original request content in task records'
grep -Fq '<[^>]+>' "$commit_subject_checker" || fail 'Commit validation must reject template-only original request placeholders'
grep -Fq 'before implementation' "$task_commit_workflow" || fail 'Task/commit workflow must require task capture and planning before implementation'
grep -Fq 'append-only task entry' "$task_commit_workflow" || fail 'Task/commit workflow must allow late append-only task repair without rewriting history'
grep -Fq 'current PR-head task history' "$task_commit_workflow" || fail 'Task/commit workflow must validate late task ownership against current PR-head history'
grep -Fq 'repair it append-only' "$task_commit_workflow" || fail 'Task/commit workflow must define append-only repair for forgotten commit metadata'
grep -Fq 'Historical commit mappings' "$task_commit_workflow" || fail 'Task/commit workflow must preserve explicit historical mappings'
grep -Fq 'task-first gate' "$HARNESS_ROOT/.ai/workflows/WORKFLOW.md" || fail 'Session workflow must enforce task-first capture before additional changes'
grep -Fq 'Historical commit mappings' "$HARNESS_ROOT/.ai/workflows/PR_REVIEW.md" || fail 'PR review must verify exact task/subtask mapping and historical reconciliation'
grep -Fq '::warning title=Legacy Harness commit validation::' "$consumer_workflow" || fail 'Warning mode must emit an explicit GitHub warning'
grep -Fq 'commit_check_mode:$commit_check_mode' "$consumer_workflow" || fail 'Revision evidence must record the selected commit-check mode'
grep -Fq -- '--arg harness_baseline "$harness_baseline"' "$consumer_workflow" || fail 'Consumer revision evidence must record the immutable Harness baseline marker'
grep -Fq 'harness_baseline:$harness_baseline' "$consumer_workflow" || fail 'Consumer revision manifest must name the baseline explicitly'
grep -Fq 'harness_current_sha:$harness_current_sha' "$consumer_workflow" || fail 'Consumer revision manifest must record the current stable Harness release'
grep -Fq -- '--arg target_current_base_sha "$current_base_sha"' "$consumer_workflow" || fail 'Consumer revision manifest must bind the current target base SHA'
grep -Fq -- '--arg harness_current_sha "$harness_current_sha"' "$consumer_workflow" || fail 'Consumer revision manifest must bind the current stable Harness SHA'
grep -Fq -- '--expected-harness-sha "$HARNESS_CURRENT_SHA"' "$consumer_workflow" || fail 'Generated pin validation must compare the gitlink with the current stable SHA'
grep -Fq "if: \${{ !cancelled() && steps.route.outputs.run == 'true' && steps.refresh.outputs.harness_current_sha != '' && (github.event_name == 'schedule' || (github.event_name == 'push' && github.ref_name == 'dev')) }}" "$consumer_workflow" || fail 'Consumer stale-PR scan must run after scheduled refresh and dev pushes after a successful scheduled refresh or dev push'
grep -Fq "if: always() && steps.checkout.outcome == 'success' && github.event_name == 'push' && github.ref == 'refs/heads/dev'" "$ci_workflow" || fail 'Harness dev-push stale-PR notifications must run despite earlier CI failures'
grep -Fq 'merge-deleter-reusable.yml' "$HARNESS_ROOT/tools/harness/utilities/check_harness_freshness.sh" || fail 'Local freshness gate must recognize merge-deleter reusable callers'
grep -Fq 'merge-deleter-reusable.yml' "$HARNESS_ROOT/.github/scripts/notify-stale-consumer-prs.js" || fail 'Scheduled freshness scanner must recognize merge-deleter reusable callers'
grep -Fq "if (branch === 'dev')" "$consumer_workflow" || fail 'Dev pushes must not be skipped when a dev-to-main promotion PR is open'
grep -Fq 'context.payload.repository.default_branch' "$consumer_workflow" || fail 'Consumer default-branch pushes must skip post-merge validation'
grep -Fq "core.setOutput('scan_only', 'true')" "$consumer_workflow" || fail 'Scheduled and dev-push maintenance must use scan-only mode'
grep -Fq "steps.route.outputs.scan_only != 'true'" "$consumer_workflow" || fail 'Scheduled and dev-push maintenance must skip expensive validation'
grep -Fq 'if [[ "$SCAN_ONLY" == true ]]' "$consumer_workflow" || fail 'Combined result must validate scan-only maintenance outcomes'
grep -Fq 'id: stale_prs' "$consumer_workflow" || fail 'Scan-only result must verify the stale-PR notification step'
grep -Fq "steps.refresh.outputs.harness_current_sha != '' && inputs.auto-update-pin" "$consumer_workflow" || fail 'Stable pin migration must run when the stable SHA resolved even if old Harness validation failed'
grep -Fq "steps.refresh.outputs.harness_current_sha != '' && (github.event_name == 'schedule'" "$consumer_workflow" || fail 'Stale consumer PR scans must run when the stable SHA resolved even if validation failed'
grep -Fq 'must include a push trigger that includes dev' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Consumer pin updater must require immediate dev-push notification coverage'
grep -Fq 'must include a pull_request trigger' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Consumer pin updater must require PR freshness validation events'
grep -Fq 'must include synchronize in pull_request types' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Consumer pin updater must require PR synchronization validation events'
grep -Fq 'const normalizedSource = source.replace' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Consumer caller validation must normalize Windows CRLF line endings'
grep -Fq 'synchronize' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical consumer caller must validate refreshed PR branches'
grep -Fq '  pull_request:' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical consumer caller must invoke CI on pull_request events'
grep -Fq 'generated Harness gitlink does not match current stable revision' "$HARNESS_ROOT/tools/harness/utilities/check_generated_pin_pr.sh" || fail 'Generated pin validator must reject a gitlink that is not the stable release'
grep -Fq 'leaves non-stable Harness workflow references' "$HARNESS_ROOT/tools/harness/utilities/check_generated_pin_pr.sh" || fail 'Generated pin validator must reject any Harness caller still pinned away from stable'
grep -Fq 'merge-deleter-reusable' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Pin updater must migrate merge-deleter reusable workflow callers'
grep -Fq 'merge-deleter-reusable' "$HARNESS_ROOT/tools/harness/utilities/check_generated_pin_pr.sh" || fail 'Pin validator must validate merge-deleter reusable workflow callers'
grep -Fq 'AGENTS.md|CLAUDE.md|GEMINI.md|INDEX.md|README.md' "$HARNESS_ROOT/tools/harness/utilities/check_harness_freshness.sh" || fail 'Harness freshness must cover every root agent entrypoint'
grep -Fq '*/AGENTS.md|*/CLAUDE.md|*/GEMINI.md' "$HARNESS_ROOT/tools/harness/utilities/check_harness_freshness.sh" || fail 'Harness freshness must cover nested agent entrypoints'
grep -Fq '(?:AGENTS|CLAUDE|GEMINI)' "$HARNESS_ROOT/.github/scripts/notify-stale-harness-prs.js" || fail 'Harness dev-push scanner must cover nested agent entrypoints'
grep -Fq 'target_current_base_sha:$target_current_base_sha' "$consumer_workflow" || fail 'Consumer revision manifest must record the current target base'
if grep -Eq '(^|[^[:alnum:]_])\$harness_version([^[:alnum:]_]|$)' "$consumer_workflow"; then fail 'Consumer workflow must not reference the removed current-version variable'; fi
grep -Fq 'uses: Aeomanate/Harness-for-free-ChatGPT/.github/workflows/consumer-ci.yml@stable' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller example must use the stable consumer workflow channel'
grep -Fq 'workflow_dispatch:' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller must dispatch validation for generated pin PRs'
grep -Fq '  push:' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller must run on push events'
grep -Fq '"**"' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller push filter must include dev for immediate stale-PR notification'
grep -Fq 'schedule:' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller must periodically refresh stable Harness pins and stale-PR checks'
for permission in 'contents: write' 'pull-requests: write' 'checks: write' 'issues: write' 'actions: write'; do
  grep -Fq "$permission" "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail "Canonical caller is missing required permission: $permission"
done
grep -Fq 'createHarnessPinUpdatePr' "$consumer_workflow" || fail 'Consumer workflow must create or update stable pin PRs'
grep -Fq 'PIN_UPDATE_BASE: ${{ inputs.pin-update-base }}' "$consumer_workflow" || fail 'Pin updater input must be passed through environment variables'
grep -Fq 'configuredBase: process.env.PIN_UPDATE_BASE' "$consumer_workflow" || fail 'Pin updater must not interpolate untrusted branch input into JavaScript'
grep -Fq "require('./' + harnessDir + '/.github/scripts/create-harness-pin-update-pr.js')" "$consumer_workflow" || fail 'Pin updater must load its helper from a validated environment path'
grep -Fq "require('./' + harnessDir + '/.github/scripts/notify-stale-consumer-prs.js')" "$consumer_workflow" || fail 'Stale scanner must load its helper from a validated environment path'
grep -Fq '!cancelled() && steps.route.outputs.run' "$consumer_workflow" || fail 'Stale callers must still create migration PRs after the stable revision is resolved'
grep -Fq 'createWorkflowDispatch' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Generated pin PR branches must receive their own CI dispatch'
grep -Fq 'scheduledCallerFound' "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.js" || fail 'Consumer pin updater must require at least one scheduled caller'
grep -Fq 'check_generated_pin_pr.sh' "$consumer_workflow" || fail 'Generated pin PRs must be restricted to gitlink and stable caller changes'
grep -Fq 'notifyStaleConsumerPrs' "$consumer_workflow" || fail 'Scheduled consumer CI must notify stale open PRs'
grep -Fq 'notifyStaleHarnessPrs' "$ci_workflow" || fail 'Harness dev pushes must notify stale Harness PRs'
grep -Fq 'advance_stable_tag.sh' "$release_workflow" || fail 'Stable publisher must advance the mutable stable channel after release publication'
grep -Fq 'Harness freshness failure and context refresh' "$HARNESS_ROOT/.ai/workflows/WORKFLOW.md" || fail 'Agent workflow must require rereading and applying changed instructions after a stale check'
grep -Fq '# with:' "$HARNESS_ROOT/tools/harness/integration/workflows/target-ci.yml.example" || fail 'Canonical caller example must keep optional inputs optional'
if grep -Fq 'Consumer must call the reusable workflow from @main' "$consumer_workflow"; then fail 'Consumer CI must respect the caller-selected workflow ref'; fi
release_workflow="$HARNESS_ROOT/.github/workflows/publish-version.yml"
grep -Fq "pull-requests: write" "$release_workflow" || fail "Stable publisher must be able to pause dev-targeted feature PRs"
grep -Fq "Pause dev feature PRs until stable synchronization" "$release_workflow" || fail "Main promotion pushes must pause ready dev feature PRs"
grep -Fq "id: checkout" "$release_workflow" || fail "Stable-promotion pause step must be guarded by the checkout outcome"
grep -Fq "pauseDevFeaturePullRequests" "$release_workflow" || fail "Release publisher must invoke the dev feature PR pause helper"
grep -Fq "github.ref == 'refs/heads/main'" "$release_workflow" || fail "Only stable main pushes may pause dev feature PRs"
publisher_step_line="$(grep -nF 'run: bash tools/harness/utilities/publish_version.sh' "$release_workflow" | cut -d: -f1)"
pause_step_line="$(grep -nF 'Pause dev feature PRs until stable synchronization' "$release_workflow" | cut -d: -f1)"
[[ -n "$publisher_step_line" && -n "$pause_step_line" && "$pause_step_line" -gt "$publisher_step_line" ]] || fail "Dev PR pause must run after stable release publication"
grep -Fq 'branches: [main, dev]' "$release_workflow" || fail 'Harness release publisher must run only on main and dev'
grep -Fq 'publish_version.sh' "$release_workflow" || fail 'Harness release publisher must invoke the canonical version tool'
grep -Fq 'GH_TOKEN: ${{ github.token }}' "$release_workflow" || fail 'Harness release publisher must authenticate GitHub Release creation'
publisher_script="$HARNESS_ROOT/tools/harness/utilities/publish_version.sh"
grep -Fq 'refs/tags/' "$publisher_script" || fail 'Release publisher must publish immutable tag refs'
grep -Fq 'verify_initial_tag' "$publisher_script" || fail 'Release publisher must verify immutable historical tag 1.0'
grep -Fq 'ensure_release "$version" true' "$publisher_script" || fail 'Every counted dev merge must create its GitHub pre-release immediately'
if grep -Fq 'defer GitHub pre-release' "$publisher_script"; then fail 'Dev pre-release publication must not be deferred until main'; fi
if grep -Eq 'push .*refs/heads|git add VERSION|commit_version' "$publisher_script"; then fail 'Release publisher must never write protected branch refs or VERSION commits'; fi
version_workflow="$HARNESS_ROOT/.github/workflows/version-check.yml"
grep -Fq 'test_versioning.sh' "$version_workflow" || fail 'Hosted version workflow must execute release lifecycle tests'
grep -Fq '  push:' "$version_workflow" || fail 'Version lifecycle tests must run on branch pushes'
grep -Fq "      - '!main'" "$version_workflow" || fail 'Version checks must not run on stable main pushes'
grep -Fq 'types: [ready_for_review]' "$version_workflow" || fail 'Version PR validation must run only when a PR becomes ready'
grep -Fq "if: github.event_name == 'pull_request' || steps.pr_context.outputs.number != ''" "$version_workflow" || fail 'Baseline VERSION comparison must run on associated pushes and ready PR events'
grep -Fq 'github.paginate(github.rest.pulls.list' "$version_workflow" || fail 'Version checks must resolve the associated PR on branch pushes'
grep -Fq 'pull-requests: read' "$version_workflow" || fail 'Version PR resolution requires pull-request read permission'
format_check_condition="        if: always() && steps.checkout.outcome == 'success' && steps.pr_context.outputs.number != ''"
format_check_count="$(grep -Fxc -- "$format_check_condition" "$ci_workflow" || true)"
[[ "$format_check_count" == 2 ]] || fail 'Commit-message and PR-body format checks must run on associated pushes and ready events, not initial PR opens'
grep -Fq 'github.rest.pulls.list' "$ci_workflow" || fail 'Push validation must resolve its associated PR through the GitHub API'
grep -Fq 'fs.writeFileSync(bodyFile' "$ci_workflow" || fail 'Push validation must retrieve the associated PR body'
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
grep -Fq 'types: [ready_for_review, edited]' "$ci_workflow" || fail 'PR format validation must run on ready-for-review and edited events only'
grep -Fq "(github.event.action != 'edited' || !github.event.changes.body || github.event.changes.title || github.event.changes.base)" "$ci_workflow" || fail 'Only body-only PR edits may skip full repository checks'
grep -Fq "github.event.action == 'edited' && github.event.changes.body && !github.event.changes.title && !github.event.changes.base && 'success' || steps.full_checks.outcome" "$ci_workflow" || fail 'Body-only PR edits must not fail on the intentionally skipped full-check step'
grep -Fq "if: github.event_name != 'pull_request' || github.event.action != 'synchronize' || github.event.pull_request.head.repo.full_name != github.repository || github.event.pull_request.head.ref == 'main' || github.event.pull_request.head.ref == 'dev'" "$ci_workflow" || fail 'Skip duplicate synchronize jobs only when a matching push run exists; preserve main/dev PR synchronization and fork coverage'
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
grep -Fq 'merge-deleter-reusable.yml@stable' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must document the reusable workflow'
merge_deleter_example="$HARNESS_ROOT/tools/harness/integration/workflows/merge-deleter.yml.example"
[[ -f "$merge_deleter_example" ]] || fail 'Consumer merge-deleter example is missing'
grep -Fq 'types: [closed]' "$merge_deleter_example" || fail 'Consumer merge-deleter example must listen only for PR closure'
grep -Fq 'merge-deleter-reusable.yml@stable' "$merge_deleter_example" || fail 'Consumer merge-deleter example must call the reusable workflow'
grep -Fq 'protected_branches:' "$merge_deleter_example" || fail 'Consumer merge-deleter example must configure protected branches'
grep -Fq 'types: [closed]' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must show the close-only trigger'
grep -Fq 'protected_branches:' "$HARNESS_ROOT/tools/harness/integration/README.md" || fail 'Consumer guide must expose protected branches'
command -v node >/dev/null 2>&1 || fail 'Node.js is required for merge-deleter tests'
node --test "$HARNESS_ROOT/.github/scripts/merge-deleter.test.js"
node --test "$HARNESS_ROOT/.github/scripts/check-dev-release-table.test.js"
node --test "$HARNESS_ROOT/.github/scripts/pause-dev-feature-prs.test.js"
[[ -f "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.test.js" ]] || fail 'Harness pin updater regression tests are missing'
[[ -f "$HARNESS_ROOT/.github/scripts/notify-stale-consumer-prs.test.js" ]] || fail 'Consumer freshness scanner regression tests are missing'
node --test "$HARNESS_ROOT/.github/scripts/create-harness-pin-update-pr.test.js"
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
grep -Fq 'check_dev_sync_complete.sh' "$ci_workflow" || fail 'CI must run the development synchronization gate'
grep -Fq "steps.pr_context.outputs.base_ref == 'dev'" "$ci_workflow" || fail 'Development synchronization gate must run for PRs targeting dev'
grep -Fq 'DEV_SYNC_GATE_OUTCOME' "$ci_workflow" || fail 'Development synchronization gate must contribute to the final CI result'
grep -Fq "steps.pr_context.outputs.base_ref == 'dev' && steps.dev_sync_gate.outcome || 'success'" "$ci_workflow" || fail "A skipped synchronization gate must be neutral outside dev-targeted PRs"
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
