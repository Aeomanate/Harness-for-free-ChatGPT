# Harness versioning and consumer refresh

## Original request

“Mark the current first integration commit with tag 1.0. Any new harness version should automatically update during work on any consumer repo's PRs; ensure this is automated in CI for any PR. Bump the harness version starting with any new PR.”

## Severity

Substantial

## Context and constraints

- The initial Harness integration revision is `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`; immutable tag `1.0` must resolve to this exact commit.
- This PR is the first versioned Harness change and advances `VERSION` from the implicit `1.0` baseline to `1.1`.
- Harness PRs do not edit `VERSION` or publish tags.
- After a change merges to `main`, Harness CI advances `VERSION` by one minor step and publishes the matching immutable tag at the resulting main commit.
- Consumer CI detects the latest published tag and opens a pin-update PR against consumer `dev`.
- Consumer CI already uses the exact reusable-workflow revision resolved at run start and refreshes the execution copy of the Harness submodule to that SHA; the selected snapshot contains `VERSION`, while the manifest records the selected SHA separately from the pinned gitlink.
- Consumer committed gitlinks remain pinned and are not rewritten by CI; the Harness workflow caller must use `@main` to receive new releases automatically.
- Do not modify `main`, merge PRs, or rewrite history.

## Acceptance criteria

- Tag `1.0` is created once and permanently points to the initial integration commit.
- Harness PRs must leave `VERSION` unchanged.
- A push to `main` automatically advances `VERSION` exactly one minor step and publishes an immutable matching tag.
- Consumer automation detects the new tag and opens a pin-update PR against `dev`.
- Main pushes publish an immutable matching version tag; branch pushes may only bootstrap the initial `1.0` tag.
- Every consumer PR CI run refreshes its Harness execution checkout to the exact reusable workflow SHA; the immutable source snapshot contains `VERSION`, and the revision manifest keeps the selected SHA and pinned gitlink separate.
- Work-context ZIPs include `VERSION` from the selected Harness commit; their manifest records the exact commit and pinned gitlink.
- Consumer gitlinks and PR histories remain unchanged by CI.
- Local tests cover version validation, baseline tagging, main-only publication, idempotence and rejection of unversioned/incorrect bumps.

## Subtasks

- [x] Define release version contract | Keep the initial baseline and two-part monotonic version.
- [x] Publish immutable version tags | Add event-driven tag creation with fixed 1.0 target and main-only later releases.
- [x] Refresh consumer PR execution | Confirm `@main` resolution and exact-SHA checkout without rewriting target gitlinks.
- [x] Version work-context evidence | Keep the selected VERSION file and exact commit alongside the pinned gitlink.
- [x] Test release lifecycle | Cover initial tag, automatic main publication, idempotence and feature-branch gating.
- [x] Automate main release version | Advance `VERSION` and publish the next tag after merge.
- [x] Validate hosted CI | Verify push and PR checks on the exact branch head.

## Pull-request allocation

- PR: #11 Harness versioning and consumer refresh (targets `main`).

## Validation evidence

- Immutable tag `1.0` was published by the branch-push workflow and dereferences to `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`.
- The PR version-check workflow previously enforced a per-PR bump; this is superseded by the main-only automatic release flow.
- Local fast/full Harness adapter checks and work-context tests passed before the branch was published.
- Existing consumer CI was verified to resolve the reusable workflow from `@refs/heads/main` and refresh its execution checkout to `job.workflow_sha`.


Hosted checks:

- [Harness push CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040170): passed workflow validation, fast checks, repetition review, PR body/commit gates and exact-head snapshot upload.
- [Version PR CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825055670): passed lifecycle tests and the exact `1.0` -> `1.1` bump.
- [Release CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040198): passed; verified immutable tag `1.0` remains on the baseline commit.


## Automatic release validation

- [x] Hosted Harness PR #15 version workflow run [50050865055](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50050865055) passed the release-lifecycle simulation and verified that PRs leave `VERSION` unchanged.
- [x] The lifecycle test covers baseline tag creation, automatic main-only increments, immutable tags, idempotent reruns and rejection of manual PR version changes.

## Supersession

The original two-part `MAJOR.MINOR` scheme is historical. Task 14 owns the current `1.M.D` merged-PR counters and consumer workflow boundaries; do not restore per-PR version bumps or require consumer repositories to adopt Harness release automation.
