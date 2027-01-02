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


## Follow-up - align the README with the stable-release consumer pin policy (2027-01-02)

PR #228 has merged the stable-release consumer pin policy into `dev`. It changes the setup contract that this README rewrite previously described as a current-`dev` pin. The canonical `target-ci.yml.example` now waits for a policy-bearing stable release and validates the exact release SHA across the gitlink and reusable-workflow callers.

### Scope and constraints

- Keep this PR focused on the root user-facing README.
- Preserve the integration guide and target workflow example as the canonical detailed setup owners.
- Describe the active consumer pin baseline and staged policy activation accurately.
- Existing pre-policy consumers retain the workflow behavior at their pinned revision until a reviewed migration updates the gitlink and every caller to the exact first policy-bearing stable release.
- New integrations wait for that policy-bearing stable release; the current latest stable release remains pre-policy.
- Preserve the user's direct-positive-writing requirement throughout the README.
- Do not duplicate PR #228's implementation or change its canonical integration example.

### Acceptance criteria

- The README describes the same exact immutable pin across the Harness submodule gitlink and every reusable-workflow caller.
- The README explains that stable-release enforcement activates with the first published stable release containing the policy marker.
- The README describes the pre-policy behavior for existing consumers and links to the canonical integration guide for migration and setup.
- The initial setup example remains owned by PR #228 and is not reimplemented in this README PR.
- All README links, anchors, capability claims and policy statements match current dev.
- The README remains compact and uses direct positive phrasing.
- The refreshed PR contains only the user-facing README outcome, with task ownership, overlap review and exact-head validation complete.

### Subtasks

- [ ] Capture stable-release guidance follow-up | Record PR #228 policy dependency and updated acceptance.
- [ ] Refresh feature branch from current dev | Merge the exact current dev head and reread changed instructions.
- [ ] Reconcile README pin guidance | Describe the active baseline and marker-gated stable activation.
- [ ] Reconcile initial setup example ownership | Adopt PR #228's canonical example and remove duplicate dev-pin work.
- [ ] Validate final README and PR | Verify claims, links, anchors, style, repetition and exact-head CI.
- [ ] Complete PR handoff | Update overlap review, PR body and readiness after validation.
