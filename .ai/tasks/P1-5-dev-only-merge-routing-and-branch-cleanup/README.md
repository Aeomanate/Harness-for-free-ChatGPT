# Dev-only merge routing and branch cleanup

## Original request

"Ensure the latest `main` clearly documents the existing flow for deleting stale and merged branches, so I do not need to repeat the procedure. Verify every branch's commits are already merged and that deletion is safe. If work is not merged, review the branch, create a PR to `dev`, and fix issues until none remain. Make the same procedure obvious in the Harness. Also prohibit feature merges directly into `main`; all implementation merges must go through `dev`."

## Severity

Substantial

## Priority

P1 — Prevents bypass of the integration branch and makes routine branch cleanup safe and repeatable.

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
- [x] Require MainProtect CI status | Add `CI / Validate` as a required status check for both protected branches.
- [x] Audit and retire safe stale branches | Prove ancestry and PR ownership before disposable-sink cleanup.
- [x] Review and validate exact PR head | Fix all actionable issues and pass full validation.
- [ ] Promote through dev only | Merge the feature PR to dev, promote dev to main, then synchronize main back to dev.

## Pull-request allocation

- Initial branch-routing enforcement: [PR #136](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/136), targeting `dev`.
- Cleanup-sink and maintenance-merge clarifications: [PR #150](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/150), targeting `dev`.

## Follow-up finding — zero-file-diff cleanup sink PRs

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

## Follow-up finding — required check context casing

**Finding (2026-12-26):** The active `MainProtect` ruleset now requires the exact status context `CI / Validate`, but the workflow job is named `validate`. GitHub therefore does not recognize the successful job as the required check and blocks an otherwise green PR merge.

### Scope and constraints

- Keep the workflow job ID `validate` so existing `needs: validate` references remain unchanged.
- Set its display name to `Validate` so the emitted check context is exactly `CI / Validate`.
- Update all canonical documentation to use the exact required context name.
- Add a workflow-contract assertion that protects the display-name casing.
- Do not weaken or remove the active `MainProtect` required status check.

### Acceptance criteria

- The `CI` workflow emits the exact required check context `CI / Validate`.
- The workflow-contract test rejects a casing mismatch.
- A refreshed PR to `dev` passes the required check and can merge.
- A refreshed dev-to-main promotion PR passes the same required check before stable promotion.

### Subtasks

- [x] Capture required-check mismatch | Record exact ruleset and workflow context evidence.
- [ ] Align required CI check name | Rename only the job display name and update canonical docs.
- [ ] Guard required check context | Add a regression assertion for exact workflow/job naming.
- [ ] Verify protected merge gate | Confirm GitHub reports `CI / Validate` successful on refreshed PRs.
