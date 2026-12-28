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
- [x] Merge to dev | PR #166 merged to dev as `80f1da81635652469b010a261d8da0bf036ddb1f` after exact-head validation passed.

## PR allocation

- Branch: `P1-0-keep-stale-harness-pr-notifications-nonblocking`
- Base: `dev`
- PR: [#166](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/166).
- Exact-head fast CI: [run #52076412681](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52076412681).
- Version lifecycle: [run #52076412611](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52076412611).
- Ready-only full CI: [run #52076536223](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52076536223).
- Ready for review; merge only after exact-head checks remain green.


## Follow-up — consumer stale-PR comments can still fail dev scans (2026-12-27)

Klawing dev-push run `52108493239` correctly published the failed `Harness freshness` check run `161033379466` for stale PR #7, then failed the scan when `notify-stale-consumer-prs.js` received HTTP 403 from `issues.createComment`. Its `notifyOnce` path also does not protect `issues.listComments`. This is the same optional-comment failure already fixed for the Harness-owned PR scanner in PR #166.

The consumer scanner must keep check creation/update mandatory and fail-closed, while making only the optional comment best-effort. Catch HTTP 403 or `Resource not accessible by integration` from comment listing/creation, emit a warning naming the PR and missing comment permission, and continue. All other API errors must still fail. Do not broaden permissions or add credentials.

### Consumer notification follow-up subtasks

- [x] Plan consumer notification follow-up | Record the Klawing dev-push failure and the matching best-effort behavior already used by the Harness-owned scanner.
- [x] Make consumer comment notification best-effort | Catch only HTTP 403 or `Resource not accessible by integration` from optional comment listing/creation after the freshness check is written; emit a PR-specific warning.
- [x] Add consumer notifier behavior tests | Cover list/create 403 as non-blocking and list/create HTTP 500 as propagated failures.
- [x] Validate exact PR head | PR #192 exact-head full CI passed; see run #52111161572.
- [x] Merge consumer notification fix to dev | PR #192 merged to `dev` after exact-head checks passed.

### PR allocation — consumer notification follow-up

- Branch: `P1-0-consumer-stale-comment-permissions`
- Base: `dev`
- [x] Record consumer notification PR allocation | Link PR #192 and its canonical Problem/Impact/Original task/Execution/Handoff body structure.
- PR: [#192](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/192).


## Consumer notification follow-up completion evidence (2026-12-28)

- PR #192 merged to `dev` on 2026-12-27.
- Exact-head full CI run #52111161572 and Harness version validation run #52111161558 both passed.
- The required freshness check remains fail-closed; only optional comment listing/creation permission failures are non-blocking.
