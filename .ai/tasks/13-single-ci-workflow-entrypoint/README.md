# Single CI workflow entry point

## Original request

“Single workflow should be for the CIs. Agents may have as many as need workflows. Don't mix them. Each workflow consist of rules and workflow itself. Ensure you revert your "smart" changes properly. Ensure the agent workflow calls only one CI workflow.”

## Severity

Substantial

## Clarification — 2026-12-18

The single-workflow setup is the default recommendation, not a consumer restriction. Consumers may keep several independent CI workflows. Harness integration must preserve them and must not require consolidation. Task 14 owns this clarification and the integration contract.

## Context and constraints

- The one-caller setup is the default recommendation for GitHub Actions CI, not a consumer restriction.
- Harness and consumer repositories may have multiple agent workflows. Each workflow owns its own rules and procedure; do not merge unrelated procedures.
- Default consumer setup: one `ci.yml` caller invokes Harness reusable CI for fast and full validation, with optional target-specific requests in `.github/harness/ci.json`.
- Consumers may retain multiple CI workflows. Preserve existing workflows; do not delete or consolidate them for Harness integration.
- By default, call Harness reusable CI once to avoid duplicate baseline runs. Additional callers are valid when their event scopes or responsibilities are intentionally distinct.
- Consumer-specific checks may use the optional Harness adapter overlay or remain in the consumer's existing workflows.
- Preserve target build artifacts through the Harness reusable workflow's optional artifact handoff.
- Agent instructions name the default consumer CI entrypoint when one exists; they must not assume it is the consumer's only workflow or manually dispatch Actions.

## Acceptance criteria

- Harness agent workflows are separate: session/PR review, task/commit management, documentation maintenance and research.
- Each Harness workflow contains its own workflow-specific rules and procedure.
- Consumer agent workflows remain separate for resume generation and PR/release review.
- The default consumer CI setup uses one caller and calls Harness reusable CI exactly once; multiple consumer workflows remain supported.
- Fast checks run through Harness on pushes and draft PRs; full target checks run through Harness on non-draft PRs.
- Consumer-specific platform jobs may remain in any consumer-owned workflow; Harness imposes no universal one-file layout.
- Generated DOCX/PDF artifacts are uploaded by Harness after full target checks.
- Consumer release and publishing workflows remain separate from Harness reusable CI and stay consumer-owned.
- Agent instructions refer to the default consumer CI entrypoint when one exists; no manual workflow dispatch is required by Harness.

## Subtasks

- [x] Restore separate Harness agent workflows | Restore canonical workflow files and navigation.
- [x] Restore separate consumer agent workflows | Separate resume generation from PR/release review.
- [x] Provide the default one-caller setup | Keep optional target checks in the adapter and preserve other consumer workflows.
- [x] Route long target checks through Harness | Populate full adapter and artifact handoff.
- [x] Keep Windows validation consumer-owned | Its placement is a consumer choice, not a Harness one-file rule.
- [x] Update agent CI instructions | Reference the default entrypoint without assuming it is the only workflow.
- [ ] Validate workflow ownership and CI routing | Run fast checks and verify hosted PR CI.

## Validation evidence

- [x] Harness fast CI | [Run 50329799124](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50329799124) passed commit subjects, PR-body format, workflow definitions, fast checks, repetition review and patch-applier contract.
- [x] Consumer fast CI | [Run 50329818063](https://github.com/Aeomanate/ChatGPT-Resume-Builder/actions/runs/50329818063) passed commit subjects, workflow definitions, Harness baseline, repetition review, work-context packaging and target fast checks. The Windows job was skipped because the PR remains draft.
- [ ] Full non-draft validation | Deferred until the user explicitly marks the PR ready; artifact handoff remains dependent on this Harness PR reaching main.

## Pull-request allocation

- Harness PR #17 and consumer PR #38 carry the related corrections on their existing branches.
