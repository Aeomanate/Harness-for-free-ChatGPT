# Keep stale Harness PR notifications non-blocking

## Original request

> Continue automatically. Fix CI failures and keep working until no actionable issues remain.

## Severity

Substantial

## Priority

P1 — A missing optional PR-comment permission must not fail the required Harness freshness scan on a protected dev push.

## Problem and evidence

After PR #164 merged to dev, the stale-Harness-PR scanner correctly published a failing `Harness freshness` check for older PRs, then failed the overall `CI / validate` job when GitHub rejected `issues.createComment` with `Resource not accessible by integration`.

The freshness check is the required, machine-readable blocker. A PR comment is supplemental notification and must not turn a correctly published check into a failed dev-push scan.

## Scope and constraints

- Keep freshness check creation/update mandatory and fail-closed.
- Make only the optional PR comment best-effort when the token lacks comment permission.
- Warn with the PR number and permission limitation; do not hide unrelated API failures.
- Do not broaden token permissions or add write-capable credentials.
- Keep behavior tests, workflow validation and exact-head CI.

## Acceptance criteria

- A 403/permission-denied error from listing or creating PR comments does not fail the stale-PR scan after the freshness check is published.
- The scanner emits a warning identifying the PR and the missing comment permission.
- Non-permission API errors still fail the scan.
- The `Harness freshness` check remains failed for stale PRs.
- Regression tests cover comment permission denial and non-permission failures.
- Exact-head fast and ready-only full validation pass.

## Subtasks

- [x] Capture permission failure | Record the dev-push failure and distinguish the required check from optional comment.
- [x] Make comment notification best-effort | Ignore only permission-denied comment API errors and emit a warning.
- [x] Add behavior tests | Cover list/create permission denial and propagate unrelated failures.
- [x] Validate exact head | Exact-head full CI passed on ready PR head b10d6af; fast CI and version lifecycle also passed.
- [ ] Merge to dev | Merge only after exact-head validation passes.

## PR allocation

- Branch: `P1-0-keep-stale-harness-pr-notifications-nonblocking`
- Base: `dev`
- PR: [#166](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/166).
- Exact-head fast CI: [run #52076412681](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52076412681).
- Version lifecycle: [run #52076412611](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52076412611).
- Ready-only full CI: [run #52076536223](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52076536223).
- Ready for review; merge only after exact-head checks remain green.
