# Reusable Work Harness

A repository-neutral set of assistant workflows, shell tools and CI building blocks for structured software and documentation work. It is designed to be consumed by target repositories as a Git submodule.

## Start here

1. Follow the [repository index](INDEX.md) for the Harness map and mandatory reading order.
2. Read the [session workflow](.ai/workflows/WORKFLOW.md) for the operating procedure.
3. For every consumer work-context package, and for consumer setup or integration changes, follow the canonical [integration guide](tools/harness/integration/README.md).

## Contents

- [`.ai/`](.ai/README.md) - shared standards, workflows and templates.
- [`tools/harness/core/`](tools/harness/core/README.md) - repository-neutral snapshots, adapter execution, validation and work-context packaging.
- [`tools/harness/utilities/`](tools/harness/utilities/README.md) - optional reusable maintenance tools.
- [`tools/harness/adapters/standard/`](tools/harness/adapters/standard/README.md) - shared baseline validation used by Harness CI.
- [`tools/harness/integration/`](tools/harness/integration/README.md) - canonical consumer setup, AI-instruction composition, CI and work-context guide.
- [`tools/harness/session/`](tools/harness/session/README.md) - session patch-tool contract and invocation.
- `.github/` - CI wiring for validating this Harness repository and the reusable consumer workflow.

## Branch routing and cleanup

All code-integration PRs target `dev`; never merge feature/task/maintenance work directly into `main`. One root problem has one owning PR: compare open dev PRs, unmerged task branches and merged dev PRs in the current release window before creating/continuing work, then repeat the scan after every dev merge and consolidate duplicate outcomes into the broadest related PR. See the canonical [PR uniqueness and consolidation review](.ai/workflows/PR_REVIEW.md#pr-uniqueness-and-consolidation). The only PR allowed into `main` is a release promotion from the exact current `dev` head; the only reverse-direction PR is the exact current `main` → `dev` synchronization. CI rejects any other PR targeting `main`. The only non-integration merges outside `dev` are maintenance-only refreshes that merge the exact current `dev` into an existing feature PR branch, and disposable cleanup-sink merges used only to retire already-integrated branches. Neither exception integrates feature work into a retained branch. The active `MainProtect` ruleset requires the exact `validate` status check for both `main` and `dev`; this is the merge-blocking gate for the routing policy. Keep the `CI` workflow job ID and display name `validate` aligned with that context. Disposable cleanup-sink PRs are the sole non-integration exception: they exist only to retire already-merged source branches and are never merged into `main` or `dev`.

For stale or merged branch removal, follow the canonical [redundant branch cleanup procedure](.ai/workflows/WORKFLOW.md#redundant-branch-cleanup). Verify every source commit and open-PR reference first. Unmerged work is reviewed and integrated through `dev`; already-integrated work is retired through a disposable sink and GitHub's delete-after-merge setting. The final sink is removed by the close-event merge-deleter, not by merging discarded work into a retained branch.

## Harness release flow

Harness development uses `main <- dev <- feature/*`. Merge feature PRs into `dev`; periodically promote the exact current `dev` head to `main` through a release PR, then merge `main` back into `dev` before the next feature integration. Use merge commits on both long-lived branches.

Release versions are derived from merge history and immutable tags; `VERSION` remains the historical `1.4` baseline marker and is never rewritten. Every counted feature-PR merge into `dev` triggers `publish-version.yml` and immediately publishes a new `1.M.D-dev` tag plus GitHub pre-release. `D` advances in first-parent merge order; duplicate push events are idempotent. Direct commits do not advance `D`. The required `main` → `dev` synchronization removes only dev PRs whose source commits are already reachable from main; unpromoted dev PRs remain counted in `D`, and the sync itself creates no development version. Each counted merge into `main` whose source commit is already reachable from `dev` publishes a stable `1.M.0` tag and GitHub Release; `M` increments. Each release description is a PR-by-PR table with **PR**, **Severity**, **Problem**, **Change** and **Author** columns. Severity is the highest non-empty original-task category on the source PR (**Substantial**, then **Additive**, then **Fixes**); rows are sorted in that order, with original merge order preserved within a category. The publisher requires exactly one valid three-row severity table with at least one actual original task; missing or malformed source severity metadata fails publication rather than being downgraded to **Unspecified**. Problem and Change are taken from the matching row in the dev-to-main promotion inventory; the author comes from source PR metadata. A development pre-release published before its promotion uses the source PR's concise `Release summary` field, then is replaced with the authoritative promotion-table row once that batch is promoted. PR execution logs remain PR-local and are excluded from release descriptions. The publisher's schema-marker-driven backfill reconstructs every eligible release description from immutable version tags and merge ancestry, merged PR metadata, exact promotion inventories and source PR severity tables. It is idempotent and updates release bodies only; tags and release metadata remain unchanged. Releases without a reconstructable PR window are reported and preserved. Missing or ambiguous PR identity fails publication rather than producing invented rows. The publisher writes immutable version tag refs only, never commits to protected branches or advances a mutable consumer channel. After the policy marker appears in a published stable release, consumers pin that exact stable commit in both the submodule and reusable-workflow callers. Until then, existing consumers retain the legacy dev baseline and new integrations wait for the policy-bearing release. Consumer CI fails stale active-baseline contexts and never creates pin-update PRs. Harness-scoped freshness checks block PRs when shared instructions, scripts or integration paths change.

Harness owns the branch and release lifecycle described here. Consumers retain their own branches, release process and workflow count. After the policy marker appears in a published stable release, they pin that exact stable commit by SHA.

## Consuming repositories

The Harness contains no application implementation or target-specific requirements. Target repositories own their project rules, optional CI overlay and domain checks.

### Migration from pre-policy consumer pins

A consumer whose `.harness` gitlink and reusable-workflow callers point to a commit that predates this policy continues to execute the workflow code at that pinned commit. New development-workflow code preserves the legacy dev baseline while the latest stable release lacks the marker. The policy activates for a consumer after a reviewed PR updates both the gitlink and every caller to the exact commit of the first stable Harness release containing it. Updating only one side fails closed. Publishing the release does not automatically change the workflow code already pinned by a consumer.
