# Harness versioning and consumer refresh

## Original request

“Mark the current first integration commit with tag 1.0. Any new harness version should automatically update during work on any consumer repo's PRs; ensure this is automated in CI for any PR. Bump the harness version starting with any new PR.”

## Severity

Substantial

## Context and constraints

- The initial Harness integration revision is `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`; immutable tag `1.0` must resolve to this exact commit.
- Historical implementation: the first versioned Harness change advanced `VERSION` from the implicit `1.0` baseline to `1.1`.
- Harness PRs do not edit `VERSION` or publish tags.
- The Harness repository uses `main <- dev <- feature/*`; merge commits into `dev` advance `D`, merges into `main` advance `M` and reset `D` to zero, and main-to-dev synchronization does not increment `D`.
- Harness CI publishes immutable `1.M.D` tags for development merges and main releases; the existing `1.4` state migrates to baseline `1.4.0` at commit `14637c9871b1c8b66a225bf6ea73c335c7ad9b32`.
- Consumer repositories choose their own branching, release and CI workflow structure. The Harness branch policy is not inherited by consumers.
- Consumer CI uses the exact reusable-workflow revision resolved at run start and refreshes the execution copy of the Harness submodule to that SHA; the selected snapshot contains `VERSION`, while the manifest records the selected SHA separately from the pinned gitlink.
- Consumer committed gitlinks remain pinned and are not rewritten by CI. Consumers may follow `@main`, a release tag, another branch or an exact commit; Harness does not require a particular ref.
- Do not modify `main`, merge PRs, or rewrite history.

## Updated user decisions

- Version format is `1.M.D`: `M` counts merges into `main`; `D` counts merges into `dev` since the preceding merge into `main`, starting at zero.
- Consumers keep their existing branch strategy; if none exists, suggest `main <- dev <- feature/*`. Consumer repositories may use any number of caller workflows.
- The default consumer setup is one caller workflow with optional inputs; multiple caller workflows are supported.
- The consumer caller may select `@main`, a release tag, another branch or an exact commit. Harness CI must not require `@main`.

## Acceptance criteria

- Tag `1.0` is created once and permanently points to the initial integration commit.
- Harness PRs must leave `VERSION` unchanged except a `main` → `dev` synchronization PR, which carries the generated main version.
- A merge commit into `dev` advances `D` once and publishes an immutable matching tag.
- A merge commit into `main` advances `M`, resets `D` to zero and publishes an immutable matching tag.
- A merge of `main` back into `dev` synchronizes `VERSION` without incrementing `D` or publishing a duplicate tag; this is the only PR allowed to carry a generated `VERSION` change.
- Direct pushes and non-merge commits do not advance versions; release branches use merge-commit strategy.
- Consumers select their own reusable-workflow ref and CI topology; Harness does not rewrite consumer gitlinks or require automatic pin-update PRs.
- When a consumer calls the reusable workflow, that run refreshes its Harness execution checkout to the exact reusable-workflow SHA; the immutable source snapshot contains `VERSION`, and the revision manifest keeps the selected SHA and pinned gitlink separate.
- Work-context ZIPs include `VERSION` from the selected Harness commit; their manifest records the exact commit and pinned gitlink.
- Consumer gitlinks and PR histories remain unchanged by CI.
- Local tests cover two- and three-part version validation, baseline migration, dev increments, main increments/reset, main-to-dev synchronization, idempotence and immutable tags.

## Subtasks

- [x] Define release version contract | Migrate the baseline to `1.M.D` with a resettable dev counter.
- [x] Publish immutable version tags | Tag every counted dev merge and main release without moving existing tags.
- [x] Refresh consumer PR execution | Preserve exact-SHA checkout while allowing consumer-selected refs and pinned gitlinks.
- [x] Version work-context evidence | Keep the selected VERSION file and exact commit alongside the pinned gitlink.
- [x] Test release lifecycle | Cover dev/main counters, reset, synchronization, idempotence and immutable tags.
- [x] Automate three-part merge version | Advance dev/main counters and reset `D` after main merges.
- [x] Document release and consumer flexibility | Clarify Harness-only release flow and caller-owned consumer CI.
- [ ] Validate hosted release CI | Verify main/dev merge publication on real hosted runners.

## Pull-request allocation

- PR: #11 Harness versioning and consumer refresh (historical; targets `main`).
- Current implementation PR: [#19](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/19), targeting `dev`.

## Validation evidence

- Immutable tag `1.0` was published by the branch-push workflow and dereferences to `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`.
- The PR version-check workflow rejects manual `VERSION` edits; merge automation owns three-part increments on `dev` and `main`.
- Local fast/full Harness adapter checks and work-context tests passed before the branch was published.
- Consumer CI resolves the caller-selected reusable-workflow ref to `job.workflow_sha`; the target may choose a branch, tag or commit.


Hosted checks:

- [Harness push CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040170): passed workflow validation, fast checks, repetition review, PR body/commit gates and exact-head snapshot upload.
- [Version PR CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825055670): passed lifecycle tests and the exact `1.0` -> `1.1` bump.
- [Release CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040198): passed; verified immutable tag `1.0` remains on the baseline commit.


## Automatic release validation

- [x] Hosted Harness PR #15 version workflow run [50050865055](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50050865055) passed the release-lifecycle simulation and verified that PRs leave `VERSION` unchanged.
- [x] The lifecycle test covers baseline migration, dev/main counters, reset, main-to-dev synchronization, immutable tags, idempotent reruns and rejection of manual PR version changes.
