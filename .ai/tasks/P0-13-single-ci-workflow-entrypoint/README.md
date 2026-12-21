# Single CI workflow entry point

## Original request

“Single workflow should be for the CIs. Agents may have as many as need workflows. Don't mix them. Each workflow consist of rules and workflow itself. Ensure you revert your "smart" changes properly. Ensure the agent workflow calls only one CI workflow.”

## Severity

Substantial

## Priority

P0 — Active consumer integration; the full adapter must work under the isolated Harness runner.

## Context and constraints

- The single-entrypoint requirement applies to GitHub Actions CI, not agent workflow documents.
- Harness and consumer repositories may have multiple agent workflows. Each workflow owns its own rules and procedure; do not merge unrelated procedures.
- The consumer has one CI entrypoint: `.github/workflows/ci.yml`.
- That caller invokes the Harness reusable `.github/workflows/consumer-ci.yml@main` for fast and full validation.
- Consumer-specific checks belong in `.github/harness/ci.json` or jobs in the same consumer `ci.yml`; do not create a second consumer CI workflow.
- Preserve target build artifacts through the Harness reusable workflow's optional artifact handoff.
- Agent instructions must name only the canonical consumer CI entrypoint and must not manually dispatch Actions.

## Acceptance criteria

- Harness agent workflows are separate: session/PR review, task/commit management, documentation maintenance and research.
- Each Harness workflow contains its own workflow-specific rules and procedure.
- Consumer agent workflows remain separate for resume generation and PR/release review.
- Consumer `ci.yml` is the sole consumer CI entrypoint and calls Harness reusable CI exactly once.
- Fast checks run through Harness on pushes and draft PRs; full target checks run through Harness on non-draft PRs.
- Windows-specific validation remains a job in the same consumer `ci.yml`, not a separate workflow file.
- Generated DOCX/PDF artifacts are uploaded by Harness after full target checks.
- Main-only resume publishing remains a separate release workflow, not a CI entrypoint.
- Agent instructions refer to `.github/workflows/ci.yml` only; no manual workflow dispatch.

## Subtasks

- [x] Restore separate Harness agent workflows | Restore canonical workflow files and navigation.
- [x] Restore separate consumer agent workflows | Separate resume generation from PR/release review.
- [x] Consolidate consumer CI entrypoint | Move remaining build checks into `ci.yml`.
- [x] Route long target checks through Harness | Populate full adapter and artifact handoff.
- [x] Keep Windows validation in consumer CI | Add the Windows job to the single caller.
- [x] Update agent CI instructions | Reference only the canonical CI entrypoint.
- [x] Validate workflow ownership and CI routing | Run fast checks and verify hosted PR CI.

## Validation evidence

- [x] Harness fast CI | [Run 50329799124](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50329799124) passed commit subjects, PR-body format, workflow definitions, fast checks, repetition review and patch-applier contract.
- [x] Consumer fast CI | [Run 50329818063](https://github.com/Aeomanate/ChatGPT-Resume-Builder/actions/runs/50329818063) passed commit subjects, workflow definitions, Harness baseline, repetition review, work-context packaging and target fast checks. The Windows job was skipped because the PR remains draft.
- [x] Full non-draft validation | [PR #17 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50509654187) passed on the retargeted dev PR; [version lifecycle](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50509654156) passed. The reusable artifact handoff is available from this merged dev version.

## Pull-request allocation

- Harness PR #17 and consumer PR #38 carry the related corrections on their existing branches.
