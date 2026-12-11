# Consumer CI lifecycle

## Original request

“Could we reuse our ci parts from here in the target repo? ... each target's ci run must update the pin to fetch the freshest harness. ... Ensure the full run includes repetition checks ... full ci run should be after moving the PR to the not-draft state ... The draft state should be switched only by my command ... harness instructs you to check the freshest snapshot in the ci ... At the end ... trigger only the snapshot ci + fast checks and put the report of all checks to the archive ... if the draft-to-ready transition fails by checks, the PR should be marked as draft again and you automatically fix all surfaced by ci problems.”

## Severity

Substantial

## Context and constraints

- Hosted CI minutes are scarce: batch work, reuse exact-head session archives, and request CI only for a genuinely needed snapshot, CI debugging, or the user-requested ready transition.
- This is a focused follow-up to the reusable Harness extraction; PR #1 remains the dependency and must not be merged by the assistant.
- Consumer CI selects the exact reusable-workflow commit resolved by GitHub; a caller using @main receives the main commit resolved when the run starts. The target gitlink is never committed or pushed.
- Only the user may move a draft PR to ready. A failed required validation job may restore a non-draft PR to draft automatically.
- Full validation aggregates independent failures and includes repetition inventory.
- Harness owns the standard adapter. Targets may add only a small project-owned CI overlay outside the submodule; the reusable workflow runs both sequentially in one job.

## Acceptance criteria

- A consuming repository can call the reusable workflow and run the Harness baseline plus its optional target-owned overlay.
- Each run uses and records the exact Harness workflow revision resolved for that run.
- Branch pushes without an open PR and draft PR updates use fast validation; non-draft PR updates use full validation and repetition inventory.
- Fast/full validation reports and the exact-head work-context evidence are uploaded for the relevant lifecycle events.
- Only the user initiates the ready transition; failed required validation restores the PR to draft.
- Real-consumer runtime acceptance, including the ready-transfer repetition handoff, is tracked by Task 04.

## Subtasks

- [x] CI budget and reporting | Batch hosted runs, reuse archives, and keep progress reports compact.
- [x] Reusable consumer CI | Use the resolved Harness workflow revision and run target-owned adapter checks.
- [x] PR lifecycle | Gate full checks on ready state and restore draft on failure.
- [x] Validation reports | Preserve fast/full/repetition reports as CI artifacts.
- [x] Draft fast report artifact | Upload the fast adapter log on draft PR updates, not only workflow_dispatch runs.
- [x] Review discipline | Require focused PR scope and exact-head snapshot reuse.
- [x] Commit repetition review | Generate and review changed-file repetition results on every commit.
- [x] Harness + target composition | Always run Harness baseline, auto-detect target overlay, and document both roots.

## Native CI simplification follow-up

The user requested replacing orchestration already provided by basic GitHub Actions capabilities while retaining the composable check configuration and script parameters.

- Keep the reusable `workflow_call`: its one called job is the runner; the caller does not allocate a second runner.
- Keep the adapter JSON and command runner: GitHub Actions has no native single-job interpreter for arbitrary configured command arrays with arguments, working directories and prerequisites.
- Replace custom baseline/overlay composition with native sequential workflow steps, `continue-on-error`, step outcomes and one final job result.
- Move failed-full draft restoration into the existing job instead of allocating a second runner.
- Replace the one-shot CI config mutation/resolver with native `workflow_dispatch` inputs; run full validation on `ready_for_review` and every subsequent non-draft PR update.

- [x] Native workflow sequencing and result aggregation.
- [x] Single-runner draft restoration.
- [x] Native manual fast/snapshot dispatch.
- [x] Remove superseded orchestration script and request resolver.

## Runtime acceptance ownership

The first real consumer run must also verify the ready-transfer repetition report and review handoff. That runtime acceptance is tracked once in [Task 04](../04-consumer-ci-security-and-reliability/README.md), alongside credential isolation and revision integrity; do not create a second checklist for the same run.
