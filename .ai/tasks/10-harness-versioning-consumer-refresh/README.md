# Harness versioning and consumer refresh

## Original request

“Mark the current first integration commit with tag 1.0. Any new harness version should automatically update during work on any consumer repo's PRs; ensure this is automated in CI for any PR. Bump the harness version starting with any new PR.”

## Severity

Substantial

## Context and constraints

- The initial Harness integration revision is `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`; immutable tag `1.0` must resolve to this exact commit.
- Historical implementation: the first versioned Harness change advanced `VERSION` from the implicit `1.0` baseline to `1.1`.
- Harness PRs do not edit `VERSION` or publish tags.
- The Harness repository uses `main <- dev <- feature/*`; merges into `main` advance `M`, while the subsequent main-to-dev synchronization resets `D` to zero without incrementing it.
- The existing `VERSION=1.4` file is immutable baseline metadata at commit `14637c9871b1c8b66a225bf6ea73c335c7ad9b32`; it is not the current release version and is never rewritten.
- Each counted dev merge publishes immutable `1.M.D-dev` and a GitHub pre-release; a main promotion publishes stable `1.M.0` and a GitHub Release. The baseline tag `1.4.0` is created only with the first main release.
- Consumer repositories choose their own branching, release and CI workflow structure. The Harness branch policy is not inherited by consumers.
- Consumer CI uses the exact reusable-workflow revision resolved at run start and refreshes the execution copy of the Harness submodule to that SHA; the selected snapshot contains `VERSION`, while the manifest records the selected SHA separately from the pinned gitlink.
- Consumer committed gitlinks remain pinned and are not rewritten by CI. Consumers may follow `@main`, a release tag, another branch or an exact commit; Harness does not require a particular ref.
- A consumer may adopt a dedicated post-integration refresh PR: branch from its selected integration branch, update the gitlink and workflow ref together, summarize every intervening release, and target that integration branch. Do not auto-bump unrelated consumer PRs.
- Do not modify `main` or merge PRs. History may be rewritten only after explicit user approval, and only to correct metadata on assistant-authored commits from this task when required by repository validation; preserve commit content, order and all other commits.

## Updated user decisions

- Version format is `1.M.D`: `M` counts merges into `main`; `D` counts merges into `dev` since the latest main-to-dev synchronization, starting at zero.
- Consumers keep their existing branch strategy; if none exists, suggest `main <- dev <- feature/*`. Consumer repositories may use any number of caller workflows.
- The default consumer setup is one caller workflow with optional inputs; multiple caller workflows are supported.
- The consumer caller may select `@main`, a release tag, another branch or an exact commit. Harness CI must not require `@main`.
- History rewriting is permitted after explicit user approval only to correct assistant-authored commit metadata required by repository validation; preserve commit content, order and all other commits.

## Acceptance criteria

- Tag `1.0` is created once and permanently points to the initial integration commit.
- Every PR, including `main` → `dev` synchronization, leaves the baseline `VERSION` file unchanged.
- A counted merge commit into `dev` advances `D` and publishes immutable `1.M.D-dev` plus a GitHub pre-release.
- A merge commit into `main` advances `M` and publishes stable `1.M.0` plus a GitHub Release only when its source commit is already reachable from `dev`; first-parent history determines counters, not source eligibility.
- The subsequent merge of `main` back into `dev` resets `D` without publishing a duplicate tag or changing `VERSION`.
- Direct pushes and non-merge commits do not advance versions; release branches use merge-commit strategy.
- Consumers select their own reusable-workflow ref and CI topology; Harness does not rewrite consumer gitlinks or require automatic pin-update PRs.
- When a consumer calls the reusable workflow, that run refreshes its Harness execution checkout to the exact reusable-workflow SHA; the immutable source snapshot contains `VERSION`, and the revision manifest keeps the selected SHA and pinned gitlink separate.
- Work-context ZIPs include `VERSION` from the selected Harness commit; their manifest records the exact commit and pinned gitlink.
- Consumer gitlinks and PR histories remain unchanged by CI.
- The publisher creates tag refs and GitHub Releases only; it never pushes generated commits to protected branches. If dev changes workflow files not yet present on default `main`, it defers GitHub pre-release creation while retaining the immutable `-dev` tag, then backfills the release from a later main-side run. The active ruleset requires PR merges and has no bypass actors.
- Merged feature branches are automatically deleted by the repository setting; version tags remain independent refs.
- Local tests cover dev pre-releases, stable main releases, baseline-tag timing, sync reset, integrated feature sources outside first-parent history, rejection of unintegrated main sources, direct-push exclusion, branch-ref immutability, idempotence and immutable-tag conflicts.
- Consumer refresh guidance creates a dedicated feature PR into the consumer's selected integration branch and includes a concise, sourced summary of every intervening release's abilities, scripts and restrictions.

## Subtasks

- [x] Define release version contract | Migrate the baseline to `1.M.D` with a resettable dev counter.
- [x] Publish immutable version tags and releases | Use `1.M.D-dev` pre-releases and `1.M.0` stable releases without branch writes.
- [x] Refresh consumer PR execution | Preserve exact-SHA checkout while allowing consumer-selected refs and pinned gitlinks.
- [x] Version work-context evidence | Keep the selected VERSION file and exact commit alongside the pinned gitlink.
- [x] Test release lifecycle | Cover both release channels, reset, synchronization, idempotence, tag integrity and protected-branch immutability.
- [x] Automate three-part merge version | Advance dev/main counters and reset `D` after main-to-dev synchronization.
- [x] Document release and consumer flexibility | Clarify Harness-only release flow and caller-owned consumer CI.
- [x] Publish immutable release channels | Document deferred pre-release backfill until workflow files are present on default main.
- [x] Clarify approved history rewrite exception | Restrict metadata corrections to explicitly approved assistant-authored commits.
- [x] Validate hosted release CI | Verify tag and GitHub Release publication on real main/dev merge events.
- [x] Accept integrated merge sources | Validate full dev ancestry and reject unintegrated main-only sources.
- [x] Document consumer refresh PR notes | Require release-by-release abilities, scripts, restrictions and source links in a feature PR.

## Pull-request allocation

- PR: #11 Harness versioning and consumer refresh (historical; targets `main`).
- Current implementation PR: [#19](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/19), targeting `dev`.
- Release-publisher ancestry correction: [PR #27](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/27), targeting `main`.
- Main-to-dev synchronization after the correction: [PR #29](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/29), targeting `dev`.
- Stable promotion and deferred release backfill: [PR #30](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/30), targeting `main`.
- Final main-to-dev synchronization: [PR #31](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/31), targeting `dev`.

## Validation evidence

- Immutable tag `1.0` was published by the branch-push workflow and dereferences to `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`.
- The PR version-check workflow rejects all manual `VERSION` edits; merge-derived tags own the three-part release version.
- Local fast/full Harness adapter checks and work-context tests passed before the branch was published.
- Consumer CI resolves the caller-selected reusable-workflow ref to `job.workflow_sha`; the target may choose a branch, tag or commit.

Hosted checks:

- [Harness push CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040170): passed workflow validation, fast checks, repetition review, PR body/commit gates and exact-head snapshot upload.
- [Version PR CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825055670): passed lifecycle tests and the exact `1.0` -> `1.1` bump.
- [Release CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040198): passed; verified immutable tag `1.0` remains on the baseline commit.

## Automatic release validation

- [x] Hosted Harness PR #15 version workflow run [50050865055](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50050865055) passed the release-lifecycle simulation and verified that PRs leave `VERSION` unchanged.
- [x] The lifecycle test covers dev pre-releases, stable main releases, baseline-tag timing, sync reset, immutable tags, idempotent reruns, no branch writes and rejection of manual `VERSION` changes.
- [x] Hosted release validation | Verify the publisher on real main/dev merge events, including delayed stable-release backfill.
- [PR #27 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504726367) and [release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504726455) passed.
- [PR #29 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504893399) and [release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504893462) passed.
- [PR #30 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50505129847) and [release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50505129934) passed.
- [PR #31 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50505306785) and [release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50505306799) passed.
- [Development publisher](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50504964849) passed after synchronization and reset D at M=8.
- [Stable publisher](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50505215681) passed after promotion, verified immutable tags, and published stable releases 1.6.0, 1.7.0, 1.8.0 and 1.9.0 without modifying protected branch refs.
