# Consumer CI lifecycle

## Original request

“Could we reuse our ci parts from here in the target repo? ... each target's ci run must update the pin to fetch the freshest harness. ... Ensure the full run includes repetition checks ... full ci run should be after moving the PR to the not-draft state ... The draft state should be switched only by my command ... harness instructs you to check the freshest snapshot in the ci ... At the end ... trigger only the snapshot ci + fast checks and put the report of all checks to the archive ... if the draft-to-ready transition fails by checks, the PR should be marked as draft again and you automatically fix all surfaced by ci problems.”

## Context and constraints

- Hosted CI minutes are scarce: batch work, reuse exact-head session archives, and request CI only for a genuinely needed snapshot, CI debugging, or the user-requested ready transition.
- This is a focused follow-up to the reusable Harness extraction; PR #1 remains the dependency and must not be merged by the assistant.
- Consumer CI selects the exact reusable-workflow commit resolved by GitHub; a caller using @main receives the main commit resolved when the run starts. The target gitlink is never committed or pushed.
- Only the user may move a draft PR to ready. A failed required validation job may restore a non-draft PR to draft automatically.
- Full validation aggregates independent failures and includes repetition inventory.
- Harness owns the standard adapter. Targets may add only a small project-owned CI overlay outside the submodule; the reusable workflow runs both sequentially in one job.
- Recursive domain-module packaging is a separate follow-up so this PR remains reviewable.

## Subtasks

- [x] CI budget and reporting | Batch hosted runs, reuse archives, and keep progress reports compact.
- [x] Reusable consumer CI | Use the resolved Harness workflow revision and run target-owned adapter checks.
- [x] PR lifecycle | Gate full checks on ready state and restore draft on failure.
- [x] Validation reports | Preserve fast/full/repetition reports as CI artifacts.
- [x] Draft fast report artifact | Upload the fast adapter log on draft PR updates, not only workflow_dispatch runs.
- [x] Review discipline | Require focused PR scope and exact-head snapshot reuse.
- [x] Commit repetition review | Generate and review changed-file repetition results on every commit.
- [ ] Ready-transfer repetition audit | Verify the ready-event gate and review handoff.
  - Implemented: full checks and repository-wide repetition inventory run on every non-draft PR update; changed-file repetition remains per routed CI run. Draft restoration runs in the existing job when the aggregated validation result fails. Runtime verification is pending.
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


## Verification

- Draft PR CI run #48823274615 on code head 5cbc3d5c7f62610e7d273d945fea17a01dbdeb69 uploaded the fast adapter log, fast repetition report and exact-head snapshot; 10 fast checks passed with 0 skipped. Full checks were correctly skipped because the PR remained draft.
- The ready-transfer repetition audit remains open for the first non-draft consumer PR lifecycle run.
