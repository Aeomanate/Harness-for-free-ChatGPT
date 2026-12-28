# Current repository work scope

## Original request

"Work in the current repository and its in-repository dependencies; do not access independent repositories outside that boundary without explicit authorization."

## Severity

Substantial — defines the repository boundary for all work.

## Priority

P1 — prevents work from expanding beyond the current repository boundary.

## Context and constraints

- Work is authorized in the current repository and in dependencies that are part of its checkout or declared project structure.
- Independent repositories outside that boundary require explicit user authorization before any access or operation.
- Reading, searching, testing, validation, CI, branch and PR operations, issue operations, releases and cleanup are all subject to the same boundary.
- A dependency reference alone does not make an independently hosted repository part of the current repository; ask if the boundary is unclear.

## Acceptance criteria

- Shared standards define the current-repository boundary and cover its in-repository dependencies.
- Root instructions point to and apply the shared rule.
- Work does not expand into independent repositories without explicit authorization.

## Pull-request allocation

- PR #214 targeting `dev`.

## Subtasks

- [x] Capture scope and acceptance criteria | Record the user's request, scope, constraints and acceptance criteria.
- [x] Add repository scope boundary | Require direct authorization for every additional repository and operation.
- [x] Enforce single-repository scope at startup | Apply the shared boundary from the Harness root instructions.
- [x] Add authorization boundary | Cover read-only discovery, CI, PRs, releases and cleanup.
- [x] Record implementation progress | Keep task status aligned with the policy changes.
- [x] Record commit ownership | Resolve each authored commit to one exact task item.
- [x] Align task record with template | Use the canonical severity, priority and PR allocation headings.
- [x] Add task item descriptions | Give each checklist item an observable result after the separator.
- [x] Validate changed files and PR scope | Confirm exact-head checks and final PR diff.
