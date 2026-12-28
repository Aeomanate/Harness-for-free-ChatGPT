# Explicit cross-repository authorization

## Original request

"Without my direct command don't touch other repos - write to rules"

## Severity

Substantial — establishes an authorization boundary for repository access and mutations.

## Priority

P1 — prevents work from expanding into repositories the user did not authorize.

## Context and constraints

- The active task/repository is the only repository authorized by the current request.
- A request to continue work in one repository does not authorize inspection, validation, branch/PR operations, edits, CI actions or cleanup in another repository.
- A separate repository becomes in scope only after the user directly names it and authorizes the intended operation.
- Do not infer authorization from dependency relationships, linked PRs, task references, prior sessions or summaries, repository ownership, an open backlog item, or a general instruction to continue.
- Read-only discovery in another repository is also out of scope without direct authorization.
- This task changes Harness policy only; it does not authorize work in any consumer repository.

## Acceptance criteria

- Shared Harness standards state the explicit cross-repository authorization rule.
- Harness root instructions point to the shared rule and prohibit unauthorized cross-repository access/actions.
- A continuation cannot expand into another repository based only on backlog or dependency context.
- No other repository is accessed or changed while implementing this rule.

## Pull-request allocation

- PR #214 targeting `dev`.

## Subtasks

- [x] Capture scope and acceptance criteria
- [x] Add repository scope boundary
- [x] Enforce single-repository scope at startup
- [x] Add authorization boundary
- [x] Record implementation progress
- [x] Record commit ownership
- [x] Align task record with template
- [ ] Validate changed files and PR scope
