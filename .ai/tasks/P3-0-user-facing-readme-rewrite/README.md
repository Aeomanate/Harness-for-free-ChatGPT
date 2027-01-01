# Rewrite the user-facing README

## Original request

> Implement the plan. And try to avoid "X, not Y" in obvious cases like "Integration as a Git submodule, not copied files." - add this as additional rule for style in any writings by you. I forbid this style

## Severity

Additive

## Priority

P3 - Improve the repository's first-contact experience and make the consumer integration journey easy to understand.

## Context and constraints

- Rewrite only the root README as the primary user-facing overview.
- Keep the README compact and useful to repository owners and contributors.
- Describe Harness capabilities, ownership boundaries, repository touch points, user decisions and consumer integration waypoints.
- Keep the canonical consumer integration guide as the detailed implementation procedure; link to it instead of duplicating it.
- Keep Harness's own development/release lifecycle clearly scoped to this repository.
- Verify every capability and integration claim against current implementation and canonical documentation.
- Use direct positive phrasing that states intended behavior clearly.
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
- README uses direct positive phrasing throughout.

## Subtasks

- [x] Verify consumer pin contract | Compare integration guide, CI freshness gate, work-context builder and regression test; resolve any contradiction in the canonical owner.
- [x] Rewrite root README | Present purpose, integration waypoints, decisions, capabilities, ownership, repository map and Harness lifecycle.
- [x] Validate README | Check links, anchors, source claims, compactness and direct positive phrasing.
- [x] Prepare PR handoff | Record overlap review, validation evidence and remaining owner actions.
- [x] Capture original request and plan | Preserve the original request and full ordered plan before implementation.
- [x] Normalize changed Markdown punctuation | Apply the current content policy to changed Markdown task records.

## Progress

- Consumer pin contract: consumer CI requires the submodule gitlink and reusable-workflow callers to use the same exact current Harness `dev` commit. The integration guide's initial `main` checkout example now fetches and pins `dev`; manual work-context generation retains its tested `main` default.
- README: added the consumer journey, owner decisions, capabilities, ownership boundaries, repository map and Harness release summary.
- Validation: all local README links and anchors resolve; source claims match the current consumer CI and work-context contracts; direct positive phrasing is used throughout.
- Task ownership: added an exact SHA mapping for the initial capture commit.
- Overlap: reviewed open PRs #214 and #215, active branches and dev merges since synchronization PR #196; no duplicate outcome was found.
- PR handoff: PR #216 is open as a draft. Exact-head CI [run #52290041968](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52290041968) passed commit-message/body checks, workflow definitions, fast checks, repetition review, patch-applier contract and snapshot generation. Harness freshness passed; version validation [run #52290041952](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/52290041952) passed. Full repository checks remain for the user-controlled ready transition.

## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| cbb6b7e9d29e76bd579f63fba34dbc02287594b2 | Rewrite the user-facing README | Capture original request and plan | Restored the task record after branch refresh removed it; preserve the repair commit's ownership without rewriting history. |
| 41e7818ff67246c2844e0c3a4d26092312129572 | Rewrite the user-facing README | Capture original request and plan | Preserve the initial task-capture commit's exact ownership despite its missing subject metadata. |
| 4dcf5adab82ba65e1f6f5f0acbad50ac09c4a97b | Rewrite the user-facing README | Verify consumer pin contract | Preserve exact ownership where this commit's task tree repeated the subtask in progress. |
| 4d40b1c7a9d2b2c4183da27c5fb821da4869722f | Rewrite the user-facing README | Rewrite root README | Preserve exact ownership where this commit's task tree repeated the subtask in progress. |
| 2733c2b5dc310a58b661a891be98e30b75423b95 | Rewrite the user-facing README | Rewrite root README | Preserve exact ownership where this commit's task tree repeated the subtask in progress. |
| ae62203697097d73300fc902635dbcf8ef8e3315 | Rewrite the user-facing README | Rewrite root README | Preserve exact ownership where this commit's task tree repeated the subtask in progress. |
| 367a1469542f24f9637cae78b2916cf6b54b265d | Rewrite the user-facing README | Validate README | Preserve exact ownership where this commit's task tree repeated the subtask in progress. |
| 03dae1853232127de026b6f18157a192d27293ff | Rewrite the user-facing README | Normalize changed Markdown punctuation | Preserve the punctuation-normalization commit without rewriting its history. |

## Pull-request allocation

- PR #216

- [x] Preserve branch routing README anchor | Keep the existing workflow reference valid after the README rewrite.
