# Fix consumer CI event routing

## Original request

> Continue automatically. Checks, fixes and merges.

## Severity

Substantial

## Priority

P0 — The newly merged reusable consumer workflow fails at its event-routing step with a JavaScript syntax error. This prevents consumer validation from reaching freshness, baseline or target checks.

## Problem and evidence

The reusable workflow's inline routing script contains an incorrectly escaped regular-expression literal in branch extraction. A real Klawing consumer run fails with `SyntaxError: Invalid regular expression flags` before checkout or validation.

The existing unit tests cover `routeConsumerCi` but do not execute the inline GitHub-script event-routing path, so the defect passed the Harness PR checks.

## Scope and constraints

- Move event routing and associated-PR lookup into a testable Node helper.
- Keep the existing routing policy: dev pushes and scheduled events are scan-only; default-branch pushes are skipped; feature pushes with an open PR are skipped as duplicates; standalone feature pushes and PR events validate.
- Match only same-repository open PRs when suppressing duplicate feature pushes.
- Fail closed when the read-only PR lookup fails.
- Keep workflow permissions read-only for contents and pull requests; retain only required checks/issues write permissions.
- Do not mutate PR draft/ready state, create pin-update PRs, or change Harness pin policy.
- Update the Klawing consumer only after this fix is merged to Harness dev.

## Acceptance criteria

- The reusable workflow route step delegates to a helper with no inline branch-parsing regex.
- Behavior tests exercise the full event-routing path with mocked GitHub API responses.
- Tests cover dev push, scheduled scan, default-branch push, standalone feature push, feature push with same-repository open PR, fork PR, PR event, and API lookup failure.
- The behavior tests run in both fast and full adapter suites.
- Harness workflow-definition checks and exact-head CI pass.

## Subtasks

- [x] Capture event-router failure | Record the exact consumer CI syntax failure and scope.
- [x] Extract event routing helper | Move branch parsing and PR lookup out of inline workflow script.
- [x] Record PR allocation | Link the active draft PR before exact-head validation.
- [x] Test complete event routing | Cover push, PR, schedule, fork and API failure behavior.
- [x] Run event-router tests in CI | Include the new behavior suite in fast and full adapters.
- [x] Validate reusable workflow | Pass workflow checks and exact-head Harness validation.
- [x] Revalidate PR body after correction | Ensure the final five-section PR body passes the format gate.
- [x] Resume final push validation | Wait for the superseded concurrent run to finish before validating the latest task-record head.
- [x] Separate push and PR concurrency groups | Prevent same-repository PR synchronize events from cancelling commit-owned push validation.
- [x] Merge fix to dev | Merge only after all exact-head checks pass.
- [x] Load reusable workflow source before event routing | Make the helper available before target checkout in consumer workspaces.

## PR allocation

- Title: `P0 - Fix consumer CI event routing`
- Branch: `P0-1-fix-consumer-ci-event-routing`
- Base: `dev`
- PR #160: [initial event-router implementation](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/160).
- PR #163: [load helper from the exact Harness checkout](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/163).
- Exact-head full validation passed before the task-status update.



## Follow-up finding — reusable workflow helper unavailable in consumer workspace

**Observed defect:** Harness PR #160 moved event routing into `.github/scripts/route-consumer-ci-event.js`, but the reusable consumer workflow required that path before checking out the Harness workflow repository. In a real Klawing consumer run, the path resolved inside the consumer workspace and failed with `MODULE_NOT_FOUND`; target checkout and all later validation steps were skipped.

**Impact:** The Harness repository's own CI passed because its workflow source was already checked out. Unrelated consumers do not have Harness's `.github/scripts` directory, so their reusable CI could fail before any validation.

**Correction scope:** Check out the exact reusable workflow repository and `job.workflow_sha` into a dedicated temporary workspace path before event routing. Load the helper from that checkout, with checkout credentials disabled. Keep target checkout and all target-controlled commands after the routing decision.

**Acceptance:**
- The reusable workflow source checkout is pinned to `job.workflow_sha` and uses no persisted credentials.
- The route step loads the helper from the Harness source checkout, not the consumer workspace.
- The later target checkout remains after routing and may clean the temporary source checkout.
- A real consumer without a Harness-owned `.github/scripts` directory passes the route step and proceeds to freshness and validation.
