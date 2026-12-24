- [x] Review workflow and checker integration |- [x] Add generic-label mismatch regression test |- [x] Define canonical validation-evidence lifecycle |# Prevent validation evidence from invalidating validated commits

## Original request

"Agree. Make the pr for harness and continue obvious work"

The user agreed to prevent validation-evidence updates from creating commits that invalidate the validation they record, and requested a Harness pull request.

## Problem

Appending a CI run result to a task README after validation creates a new commit and triggers CI again. If that evidence-only commit uses a generic maintenance subject or mismatched task label, the new validation fails; the evidence update also makes the previously recorded validation stale.

## Scope and constraints

- Keep the exact task-to-commit enforcement; do not weaken it.
- Do not rewrite existing commits or replace consumer PR histories.
- Keep validation run details in immutable CI reports/artifacts and link the latest relevant run from the PR body.
- Task records own scope, decisions and implementation progress; do not turn them into a per-run CI log.
- Do not introduce automatic commits, background evidence writers or new compatibility paths.

## Dependencies

- Existing task/commit mapping rules in `.ai/workflows/TASKS_AND_COMMITS.md`.
- Existing commit-message checker self-test and standard Harness CI adapter.

## Acceptance criteria

- The workflow explicitly prevents post-validation evidence-only task commits from creating a self-invalidating CI loop.
- The canonical evidence owner and PR handoff are unambiguous.
- A regression test reproduces the exact generic-label mismatch and proves it is rejected, while the exact task label passes.
- Existing commit mapping remains enforced; no bypass or warning-only exception is added.
- Harness fast checks and version validation pass on the PR head.

## Subtasks

- [x] Capture validation-evidence lifecycle task | Record scope, constraints, dependencies and acceptance criteria.
- [ ] Define canonical validation-evidence lifecycle | Keep per-run evidence out of task-only commits and link immutable CI reports from PRs.
- [ ] Add generic-label mismatch regression test | Reproduce the failed evidence-only commit and assert strict rejection.
- [ ] Review workflow and checker integration | Confirm existing CI invokes the regression test without extra hosted runs.
- [ ] Validate and hand off Harness PR | Run focused checks, exact-head fast CI and version validation.
