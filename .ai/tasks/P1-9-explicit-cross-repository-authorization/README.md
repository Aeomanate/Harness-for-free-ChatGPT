# Current repository work scope

## Original request

"Work in the current repository and its in-repository dependencies; do not access independent repositories outside that boundary without explicit authorization."

## Severity

Substantial — defines the repository boundary for all work.

## Priority

P1 — prevents work from expanding beyond the current repository boundary.

## Context and constraints

- Work is authorized in the current repository and any dependencies it declares or includes as part of its own project, including checked-out submodules.
- Unrelated independent repositories require explicit user authorization before access or operations.
- Reading, searching, testing, validation, CI, branch and PR operations, issue operations, releases and cleanup follow the same boundary.
- A mere mention or link does not make another repository a dependency; ask if the dependency status is unclear.

## Acceptance criteria

- Shared standards define the current-repository boundary and cover its in-repository dependencies.
- Root instructions point to and apply the shared rule.
- Work does not expand into independent repositories without explicit authorization.

## Pull-request allocation

- PR #214 targeting `dev`.

## Subtasks

- [x] Capture scope and acceptance criteria | Record the user's request, scope, constraints and acceptance criteria.
- [x] Define repository boundary | Include the current repository and its declared or included dependencies.
- [x] Apply repository boundary at startup | Point root instructions to the shared standard.
- [x] Cover repository operations | Apply the same boundary to reads, checks, CI, collaboration and release operations.
- [x] Record implementation progress | Keep task status aligned with the policy changes.
- [x] Record commit ownership | Resolve each authored commit to one exact task item.
- [x] Align task record with template | Use the canonical severity, priority and PR allocation headings.
- [x] Add task item descriptions | Give each checklist item an observable result after the separator.
- [x] Validate changed files and PR scope | Confirm exact-head checks and final PR diff.
