# Consumer CI lifecycle

## Original request

“Could we reuse our ci parts from here in the target repo? ... each target's ci run must update the pin to fetch the freshest harness. ... Ensure the full run includes repetition checks ... full ci run should be after moving the PR to the not-draft state ... The draft state should be switched only by my command ... harness instructs you to check the freshest snapshot in the ci ... At the end ... trigger only the snapshot ci + fast checks and put the report of all checks to the archive ... if the draft-to-ready transition fails by checks, the PR should be marked as draft again and you automatically fix all surfaced by ci problems.”


## Severity

Substantial

## Context and constraints

- Hosted CI minutes are scarce: batch work, reuse exact-head session archives, and request CI only for a genuinely needed snapshot, CI debugging, or the user-requested ready transition.
- This is a focused follow-up to the reusable Harness extraction; the PR #1 dependency is satisfied. Do not modify its merged state.
- The reusable-workflow revision and target gitlink contract are defined in the [consumer integration guide](../../../../tools/harness/integration/README.md).
- Only the user may initiate the ready transition.

## Acceptance criteria

- A consuming repository can call the reusable workflow and run the Harness baseline plus its optional target-owned overlay.
- Each run uses and records the exact Harness workflow revision resolved for that run.
- Event selection, fast/full routing and repetition behavior follow the [consumer CI contract](../../../../tools/harness/integration/README.md#reusable-target-ci).
- Fast/full validation reports and the exact-head work-context evidence are uploaded for the relevant lifecycle events.
- Failed-validation draft restoration follows the [consumer CI contract](../../../../tools/harness/integration/README.md#reusable-target-ci).
- Integration inspects and preserves an established target Git and agentic workflow; when either is absent, the agent explains the proposed choice and obtains approval before changing it.

## Subtasks

- [x] CI budget and reporting | Batch hosted runs, reuse archives, and keep progress reports compact.
- [x] Reusable consumer CI | Use the resolved Harness workflow revision and run target-owned adapter checks.
- [x] PR lifecycle | Gate full checks on ready state and restore draft on failure.
- [x] Validation reports | Preserve fast/full/repetition reports as CI artifacts.
- [x] Draft fast report artifact | Upload the fast adapter log on draft PR updates, not only workflow_dispatch runs.
- [x] Review discipline | Require focused PR scope and exact-head snapshot reuse.
- [x] Commit repetition review | Generate and review changed-file repetition results on every commit.
- [x] Harness + target composition | Always run Harness baseline, auto-detect target overlay, and document both roots.
- [x] Define consumer setup and instruction composition | Keep consumer setup, AI-instruction ownership/authority and reorganization in the single canonical integration guide.
- [x] Remove duplicate integration-guide references | Keep the canonical guide as the only owner of consumer setup and package procedure.
- [x] Fast failure guidance | Run PR format gates first and point failures to mandatory repository reading.
- [x] Push-triggered fast validation | Run fast checks on agent branch pushes without relying on PR-description edits.
- [x] Add Git workflow decision gate | Inspect existing Git and agentic flows; ask before selecting missing policies.

## Native CI simplification follow-up

The user requested replacing orchestration already provided by basic GitHub Actions capabilities while retaining the composable check configuration and script parameters.

- Keep the reusable `workflow_call`: its one called job is the runner; the caller does not allocate a second runner.
- Keep the adapter JSON and command runner: GitHub Actions has no native single-job interpreter for arbitrary configured command arrays with arguments, working directories and prerequisites.
- Replace custom baseline/overlay composition with native sequential workflow steps, `continue-on-error`, step outcomes and one final job result.
- Move failed-full draft restoration into the existing job instead of allocating a second runner.
- Replace the one-shot CI config mutation/resolver with native `workflow_dispatch` inputs; run full validation on `ready_for_review` and every subsequent non-draft PR update.

- [x] Native workflow sequencing | Use native sequential steps and aggregate outcomes.
- [x] Single-runner draft restoration | Restore draft in the existing validation job.
- [x] Native manual dispatch | Use workflow_dispatch inputs for fast and snapshot runs.
- [x] Remove orchestration script | Delete the one-shot config mutation and request resolver.

## Runtime acceptance ownership

The first real consumer run must also verify the ready-transfer repetition report and review handoff. That runtime acceptance is tracked once in [consumer CI security and reliability](../../P0-0-consumer-ci-security-and-reliability/README.md), alongside credential isolation and revision integrity; do not create a second checklist for the same run.

## Pull-request allocation

- PR #2: reusable consumer CI implementation.
- PR #5: canonical consumer setup and AI-instruction composition; follow-up to merged PR #4.

The [integration guide](../../../../tools/harness/integration/README.md) owns the follow-on procedure. This task record tracks the subtask only; it does not duplicate setup or authority instructions.

- PR #5 implementation review: [pass 3 findings and verification boundary](artefacts/pr5-review-pass3.md).
