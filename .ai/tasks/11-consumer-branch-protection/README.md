# Consumer branch protection guidance

## Original request

Add explicit owner-facing setup guidance for protecting long-lived consumer branches and cleaning up merged feature branches.

**Severity:** Additive

## Acceptance criteria

- [ ] Document protection requirements for both `dev` and `main` in the staged integration model.
- [ ] Require exact, verified CI status checks and PR-based changes without guessing check names or review policy.
- [ ] Preserve the selected merge strategy and block force pushes/deletion.
- [ ] Document automatic deletion of merged head branches and its distinction from branch protection.
- [ ] Require owner authorization before changing administrative settings and verify settings after configuration.

## Subtasks

- [ ] Document consumer branch protection and merged-branch cleanup | Add owner-facing setup and verification steps to the canonical integration guide.

## Pull-request allocation

- PR #28 — consumer branch protection and merged-branch cleanup guidance.
