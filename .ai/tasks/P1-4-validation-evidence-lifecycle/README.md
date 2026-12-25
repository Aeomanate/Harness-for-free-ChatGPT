# Prevent validation evidence from invalidating validated commits

## Original request

"Agree. Make the pr for harness and continue obvious work"

The user agreed to prevent validation-evidence updates from creating commits that invalidate the validation they record, and requested a Harness pull request.

## Classification

- Severity: **Substantial** — changes the authoritative commit/evidence lifecycle.
- Priority: **P1** — prevents repeatable CI failures and protects the task-to-commit integrity gate.

## PR allocation

- Harness PR: [#108](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/108), targeting `dev`.
- Consumer follow-up: Docs PRs #14 and #15 remain separate; preserve their histories and use the existing task-mapping repair path only if needed.

## Problem

Appending a CI run result to a task README after validation creates a new commit and triggers CI again. The two failing Docs commits used a subject with a task title and label but omitted the required colon and detail (`[Task and CI evidence] Record final exact-head validation`); the commit checker therefore rejected the subject before task-history reconciliation. The new commit also made the previously recorded validation stale.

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
- [x] Define canonical validation-evidence lifecycle | Keep per-run evidence out of task-only commits and link immutable CI reports from PRs.
- [x] Add generic-label mismatch regression test | Reproduce the failed evidence-only commit and assert strict rejection.
- [x] Review workflow and checker integration | Confirm existing CI invokes the regression test without extra hosted runs.
- [x] Validate and hand off Harness PR | Run focused checks, exact-head full CI and version validation.
- [x] Resolve ambiguous late ownership with SHA mapping | Allow an exact SHA mapping in current PR-head history to resolve multiple late task candidates or a shortened legacy task title for a task-linked subject.
- [x] Allow SHA mappings to reconcile legacy labels | Exact SHA mappings must resolve to the canonical task/subtask in current PR-head history even when a legacy commit subject uses different task-title or subtask wording.
