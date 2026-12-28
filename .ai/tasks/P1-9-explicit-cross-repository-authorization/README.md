# Explicit cross-repository authorization

## Original request

"Without my direct command don't touch other repos - write to rules"

## Severity and priority

- Severity: Substantial — establishes an authorization boundary for repository access and mutations.
- Priority: P1 — prevents work from expanding into repositories the user did not authorize.

## Context and constraints

- The active task/repository is the only repository authorized by the current request.
- A request to continue work in one repository does not authorize inspection, validation, branch/PR operations, edits, CI actions or cleanup in another repository.
- A separate repository becomes in scope only after the user directly names or otherwise unambiguously authorizes it.
- Do not infer cross-repository authorization from dependency relationships, linked PRs, stale backlog entries, prior sessions or a general request to continue.
- Read-only discovery in another repository is also out of scope without direct authorization.
- This task changes Harness policy only; it does not authorize work in any consumer repository.

## Acceptance criteria

- Shared Harness standards state the explicit cross-repository authorization rule.
- Harness root instructions point to the shared rule and prohibit unauthorized cross-repository access/actions.
- A continuation cannot expand into another repository based only on backlog or dependency context.
- No other repository is accessed or changed while implementing this rule.

## PR allocation

- One Harness-only PR targeting `dev`.

## Subtasks

- [ ] Add the cross-repository authorization boundary to the shared standard.
- [ ] Add the Harness root instruction and navigation/reference if needed.
- [ ] Review wording for read-only and mutating actions, including CI and cleanup.
- [ ] Validate the changed files and PR scope.
