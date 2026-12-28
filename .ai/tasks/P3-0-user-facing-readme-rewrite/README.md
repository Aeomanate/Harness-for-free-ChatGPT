# Rewrite the user-facing README

## Original request

> Implement the plan. And try to avoid "X, not Y" in obvious cases like "Integration as a Git submodule, not copied files." - add this as additional rule for style in any writings by you. I forbid this style

## Severity

Additive

## Priority

P3 — Improve the repository's first-contact experience and make the consumer integration journey easy to understand.

## Context and constraints

- Rewrite only the root README as the primary user-facing overview.
- Keep the README compact and useful to repository owners and contributors.
- Describe Harness capabilities, ownership boundaries, repository touch points, user decisions and the consumer integration waypoints.
- Keep the canonical consumer integration guide as the detailed implementation procedure; link to it instead of duplicating it.
- Keep Harness's own development/release lifecycle clearly scoped to this repository.
- Verify every capability and integration claim against current implementation and canonical documentation.
- Use direct positive phrasing. Avoid contrastive "X, not Y" constructions and similar rhetorical negation when a direct statement communicates the intended behavior.
- Preserve consumer autonomy over branch strategy, governance, release policy and optional integration scope.
- Resolve the documented initial submodule pin versus consumer CI freshness contract before describing the consumer setup path.

## Acceptance criteria

- Root README explains Harness's purpose and value in a short opening.
- A concise integration journey gives the user meaningful waypoints from repository inspection through handoff.
- Decision points identify choices requiring user input or owner approval.
- A capability map links to canonical documentation and implementation touch points.
- Ownership boundaries distinguish Harness responsibilities from consumer responsibilities.
- Repository map points users to the right entrypoints and major components.
- Harness development/release lifecycle is described as Harness-specific.
- Consumer pin/setup guidance matches the actual freshness and work-context contracts.
- README links and anchors resolve; capability claims match current source.
- No unnecessary duplicate procedure or contrastive "X, not Y" phrasing is introduced.

## Subtasks

- [x] Verify consumer pin contract | Compare integration guide, CI freshness gate, work-context builder and regression test; resolve any contradiction in the canonical owner.
- [x] Rewrite root README | Present purpose, integration waypoints, decisions, capabilities, ownership, repository map and Harness lifecycle.
- [ ] Validate README | Check links, anchors, source claims, compactness and direct positive phrasing.
- [ ] Prepare PR handoff | Record overlap review, validation evidence and remaining owner actions.

## Progress

- [x] Verify consumer pin contract | Consumer CI requires the submodule gitlink and reusable-workflow callers to use the same exact current Harness `dev` commit. The integration guide's initial `main` checkout example could not satisfy that gate; it now pins the fetched `dev` commit. Manual work-context generation retains its explicitly tested `main` default, while CI passes its exact tested `dev` commit.

## Progress

- [x] Verify consumer pin contract | Consumer CI requires the submodule gitlink and reusable-workflow callers to use the same exact current Harness `dev` commit. The integration guide's initial `main` checkout example could not satisfy that gate; it now pins the fetched `dev` commit. Manual work-context generation retains its explicitly tested `main` default, while CI passes its exact tested `dev` commit.
- [x] Rewrite root README | Replaced the repository overview with the consumer journey, owner decisions, capability map, ownership boundaries, repository map and Harness-only release summary.

## Pull-request allocation

- Unassigned
