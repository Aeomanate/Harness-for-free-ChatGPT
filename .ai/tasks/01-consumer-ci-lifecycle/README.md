# Consumer CI lifecycle

## Original request

“Could we reuse our ci parts from here in the target repo? ... each target's ci run must update the pin to fetch the freshest harness. ... Ensure the full run includes repetition checks ... full ci run should be after moving the PR to the not-draft state ... The draft state should be switched only by my command ... harness instructs you to check the freshest snapshot in the ci ... At the end ... trigger only the snapshot ci + fast checks and put the report of all checks to the archive ... if the draft-to-ready transition fails by checks, the PR should be marked as draft again and you automatically fix all surfaced by ci problems.”

## Context and constraints

- This is a focused follow-up to the reusable Harness extraction; PR #1 remains the dependency and must not be merged by the assistant.
- Consumer CI refreshes Harness main ephemerally without committing or pushing target gitlink changes.
- Only the user may move a draft PR to ready. Failed full validation may restore draft automatically.
- Full validation aggregates independent failures and includes repetition inventory.
- Every commit receives a fast repetition report limited to that commit's changed files; review up to 30 longest clusters after each run.
- The full repository repetition inventory is generated only on the ready-for-review transition and exposes the 30 longest clusters for review.
- A failed or missing fast report is retried against its original commit SHA through a one-shot snapshot request before that commit is considered reviewed.
- Recursive domain-module packaging is a separate follow-up so this PR remains reviewable.

## Subtasks

- [x] Reusable consumer CI | Refresh Harness main and run target-owned adapter checks.
- [x] PR lifecycle | Gate full checks on ready state and restore draft on failure.
- [x] Validation reports | Preserve fast/full/repetition reports as CI artifacts.
- [x] Review discipline | Require focused PR scope and exact-head snapshot reuse.
- [ ] Commit repetition review | Generate and review changed-file repetition results on every commit.
- [ ] Ready-transfer repetition audit | Run and review the full repository inventory only on ready-for-review.

## Pull-request allocation

- PR #2, based on PR #1 branch.

## Validation status

- Fast CI and exact-head snapshot/repetition inventory passed.
- Full CI execution is intentionally pending the user's explicit ready-for-review transition.
