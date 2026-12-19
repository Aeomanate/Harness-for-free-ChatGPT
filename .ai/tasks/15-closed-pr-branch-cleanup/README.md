# Closed PR branch cleanup

## Original request

Add a separate merge-deleter workflow so source branches are cleaned up when a pull request closes, including when it closes without merging.

## Severity

Additive

## Acceptance criteria

- [ ] A separate close-only workflow calls a reusable Harness cleanup workflow; it is not coupled to CI validation.
- [ ] The workflow handles merged and unmerged closed PRs.
- [ ] Fork-owned branches, the repository default branch, configured protected branches/patterns and branches still used by another open PR are preserved.
- [ ] A branch that advanced after PR closure is preserved by comparing its current head with the closed PR head.
- [ ] The cleanup uses least-privilege permissions and logs every skip/deletion decision.
- [ ] Consumer integration instructions include the caller workflow and protected-branch configuration.
- [ ] Automated tests cover deletion and all safety guards.
- [ ] Workflow definitions pass actionlint and the repository workflow contract checks.

## Subtasks

- [ ] Add safe reusable branch deletion | Handle merged and unmerged PR closures.
- [ ] Validate consumer caller example | Run actionlint on the documented cleanup caller.

## Pull request

- Pending.

## Verification

- Pending.
