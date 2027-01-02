# Explicit cross-repository authorization

## Original request

"Without my direct command don't touch other repos - write to rules"

## Severity

Substantial - defines the repository boundary for all work.

## Priority

P1 - prevents work from expanding beyond the current repository boundary.

## Context and constraints

- Work is authorized in the current repository and any dependencies it declares or includes as part of its own project, including checked-out submodules.
- Unrelated independent repositories require explicit user authorization before access or operations.
- Reading, searching, testing, validation, CI, branch and PR operations, issue operations, releases and cleanup follow the same boundary.
- A mere mention or link does not make another repository a dependency; ask if the dependency status is unclear.

## Acceptance criteria

- Shared standards define the current-repository boundary and cover its in-repository dependencies.
- Root instructions point to and apply the shared rule.
- Work does not expand into independent repositories without explicit authorization.

## Follow-up request - general current-repository boundary

Original request:

> Consumer repo manages integration by itself. You work within one repo and don't go to any other independent repos. Just a general rule: you're able to touch the current repo and any dependency in the current repo.

Clarification:

- The current repository and its declared or included project dependencies are in scope.
- Independent repositories remain outside scope unless explicitly authorized.
- This is a general repository boundary, not a consumer-specific integration rule.

## Pull-request allocation

- PR #214 targeting `dev` - merged into dev (merge commit b8aa62e3feebeb73e3f7b5bd1f4ee03f9e052fb0).

## Subtasks

- [x] Capture scope and acceptance criteria | Record the user's request, scope, constraints and acceptance criteria.
- [x] Add repository scope boundary | Require direct authorization for every additional repository and operation.
- [x] Enforce single-repository scope at startup | Apply the shared boundary from the Harness root instructions.
- [x] Add authorization boundary | Cover read-only discovery, CI, PRs, releases and cleanup.
- [x] Define repository boundary | Include the current repository and its declared or included dependencies.
- [x] Apply repository boundary at startup | Point root instructions to the shared standard.
- [x] Cover repository operations | Apply the same boundary to reads, checks, CI, collaboration and release operations.
- [x] Define current repository work scope | Define the general current-repository boundary in the shared standard.
- [x] Apply current repository work scope | Apply the shared boundary in the root agent entrypoint.
- [x] Generalize repository scope task | Preserve the clarified current-repository scope in this task record.
- [x] Include declared project dependencies | Include declared project dependencies and checked-out submodules.
- [x] Apply declared dependency scope | Align root instructions with the declared-dependency boundary.
- [x] Align scope task checklist | Preserve exact task labels for the final checklist state.
- [x] Preserve historical task labels | Keep every exact subtask label referenced by authored commits.
- [x] Map exact-head validation commit | Preserve the subjectless validation commit with an exact SHA mapping.
- [x] Record implementation progress | Keep task status aligned with the policy changes.
- [x] Record commit ownership | Resolve each authored commit to one exact task item.
- [x] Align task record with template | Use the canonical severity, priority and PR allocation headings.
- [x] Normalize changed Markdown punctuation | Apply the current content policy to changed Markdown task records.
- [x] Add task item descriptions | Give each checklist item an observable result after the separator.
- [x] Validate changed files and PR scope | Confirm exact-head checks and final PR diff.


## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| ebe92471197eea3534298d5c8454c9e5c7278d1f | Explicit cross-repository authorization | Define current repository work scope | The commit subject predates task-linked commit formatting; preserve its exact standard change. |
| e239b6ec8278b251c933686b337f27a3773b2763 | Explicit cross-repository authorization | Apply current repository work scope | The commit subject predates task-linked commit formatting; preserve its exact root-entrypoint change. |
| 12d5d5e1a2438321d1ad98cb65448ed64e3d04a7 | Explicit cross-repository authorization | Generalize repository scope task | The commit subject predates task-linked commit formatting; preserve the clarified task request and scope. |
| 8eff6ef5ecfdc5d5b08e50500079499872da12a7 | Explicit cross-repository authorization | Include declared project dependencies | The commit subject predates task-linked commit formatting; preserve the dependency-boundary clarification. |
| 9468f55e50c5df6e30e02d5b93edb04d8c8fa646 | Explicit cross-repository authorization | Apply declared dependency scope | The commit subject predates task-linked commit formatting; preserve the root-entrypoint dependency update. |
| bd0de209384ca51b8c4d489359a620dc7bdb82a0 | Explicit cross-repository authorization | Align scope task checklist | The commit subject predates task-linked commit formatting; preserve the final task-label reconciliation. |
| 4be4f5097e985e7861ca0a2aa973e89e9d175e73 | Explicit cross-repository authorization | Map exact-head validation commit | The subject omitted task metadata; map the exact validation record without rewriting its commit. |
| e3d3750fd27b7a2c01e865df0e30bdd357806b38 | Explicit cross-repository authorization | Normalize changed Markdown punctuation | Preserve the punctuation-normalization commit without rewriting its history. |
