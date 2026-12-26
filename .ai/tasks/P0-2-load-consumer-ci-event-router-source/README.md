# Load Harness event router from pinned workflow source

## Original request

> Continue automatically. Checks, fixes and merges.

## Severity

Substantial

## Priority

P0 — The consumer CI route step cannot load the event helper from the reusable-workflow runner's working directory. This blocks all consumer validation before target checkout.

## Problem and evidence

Harness PR #160 moved event routing into `.github/scripts/route-consumer-ci-event.js` and updated the reusable workflow to require that file. The helper is stored in the Harness repository, but a reusable workflow runs in the consumer's runner workspace and does not automatically check out its own source repository.

A real Klawing PR run passes the local exact-current-dev gate and then fails with `Cannot find module .../.github/scripts/route-consumer-ci-event.js`.

## Scope and constraints

- Check out the Harness repository source at the exact reusable-workflow revision, `github.workflow_sha`, before the route step.
- Load the event helper from that checked-out source directory.
- Keep the helper and its unit tests in the Harness repository.
- Do not use mutable branch or tag refs for the helper checkout.
- Do not change event-routing behavior, consumer pin policy, automatic-update policy, PR readiness ownership, or CI trigger policy.
- Keep the checkout read-only and remove credentials after checkout.

## Acceptance criteria

- The route step loads the helper from the exact Harness workflow SHA.
- No module-resolution failure occurs in the real Klawing consumer PR.
- Event-routing behavior tests continue to pass in fast and full adapter suites.
- Harness workflow-definition checks and exact-head full CI pass.
- Klawing PR #7 completes the route step after manually refreshing its gitlink and callers to this PR's merge commit.

## Subtasks

- [x] Capture source-loading failure | Record the missing-helper failure from the real consumer run.
- [x] Check out exact Harness workflow source | Fetch the Harness repository at `github.workflow_sha` before routing.
- [x] Load helper from pinned checkout | Require the event helper from the checked-out Harness source directory.
- [x] Record PR allocation | Link the active draft PR before exact-head validation.
- [x] Record exact task ownership | Add a SHA mapping for the ambiguous PR-allocation commit.
- [x] Restore canonical PR allocation label | Keep the SHA mapping attached to an existing task item.
- [ ] Validate helper and workflow | Pass behavior tests and workflow-definition checks.
- [ ] Verify consumer route end to end | Confirm Klawing PR #7 reaches checkout and validation without module errors.
- [ ] Merge fix to dev | Merge only after all exact-head checks pass.

## PR allocation

- Title: `P0 - Load Harness event router from pinned workflow source`
- Branch: `P0-2-load-consumer-ci-event-router-source`
- Base: `dev`
- PR: [#161](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/161)
- Draft until exact-head validation passes.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 158e08dcebcb39fa9bfc9ab45722608f50134ea5 | Load Harness event router from pinned workflow source | Record PR allocation | The generic PR-allocation label also appears in another task; this commit updates the PR link for this task. |
