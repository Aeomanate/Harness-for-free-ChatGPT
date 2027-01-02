# Dev-only merge routing and branch cleanup

## Original request

"Ensure the latest `main` clearly documents the existing flow for deleting stale and merged branches, so I do not need to repeat the procedure. Verify every branch's commits are already merged and that deletion is safe. If work is not merged, review the branch, create a PR to `dev`, and fix issues until none remain. Make the same procedure obvious in the Harness. Also prohibit feature merges directly into `main`; all implementation merges must go through `dev`."

## Severity

Substantial

## Priority

P1 - Prevents bypass of the integration branch and makes routine branch cleanup safe and repeatable.

## Context and constraints

- Harness topology is `main <- dev <- feature branches`.
- All implementation, maintenance and cleanup PRs target `dev`; no feature or task branch may target `main`.
- The only permitted PR into `main` is a release-promotion PR whose head is the exact current `dev` head. The separate exact-current `main` → `dev` synchronization PR remains permitted.
- No direct commits or pushes to `main` or `dev`; long-lived branches remain protected.
- Preserve every unmerged or uncertain branch. Never delete a branch based on age, inactivity or naming.
- Use the existing disposable-sink PR plus GitHub delete-after-merge and merge-deleter lifecycle. Never manufacture commits or delete refs directly.
- If a branch has no commits unique against `dev`, choose a disposable sink base at a real ancestor before the branch's historical commits, so the cleanup PR has a real commit range without changing retained branches.
- Do not merge cleanup sink contents into `main` or `dev`.
- Follow the repository's mandatory task-first, commit, PR and validation workflows.

## Acceptance criteria

- Root README links directly to the canonical branch-cleanup procedure and states the allowed merge routes.
- The canonical workflow gives a complete, repeatable procedure for branch inventory, ancestry/PR review, safe cleanup, disposable sinks, auto-delete verification and handling of unmerged branches.
- CI rejects every PR targeting `main` unless it is from the exact current `dev` head; the exact current `main` → `dev` synchronization remains valid.
- The active `MainProtect` ruleset requires the `CI / validate` status check for both `main` and `dev`, so a failed routing gate cannot be bypassed by merging.
- Regression tests cover feature-to-main rejection, stale or non-current `dev` promotion rejection, exact-current `dev` promotion acceptance, exact-current `main` synchronization acceptance and normal feature-to-dev synchronization requirements.
- Workflow contract checks require the gate to run on both `dev` and `main` PR bases and aggregate its outcome as a required CI result.
- All authored changes are reviewed and fully validated on the exact PR head before promotion.
- The change reaches `main` only through a `dev` → `main` release-promotion PR, followed by `main` → `dev` synchronization.

## Subtasks

- [x] Capture request and plan | Record scope, routing constraints and acceptance criteria.
- [x] Clarify cleanup entrypoint | Link the canonical procedure from README and explain the complete safe branch workflow.
- [x] Enforce dev-only feature merges | Reject PRs to main unless the source is the exact current dev head.
- [x] Add routing regression tests | Cover allowed and forbidden PR base/head combinations.
- [x] Correct stale-promotion fixture | Advance the fixture dev ref before asserting stale promotion rejection.
- [x] Validate workflow contract | Require gate invocation and result aggregation for both protected targets.
- [x] Require MainProtect CI status | Add `validate` as a required status check for both protected branches.
- [x] Audit and retire safe stale branches | Prove ancestry and PR ownership before disposable-sink cleanup.
- [x] Review and validate exact PR head | Fix all actionable issues and pass full validation.
- [x] Promote through dev only | Merge implementation to dev, promote only the exact dev head, then synchronize main back to dev.

## Pull-request allocation

- Initial branch-routing enforcement: [PR #136](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/136), targeting `dev`.
- Connector-driven cleanup event support: [PR #170](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/170), targeting `dev`.
- Trusted connector cleanup fallback: [PR #193](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/193), merged to `dev`, promoted by [PR #195](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/195), then synchronized by [PR #196](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/196).
- Cleanup-sink and maintenance-merge clarifications: [PR #150](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/150), targeting `dev`.

## Follow-up finding - zero-file-diff cleanup sink PRs

**Finding (2026-12-26):** The final cleanup-sink step can be misunderstood when the sink tree matches the retained branch. GitHub accepts a PR with zero changed files when the sink still has a unique merge commit ahead of the retained branch; closing that PR unmerged triggers the close-event merge-deleter. This was verified with the refresh-helper cleanup.

### Scope and constraints

- Make the zero-file-diff case explicit in the canonical branch-cleanup procedure.
- Require at least one real commit ahead of the retained branch; never manufacture a commit.
- Close the final sink PR unmerged and verify that the close-event merge-deleter deletes the sink.
- If no commit is ahead and GitHub refuses a PR, stop and report; do not delete refs directly.

### Subtasks

- [x] Capture zero-diff cleanup finding | Record verified behavior and the no-manufactured-commit constraint.
- [x] Capture zero-diff cleanup behavior | Record the verified behavior under the exact authored commit label.
- [x] Clarify zero-diff sink retirement | Explain the final sink PR when its file diff is empty.
- [x] Clarify maintenance-only merge exceptions | Separate branch refresh merges and cleanup sinks from code integration.

## Follow-up finding - required check context casing

**Finding (2026-12-26):** The active `MainProtect` ruleset requires the exact status context `validate`, but the workflow job was named `validate`. GitHub therefore does not recognize the successful job as the required check and blocks an otherwise green PR merge.

### Scope and constraints

- Keep the workflow job ID `validate` so existing `needs: validate` references remain unchanged.
- Set its display name to `Validate` so the emitted check context is exactly `validate`.
- Update all canonical documentation to use the exact required context name.
- Add a workflow-contract assertion that protects the display-name casing.
- Do not weaken or remove the active `MainProtect` required status check.

### Acceptance criteria

- The `CI` workflow emits the exact required check context `validate`.
- The workflow-contract test rejects a casing mismatch.
- A refreshed PR to `dev` passes the required check and can merge.
- A refreshed dev-to-main promotion PR passes the same required check before stable promotion.

### Subtasks

- [x] Capture required-check mismatch | Record exact ruleset and workflow context evidence.
- [x] Align required CI check name | Rename only the job display name and update canonical docs.
- [x] Guard required check context | Add a regression assertion for exact workflow/job naming.
- [x] Verify protected merge gate | Confirm active MainProtect requires `validate` on main and dev; exact-head PR checks passed.


## Follow-up finding - final stale branch audit (2026-12-27)

The current branch inventory has no open PRs and only two non-retained branch refs. Both source PRs are closed unmerged; their remaining commits were checked against the exact current `dev` implementation before cleanup.

| Source branch | Closed PR | Unique commits | Disposition |
|---|---:|---:|---|
| `P0-0-manual-harness-refresh-current-dev` | [#144](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/144) | 3 | Superseded by [#155](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/155). Current `dev` contains the manual exact-dev pin gate, no automatic pin-update path, the dev-first recovery procedure and the corresponding behavior tests/task history. |
| `P0-2-load-consumer-ci-event-router-source` | [#161](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/161) | 6 | Superseded by [#163](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/163). The old branch checks out via `github.workflow_sha`; current `dev` checks out the exact reusable workflow via `job.workflow_sha` and loads the helper from `.harness-workflow`. The missing-helper defect and correction are recorded in the canonical P0-1 task. |

The unmerged commits do not contain a unique implementation still needed by `dev`; do not reopen or merge the obsolete PR heads. The separate consumer-side manual pin refresh remains tracked in the P0-0 task and is not part of these Harness branch-retirement merges.

Repository safeguards were checked: `delete_branch_on_merge` is enabled; active `MainProtect` covers `main` and `dev` and requires the exact `validate` check; the close-event merge-deleter refuses forks, protected branches, branches still used by another open PR and refs whose heads changed. Use one disposable sink per source, based on a real ancestor immediately before its first unique commit. Merge source into sink only to trigger source auto-delete; close the final sink PR unmerged to trigger sink deletion. Never merge either sink into `main` or `dev`, and verify each exact ref disappears.

### Subtasks

- [x] Recheck remaining stale branch ownership | Compare every unique commit and PR reference with current dev.
- [x] Retire superseded source branches | Merge each verified source into its disposable sink.
- [x] Retire cleanup sinks | Close final sink PRs unmerged and verify merge-deleter deletion.
- [x] Verify final repository state | Confirm only main and dev remain and retained heads are unchanged.


## Follow-up finding - low-trust issue-close cache access (2026-12-27)

The new `issues.closed` trigger calls a reusable workflow with write permissions. Actionlint correctly rejects the caller while its cache access remains unrestricted for this low-trust event. Explicitly disable cache access on the caller job; retain the existing least-privilege token permissions and deletion safeguards.

### Subtasks

- [x] Restrict issue-close cache access | Disable cache access for the low-trust issue-close caller.
- [x] Revalidate workflow and deletion behavior | Pass actionlint and both PR-close/issue-close behavior tests.

## Follow-up finding - connector-driven PR closure (2026-12-27)

Closing final sink PRs through the GitHub Connector records an issue-level `closed` event but does not start the existing `pull_request.closed` merge-deleter workflow. The sink refs therefore remain present. The reusable deleter must retain its issue-close support and add an explicit `/delete-branch` comment fallback for connector-driven closures, while ignoring ordinary issues, unrecognized comments and untrusted authors and preserving all existing same-repository, protected-branch, open-PR and exact-head safeguards.

### Subtasks

- [x] Support connector-driven PR close events | Handle issue-close events for PRs without processing ordinary issues.
- [x] Test both closure paths | Cover pull-request and issue events plus every existing deletion safety gate.
 > [x] Add guarded connector cleanup command | Accept exact `/delete-branch` comments on closed PRs only from trusted repository collaborators.
- [x] Retire final cleanup sinks | Close the sinks, issue the explicit command if needed and verify exact refs are removed by merge-deleter.



## Follow-up finding - connector closure needs an explicit cleanup trigger (2026-12-27)

Closing a cleanup PR through the GitHub Connector records the issue as closed but does not dispatch the `pull_request.closed` workflow event; the existing `issues.closed` trigger also did not start a run for the closed PR. Keep automatic deletion on normal PR-close events, and add a guarded owner/member slash-command fallback for connector-driven cleanup.

### Acceptance criteria

- A trusted repository collaborator can comment exactly `/delete-branch` on a closed PR to request the same guarded branch deletion.
- Ordinary issue comments, unrecognized commands, unauthorized commenters, and open PRs never delete branches.
- Existing same-repository, protected-branch, open-PR, exact-head and already-absent safeguards remain unchanged.
- The workflow can be triggered by `issue_comment.created` and the command is covered by behavior tests.

### Subtask

> [x] Add guarded connector cleanup command | Handle `/delete-branch` comments on closed PRs with trusted-author and existing deletion safeguards.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 2eb232e01ac15153e1514067ab1dc304d5774d5b | Dev-only merge routing and branch cleanup | Restrict issue-close cache access | The implementation commit omitted task-linked subject metadata; preserve it without rewriting history. |
| 23439dd67d1a4dc9dd6d7232354307b07814ac7f | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| ab8866cf4a7f6e8abb6f4d91778f515f5c351cc7 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 5fd40fba5f46332e57d016f73bc3dd57ff66e572 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 60d4f2c29360424b40e42c4fe23a8c7e75d72650 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 2e7893ac0f19d6b56618285fa313a4b10f771c6e | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 67636d58223e9261b194d7add78534343eb6378c | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| b22b634f4b6a497627a2d64e6263853d4deda820 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 83c3c60a7ca0eb3add9b995529cb0a7faf7ae973 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| e2cf62c8fcaf2ef61ce4252847986ebc0056781f | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 90b9f487d94f2b414f3cd95a1cc62b7e73617d11 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 205311a4ac0178768550d7a478f2ec656072f55c | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 1e27ac45b3cf0e7e8615ccf9b6e3d50146dce6d7 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| bef33526c1bd410775f3f82f489c54dcc1a5994b | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| c5e7d52110575fb6962ffdb43ffd4f43cc21943b | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 598b542d9a12fcd43d17701a3371b0c781783107 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| a31cc83555aa7610f71322c9194b18a2bcad34d6 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 8640106416115890466122e443e40a59590e4edb | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 53059c22172efb441a13f5e3263f2f99dd38bd5f | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 292064740c81f96e0eeb7a43aa7caf94e0b8f050 | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| 072f1c38b608a0f49c5d3408a1eb728bb99962fc | Dev-only merge routing and branch cleanup | Add guarded connector cleanup command | The commit tree contained duplicate task labels; this exact SHA maps it to the single canonical current item. |
| f703e76e026d2c5d06d4ff915b9eb0e3380493b1 | Dev-only merge routing and branch cleanup | Retire residual PR #204 restoration branch | Preserve the existing record commit whose subject omitted the required colon/detail separator; do not rewrite history. |


## Follow-up finding - explicit connector cleanup command (2026-12-27)

The GitHub Connector can close a cleanup PR without starting either the `pull_request.closed` or `issues.closed` cleanup workflow. A trusted collaborator therefore needs an explicit, auditable fallback on the already-closed PR. Accept only an exact newly-created `/delete-branch` comment from an owner, member or collaborator; resolve the PR again and run the same protected-branch, same-repository, open-PR and exact-head safeguards. Ordinary/edited comments, untrusted authors, ordinary issues and open PRs must not delete anything.

### Subtasks

- [x] Add guarded connector cleanup command | Accept exact `/delete-branch` comments on closed PRs only from trusted repository collaborators.
- [x] Plan explicit branch deletion trigger | Capture the connector-triggered cleanup fallback before implementation.
- [x] Delete closed-PR heads only on trusted request | Implement exact-command and trusted-author checks before deletion.
- [x] Require newly created trusted command comments | Ignore edited comments and require owner/member/collaborator association.
- [x] Cover edited-comment no-op | Verify edited comments never initiate deletion.
- [x] Wire issue-comment trigger and validate consumer setup | Add the trigger to the Harness caller and consumer example.
- [x] Group event conditions explicitly | Make the reusable workflow event guard unambiguous.
- [x] Match close-event guard check to implementation | Align the workflow contract with the event guard.
- [x] Restrict reusable cache access for issue comments | Set the low-trust reusable-workflow cache mode to none.
- [x] Capture explicit comment fallback plan | Record the acceptance criteria and cleanup lifecycle.
- [x] Remove duplicate cache restriction | Keep one cache-mode declaration in the consumer example.
- [x] Keep behavior tests authoritative | Remove source-text presence checks; rely on behavior tests and actionlint.
- [x] Refresh branch with latest dev | Merge the exact current dev head without overlapping file changes.
- [x] Validate cleanup command behavior and caller workflow | Pass focused behavior tests, actionlint, workflow contract and full CI on the current dev base.
- [x] Retire final cleanup sinks | Close both sink PRs unmerged and verify exact refs are removed by merge-deleter.
- [x] Verify final repository state | Confirm only main and dev remain and retained heads are unchanged.



## Final verification - branch cleanup completed (2026-12-27)

The two superseded source branches and their disposable cleanup sinks have been retired. PRs #190 and #191 were closed unmerged; trusted `/delete-branch` requests ran the main-branch merge-deleter, which removed both exact sink refs. The final repository inventory contains only `main` and `dev`, with no open PRs. The stable release 1.23.0 is on main; the required main-to-dev synchronization is complete and did not create a sync-only development release.

### Subtask

- [x] Record verified cleanup completion | Mark the final source/sink retirement and exact branch inventory checks complete.


## Follow-up finding - residual PR #204 restoration branch cleanup (2026-12-28)

A final branch inventory after closing the release-consolidation proposal found one additional same-repository branch, `P1-1-restore-pr204-release-ledger-merge`. It contained one unique merge commit whose tree matched current `dev`; all useful changes were already reachable from `dev`, and no open PR referenced the branch. The repository's `delete_branch_on_merge` setting was enabled.

The source was retired without touching retained history. A disposable sink was created at the source merge commit's real second parent, which exposed an existing six-commit range. PR #207 merged the source into that sink only; GitHub automatically deleted the source branch. The sink then stood two commits ahead of `dev` with zero changed files. PR #208 was closed unmerged, and the close-event merge-deleter completed successfully and removed the sink. The trusted `/delete-branch` fallback was also issued for connector reliability; it did not alter the result.

The final inventory contains only protected `main` and `dev`. Both retained branch heads are unchanged, no cleanup content was merged into either, and no open PR remains.

### Subtask

- [x] Retire residual PR #204 restoration branch | Verify source ancestry and PR ownership, retire it through a disposable sink, remove the sink through the guarded merge-deleter, and verify retained branch heads.
