# Separate local and remote CI capability

## Original request

"Propose Harness changes to prevent it and make a new PR, manage it and merge."

The user clarified: "Investigate the plan deeper. And implement."

## Severity

Fixes

## Priority

P1 - Incorrectly treating a missing local checkout as a remote CI blocker stops valid repository work and misreports available validation paths.

## Context and constraints

- Distinguish local checkout and local test execution from GitHub Connector observation and GitHub-hosted CI execution.
- A missing local checkout does not establish that remote CI is unavailable.
- Follow the existing Harness snapshot recovery procedure: prefer an exact-head Actions snapshot artifact; otherwise use the GitHub Connector Git Data API and the repository snapshot materializer; if neither completes, use focused Connector reads/checks and report their limits.
- Inspect the actual workflow event triggers, job-level conditions, validation routing and exact-head run evidence before claiming that CI can or cannot run.
- Do not manually dispatch workflows or rerun CI for reassurance. Use only the prescribed repository lifecycle events and the existing CI resource budget.
- Never treat a skipped, cancelled, stale-head or unrelated run as successful validation.
- Preserve task-first commits, exact task ownership, semantic PR uniqueness, user-controlled readiness and required merge gates.

## Dependencies

- Current session and snapshot recovery procedure in `.ai/workflows/WORKFLOW.md`.
- CI event definitions and routing in `.github/workflows/ci.yml` and its routing helper.
- Existing task/commit and CI evidence rules in `.ai/workflows/TASKS_AND_COMMITS.md` and `.ai/standards/execution-standards.md`.

## Acceptance criteria

- The session workflow explicitly models local execution, remote observation and remote execution as separate capabilities.
- A missing local checkout is reported as a local-validation limitation only; remote CI is investigated independently.
- Before claiming remote CI is available, the agent identifies a configured event that can legitimately run the required workflow and verifies the applicable job conditions.
- Before claiming remote CI is pending or completed, the agent checks the exact commit's workflow run and distinguishes queued, in-progress, skipped, failed, cancelled and successful outcomes.
- If no permitted event can trigger the required run, the agent reports the specific missing event, permission or workflow condition and does not use manual dispatch as a workaround.
- A regression scenario covers a missing local checkout with working Connector access and a valid automatic CI trigger, plus the case where remote CI is genuinely unavailable.
- Validation mode (scan-only, format-only, fast or full) is reported from actual step outcomes; a successful fast-only run is never described as full validation.
- Snapshot artifact status is checked separately from CI status; expected event conditions and the artifact manifest's exact commit are verified.
- Existing CI resource-budget, task-first, PR-readiness and merge-authorization rules remain unchanged.
- Focused validation and the normal exact-head PR CI lifecycle pass.

## Subtasks

- [x] Capture CI capability task | Record request, constraints, dependencies and acceptance criteria.
- [x] Inspect remote CI event and run evidence | Confirm configured triggers, conditions and exact-head evidence.
- [x] Define separate capability states | Distinguish local execution, remote observation and remote execution.
- [x] Update canonical session workflow | Add the evidence-based CI availability decision procedure.
- [x] Add regression scenarios | Cover missing local checkout with available and unavailable remote CI.
- [x] Distinguish validation mode and snapshot artifact | Report actual fast/full scope and verify snapshot expectation and manifest independently.
- [x] Keep snapshot recovery guidance repository-specific | Use Harness snapshot recovery and consumer work-context recovery only in their respective repository contexts.
- [x] Record PR allocation and implementation status | Link PR #225 and record the completed workflow changes.
- [x] Map recovery guidance commit label | Preserve exact task ownership for the existing concise-label commit without rewriting history.
- [x] Validate and review PR | Complete architecture and implementation review, resolve actionable findings and verify the exact-head checks.
- [x] Complete exact-head CI and prepare merge | Exact-head full CI, snapshot build/upload and version lifecycle validation passed; prepare the authorized merge after final status-commit validation.

## Pull-request allocation

- Branch: `P1-6-separate-local-remote-ci-capability`
- Base: `dev`
- PR: [#225](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/225), open and Ready for review


## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 4a454a114322be7bcf89038f62047e46cbed8660 | Separate local and remote CI capability | Keep snapshot recovery guidance repository-specific | Preserve the existing commit without rewriting history; its subject uses the concise label "Keep recovery paths repository-specific" for this canonical task item. |
