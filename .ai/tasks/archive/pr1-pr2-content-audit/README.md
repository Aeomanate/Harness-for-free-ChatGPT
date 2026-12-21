# PR #1–#2 content and automation audit

## Task number

03

## Request

Review the complete stacked changes in PR #1 and PR #2, then remove misleading, obsolete, duplicated, or non-actionable documentation. The goal is to keep the Harness usable, not to preserve process prose for its own sake.

## Scope

- PR #1: extraction of the repository-neutral Harness, including rules, workflows, templates, utilities, CI wiring, and documentation.
- PR #2: consumer CI lifecycle, adapter configuration, workflow orchestration, validation reports, and its documentation.
- Review both PR diffs and the resulting combined tree. PR #2 depends on PR #1; do not treat either diff as an isolated final system.

## Audit procedure

1. Inventory operational instructions across workflows, scripts, configuration, templates, task files, READMEs, and contributor guidance.
2. Classify each instruction as:
   - **Automated** — executed by a workflow, script, test, or other defined entry point.
   - **Manual** — a real human review or decision that automation cannot safely replace.
   - **Stale / redundant / unsupported** — obsolete, duplicated, vague, or not implemented anywhere.
3. For every claim of automation, identify the exact trigger and workflow/job/step or script/test that performs it. Do not call something automated merely because documentation describes a command or procedure.
4. Execute documented commands against the current code where practical. Verify option names, defaults, scope, output paths, and whether CI actually invokes them.
5. Specifically audit the repetition-review instructions:
   - Verify whether the profiler is run automatically, on which events, and against which files or repository scope.
   - Verify whether raw/cluster views and the top-cluster review are generated or must be requested manually.
   - Distinguish automatic report generation from the human decision to preserve or remove repeated text.
   - Keep only instructions that describe a real, necessary action. Link to one canonical procedure instead of repeating it.
6. Compare every documented lifecycle claim with the actual PR #1 + PR #2 workflows. Correct claims about triggers, snapshots, fast/full checks, artifacts, draft/ready transitions, and consumer overlays.
7. Remove process narration, repeated summaries, dead instructions, speculative requirements, and filler. Preserve independent constraints, required labels, meaningful examples, and genuinely useful rationale.
8. Run the relevant validators after cleanup. For each cleanup commit, run and review the fast changed-file repetition check; inspect the longest relevant clusters rather than blindly deleting matches. Run repository-wide repetition inventory only at the lifecycle point where it is explicitly required.

## Acceptance criteria

- No instruction is described as automated unless an executable path proves it.
- Every manual step is explicitly identified as manual and has a clear reason and owner.
- Repetition-review documentation matches the actual CLI and workflow behavior, including its limits.
- Each recurring rule or fact has one canonical owner; other documents link to it where useful.
- No stale command, missing script, unsupported flag, obsolete workflow, or contradictory lifecycle description remains.
- No meaningful constraint or independent evidence is removed merely to reduce repetition.
- The resulting docs are shorter, actionable, and consistent with the implementation.

## Deliverable

A compact audit table with: document/instruction, current behavior, classification, evidence (workflow/script/test), and action (keep, rewrite, link, or delete). Apply the cleanup in focused commits on the existing PR work, preserving the PR #1 → PR #2 dependency. Keep both PRs draft; do not merge or mark ready.


## Pull-request allocation

- PR #1 and PR #2; PR #2 depends on PR #1.

## Progress

- [x] Inventory repetition-review CLI and CI triggers.
- [x] Compare documented root/path options with their executable interfaces.
- [x] Audit lifecycle and ownership claims in the session workflow, architecture, core README and integration guide.
- [x] Apply the verified documentation and dead-configuration corrections.
- [x] Run and review the per-commit report and relevant validators from the exact-head package.
- [x] Review the resulting reports and close the identified content-audit gaps.
- [x] Reconcile implementation corrections | Update the audit against the revised session-only patch applier, exact Harness SHA binding, consumer-root commands and duplicate workflow removal.
- [x] Reconcile portability and runtime review findings | Cover Harness-root syntax scanning, Node 24 action pins and declared realpath dependency.
- [x] Reconcile draft report artifact behavior | Ensure draft PR fast adapter logs are uploaded alongside the fast repetition report.
- [x] Bind reusable workflow provenance | Use job.workflow_sha rather than refetching origin/main after GitHub resolves the workflow.

See [the evidence-backed audit](artefacts/content-audit.md). Draft and non-draft behavior is owned by the session workflow; this task records the audit evidence.
