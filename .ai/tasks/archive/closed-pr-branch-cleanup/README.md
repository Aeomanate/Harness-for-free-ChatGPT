# Closed PR branch cleanup

## Original request

Add a separate merge-deleter workflow so source branches are cleaned up when a pull request closes, including when it closes without merging.

## Task number

15

## Severity

Additive

## Acceptance criteria

- [x] A separate close-only workflow calls a reusable Harness cleanup workflow; it is not coupled to CI validation.
- [x] The workflow handles merged and unmerged closed PRs.
- [x] Fork-owned branches, the repository default branch, configured protected branches/patterns and branches still used by another open PR are preserved.
- [x] A branch that advanced after PR closure is preserved by comparing its current head with the closed PR head.
- [x] The cleanup uses least-privilege permissions and logs every skip/deletion decision.
- [x] Consumer integration instructions include the caller workflow and protected-branch configuration.
- [x] Automated tests cover deletion and all safety guards.
- [x] Workflow definitions pass actionlint and the repository workflow contract checks.

## Subtasks

- [x] Add safe reusable branch deletion | Handle merged and unmerged PR closures.
- [x] Validate consumer caller example | Run actionlint on the documented cleanup caller.
- [x] Record cleanup validation evidence | Document passing checks and exact-head tests.
- [x] Pin cleanup code to workflow revision | Checkout the exact reusable workflow source.
- [x] Record pinned workflow verification | Verify exact reusable revision checkout and final CI.

## Pull request

- [PR #38](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/38) — merged into `dev`.

## Verification

- [Final CI run](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50516811623) — commit/body gates, workflow contract/actionlint (including the consumer caller example), fast checks, full repository checks, patch-applier contract and exact-head snapshot passed.
- [Release lifecycle check](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50516817807) — passed.
- Final exact-head snapshot installed and verified; merge-deleter unit suite: 10/10 passed.
- Reusable cleanup code checkout is pinned to `job.workflow_repository` and `job.workflow_sha`, not the consumer PR head.
- Branch-head comparison is best-effort because GitHub does not offer atomic compare-and-delete for refs; the consumer guide documents the race boundary.
