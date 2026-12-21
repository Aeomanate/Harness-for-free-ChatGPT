# Consumer branch protection guidance

## Original request

Add explicit owner-facing setup guidance for protecting long-lived consumer branches and cleaning up merged feature branches.

## Task number

16

**Severity:** Additive

## Acceptance criteria

- [x] Document protection requirements for both `dev` and `main` in the staged integration model.
- [x] Require exact, verified CI status checks and PR-based changes without guessing check names or review policy.
- [x] Preserve the selected merge strategy and block force pushes/deletion.
- [x] Document automatic deletion of merged head branches and its distinction from branch protection.
- [x] Require owner authorization before changing administrative settings and verify settings after configuration.

## Subtasks

- [x] Document consumer branch protection and merged-branch cleanup | Add owner-facing setup and verification steps to the canonical integration guide.
- [x] Record completed merge validation | Correct stale draft status and link the full CI results.

## Pull-request allocation

- PR #28 — consumer branch protection and merged-branch cleanup guidance.


## Verification

- [PR #28 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504729942) — commit/body gates, workflow validation, full repository checks, repetition review and patch-applier contract passed.
- [PR #28 release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504729982) — passed.
- [PR #28](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/28) was merged into `dev`; the guidance was included in stable release 1.9.0 by [PR #30](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/30).

## Handoff

- PR #28 is merged into `dev` and included in stable release 1.9.0.
- Repository administrators must still apply the documented branch protection and auto-delete settings; the guidance deliberately does not change consumer repository settings automatically.
