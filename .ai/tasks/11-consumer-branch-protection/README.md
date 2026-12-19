# Consumer branch protection guidance

## Original request

Add explicit owner-facing setup guidance for protecting long-lived consumer branches and cleaning up merged feature branches.

**Severity:** Additive

## Acceptance criteria

- [x] Document protection requirements for both `dev` and `main` in the staged integration model.
- [x] Require exact, verified CI status checks and PR-based changes without guessing check names or review policy.
- [x] Preserve the selected merge strategy and block force pushes/deletion.
- [x] Document automatic deletion of merged head branches and its distinction from branch protection.
- [x] Require owner authorization before changing administrative settings and verify settings after configuration.

## Subtasks

- [x] Document consumer branch protection and merged-branch cleanup | Add owner-facing setup and verification steps to the canonical integration guide.

## Pull-request allocation

- PR #28 — consumer branch protection and merged-branch cleanup guidance.


## Verification

- [Harness PR CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50503363651) — fast gates, fast repository checks, repetition review, patch-applier contract and exact-head snapshot passed; full checks were skipped because PR #28 remains draft.
- [Release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50503367924) — passed.

## Handoff

- PR #28 remains draft until the user authorizes the ready-for-review transition.
- Full repository checks must run after that transition; do not treat the draft validation as full CI.
