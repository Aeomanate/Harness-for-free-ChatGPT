# Stable-release consumer Harness pin policy

## Original request

"Ok. You must correct this auto-refresh harness pin in the harness repo if the problem wasn't fixed yet. Continue"

## Severity

Substantial

## Priority

P1 - The current consumer freshness contract rejects the user's selected stable Harness release whenever the development branch advances.

## Context and constraints

- The current Harness dev workflow requires consumer gitlinks and reusable-workflow callers to equal the current Harness `dev` head.
- Merged PR #222 made agent-managed consumer refreshes follow Harness `dev`; that behavior conflicts with the stable-release pin contract now requested by the user.
- The archived task `harness-versioning-consumer-refresh` records that consumers choose their own refs and CI never rewrites consumer pins. The current user decision narrows this to the latest stable Harness release.
- At task capture, the latest stable release is `1.23.0`; the latest dev pre-release is `1.23.20-dev`.
- Consumer CI must validate exact immutable revisions. CI remains read-only and must not update gitlinks, caller refs, branches or PRs.
- A newer stable release may require a reviewed consumer refresh; a dev-only commit must not.
- Harness's own feature-PR freshness checks continue to compare against Harness `dev`.
- Scope is this Harness repository only. Do not modify consumer repositories. Target the Harness `dev` branch and keep the PR draft until the user decides otherwise.

## Acceptance criteria

- The stale-consumer scanner activates only when the latest published stable release contains the explicit consumer-pin policy marker; pre-policy stable releases leave existing consumers on their pinned workflow.

- Consumer CI requires the committed Harness gitlink and every reusable-workflow caller to use the same exact commit.
- The selected consumer pin is validated against the latest stable Harness release tag and commit.
- Advancing Harness `dev` without publishing a new stable release does not fail consumer freshness or stale-consumer notifications.
- Publishing a newer stable release makes older consumer pins stale through the existing read-only freshness mechanism.
- Missing, malformed or unresolvable stable release metadata fails closed with actionable diagnostics.
- Harness's own PR freshness gate continues to detect intervening Harness-owned changes on `dev`.
- Consumer integration and session workflows describe stable-release refreshes and remove the mandatory dev-first consumer refresh sequence.
- Automated tests cover stable tag selection, dev-only movement, stable-release advancement, invalid release metadata and existing target-base freshness behavior.
- Documentation links, formatting, repetition review, task/commit traceability and exact-head CI pass.

## Subtasks

- [x] Gate consumer scans on policy-bearing stable release | Add a stable-release marker and tests that preserve legacy consumers until publication.

- [x] Capture stable-pin correction plan | Record the request, scope, dependencies, acceptance criteria and ordered implementation plan.
- [x] Resolve latest stable release | Select and validate the highest stable release tag and commit.
- [x] Correct consumer CI freshness | Compare consumer pins with the latest stable release rather than Harness dev.
- [x] Correct stale consumer notifications | Trigger stale status only when the stable release advances.
- [x] Replace dev-first refresh guidance | Keep agent-managed reviewed refreshes tied to stable releases.
- [x] Document policy-bearing release rollout | Explain that pre-policy consumers keep their pinned workflow behavior until both gitlink and caller move to the first stable release containing this policy.
- [x] Add behavior regression coverage | Test stable selection, dev-only movement, stable advancement and failure cases.
- [ ] Validate exact PR head | Run focused tests, repository checks, overlap review and exact-head full CI after the activation-gate implementation.
- [x] Reconcile historical commit ownership | Preserve implementation commits with exact SHA mappings rather than rewriting history.
- [x] Reconcile PR state and current base | Merge current dev into the PR branch, revalidate the exact head and preserve the owner-controlled draft handoff.

## Pull-request allocation

- PR #228: open as a draft; exact-head full CI passed after the current-dev refresh. Await the user's readiness and merge decision.


## Historical commit mappings

| Commit SHA | Original task | Subtask label | Reason |
|---|---|---|---|
| 1ec1e924532f027146f559f4d5a133e07f595e1b | Stable-release consumer Harness pin policy | Correct consumer CI freshness | This implementation commit separates consumer stable-release freshness from Harness's own development-branch freshness. |
| a9e361e2c73f97e21cea661cc8b719dbbf25d535 | Stable-release consumer Harness pin policy | Replace dev-first refresh guidance | This implementation commit replaces the consumer's dev-first refresh sequence with reviewed stable-release refreshes. |
| 12581e981e387203a5034a5d4b5269fa1dce8321 | Stable-release consumer Harness pin policy | Replace dev-first refresh guidance | This implementation commit updates the remaining integration documentation and stable-release refresh guidance. |
| 01e708a764571f9f8bd9d6e9c765e244b85a3f99 | Stable-release consumer Harness pin policy | Document policy-bearing release rollout | The final documentation commit uses a task-title spelling variant; this row preserves exact ownership without rewriting the published commit. |


### Migration-note verification

- Added the policy activation rule to the root README, canonical consumer integration guide and Harness session workflow.
- Pre-policy consumers continue executing their pinned workflow until one reviewed PR updates both the submodule gitlink and every reusable-workflow caller to the exact first stable release commit containing the policy.
- Partial updates fail the exact-SHA gate; publication alone does not rewrite a consumer's pinned workflow.


### Top-30 repetition review

- No identical files were found.
- Removed the duplicated dev-only freshness sentence from the integration guide; the policy remains stated once in the post-integration refresh section and is referenced by the canonical workflow.
- Remaining repeated clusters are historical task mappings/CI evidence or intentional cross-entrypoint guidance between the workflow and consumer integration guide.
