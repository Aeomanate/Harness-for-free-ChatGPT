# Harness three-part release flow and consumer boundaries

## Original request

Adjust Harness release automation for periodic `dev` → `main` merges. Track versions as `1.<merge-to-main-count>.<merge-to-dev-count>`; reserve major version `2` for an undefined future use. Reuse the useful parts of the job-finding project's branch/release approach without making Harness impose a release workflow on consumer repositories.

## Decisions and constraints

- `1.M.D` is the Harness repository's version format. `M` counts merged PRs into Harness `main`; `D` counts merged PRs into Harness `dev`. Counters are cumulative from the version baseline; neither resets the other.
- Rollout baseline: existing `VERSION=1.4` is interpreted as `1.4.0` (`M=4`, `D=0`) at baseline commit `14637c9871b1c8b66a225bf6ea73c335c7ad9b32`; existing two-part tags remain immutable.
- A merged PR into `dev` advances `D` and updates `VERSION`; it does not publish a release tag.
- A merged PR into `main` advances `M`, retains the current `D`, updates `VERSION` and publishes the matching immutable `1.M.D` tag.
- Count merged PRs from GitHub's merge records, bounded by the triggering merge timestamp. Repeated or stale workflow events must not double-increment or downgrade a branch's version.
- The publisher listens for merged-PR events and narrowly filtered branch pushes when publisher files change. The push path covers the first merge that introduces the workflow and is a no-op for non-PR pushes.
- PRs never manually bump `VERSION`; merge automation owns it.
- This release flow applies only to the Harness repository. Consumers own their own CI, branch, version, release, tag, GitHub Release and deployment workflows.
- Consumers may retain one or many CI workflows. The default suggestion is one CI entry point with optional target-specific requests; multiple workflows are valid and must not be consolidated by Harness integration.
- If a consumer has no branch model, suggest permanent `dev`, feature branches → `dev`, and a separately approved `dev` → `main` release PR. This is optional guidance, never a CI restriction.
- Consumer CI may call the reusable workflow from a moving branch, a tag or a commit SHA. The example uses `@main` as the automatic-update default; the workflow still checks out the exact resolved SHA.

## Subtasks

- [x] Implement merge-driven release counters | Add cumulative dev/main merge counting and immutable main tags.
- [x] Preserve consumer workflow ownership | Keep consumer CI, branches and releases optional and consumer-owned.
- [x] Validate release lifecycle | Test idempotence, stale events, PR immutability and immutable tags.

## Acceptance criteria

- [x] Harness publisher handles merged PRs targeting `main` and `dev` only.
- [x] `dev` merges advance only the third version component and publish no tag.
- [x] `main` merges advance only the second version component, preserve the third and publish an immutable three-part tag.
- [x] Version counters are derived from merged PR records and bounded by the event timestamp; duplicate and stale events are idempotent and cannot downgrade a branch.
- [x] Harness PRs leave `VERSION` unchanged.
- [x] Consumer integration explicitly leaves branch, CI and release workflow design to the consumer.
- [x] Consumer CI supports arbitrary valid reusable-workflow refs and both legacy two-part and current three-part Harness versions.
- [x] The release lifecycle test runs in both fast and full Harness adapter groups.
- [x] Validate workflow definitions on a hosted runner (actionlint and all 12 fast checks passed).
- [ ] Create the permanent Harness `dev` branch from final `main` after concurrent main-targeted work is settled.

## Validation evidence

- [x] Release lifecycle simulation — dev increments, main increments, idempotence, stale-event protection, main-only immutable tags, manual PR bump rejection and tag immutability passed.
- [x] Fast standard adapter — 12 checks passed, including the release lifecycle contract.
- [x] YAML syntax parse — publisher workflow, consumer reusable workflow and target caller example parsed successfully.
- [x] Hosted workflow validation — actionlint passed and all 12 fast checks passed on the same implementation tree; the later history rewrite changed commit metadata and task-record labels only.
- [x] Final commit subject format — the task-linked subject passed the commit checker locally.
- [x] Harness version validation — the final release workflow version check passed.
- [ ] Full adapter checks — deferred while this PR remains draft.

## Implementation

- `.github/workflows/publish-version.yml` owns the Harness merged-PR and matching push triggers.
- The bootstrap push trigger is path-filtered to publisher file changes; concurrency is serialized independently per target branch.
- `tools/harness/utilities/publish_version.sh` calculates counters, updates `VERSION` and publishes main-only tags.
- `tools/harness/utilities/test_versioning.sh` exercises dev/main increments, idempotence, stale events, immutable tags and PR immutability.
- `tools/harness/adapters/standard/ci.json` runs the release lifecycle test in fast and full validation.
- `tools/harness/integration/README.md` owns consumer workflow and branch-model boundaries.
- `.github/workflows/consumer-ci.yml` accepts pinned or moving refs while recording and checking the exact resolved workflow SHA.

## Handoff notes

The current Harness repository has `main` but no `dev` branch. Do not create `dev` from a stale head while another main-targeted PR is in flight. This PR is stacked on PR #17's `workflow/single-entrypoint` branch to avoid colliding with its `consumer-ci.yml` work; retarget it to `main` after PR #17 merges.
