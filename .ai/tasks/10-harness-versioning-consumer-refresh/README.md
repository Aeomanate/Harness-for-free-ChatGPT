# Harness versioning and consumer refresh

## Original request

“Mark the current first integration commit with tag 1.0. Any new harness version should automatically update during work on any consumer repo's PRs; ensure this is automated in CI for any PR. Bump the harness version starting with any new PR.”

## Severity

Substantial

## Context and constraints

- The initial Harness integration revision is `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`; immutable tag `1.0` must resolve to this exact commit.
- This PR is the first versioned Harness change and advances `VERSION` from the implicit `1.0` baseline to `1.1`.
- The earlier per-PR `VERSION` increment rule is superseded by the user's clarified release flow: Harness changes merge to `main`, then Harness CI automatically publishes the next immutable numeric tag. Consumer CI detects that tag and updates the consumer pin through a PR to `dev`.
- Consumer CI already uses the exact reusable-workflow revision resolved at run start and refreshes the execution copy of the Harness submodule to that SHA; the selected snapshot contains `VERSION`, while the manifest records the selected SHA separately from the pinned gitlink.
- Consumer committed gitlinks remain pinned and are not rewritten by CI; the Harness workflow caller must use `@main` to receive new releases automatically.
- Do not modify `main`, merge PRs, or rewrite history.

## Acceptance criteria

- Tag `1.0` is created once and permanently points to the initial integration commit.
- Harness PRs do not manually bump a version file; merging a Harness change to `main` triggers automatic next-version tag publication.
- Main pushes automatically publish the next immutable numeric version tag; non-main pushes do not consume a release version.
- Every consumer PR CI run refreshes its Harness execution checkout to the exact reusable workflow SHA; the immutable source snapshot contains `VERSION`, and the revision manifest keeps the selected SHA and pinned gitlink separate.
- Work-context ZIPs include `VERSION` from the selected Harness commit; their manifest records the exact commit and pinned gitlink.
- Consumer gitlinks and PR histories remain unchanged by CI.
- Local tests cover initial baseline tagging, automatic main-only version increments, idempotence and immutable-tag enforcement.

## Subtasks

- [x] Define release version contract | Establish the initial 1.0 baseline and immutable tag scheme.
- [ ] Correct release version lifecycle | Publish the next immutable numeric tag automatically after a Harness change reaches `main`; remove per-PR VERSION bump enforcement.
- [x] Publish immutable version tags | Add event-driven tag creation with fixed 1.0 target and main-only later releases (currently still depends on VERSION).
- [x] Refresh consumer PR execution | Confirm `@main` resolution and exact-SHA checkout without rewriting target gitlinks.
- [x] Version work-context evidence | Keep the selected VERSION file and exact commit alongside the pinned gitlink.
- [x] Test existing release lifecycle | Cover initial tag, PR bump, main publication and feature-branch gating.
- [ ] Test automatic release lifecycle | Cover automatic next-tag calculation on main, immutable tags and consumer detection.
- [x] Validate hosted CI | Verify push and PR checks on the exact branch head.

## Pull-request allocation

- PR: #11 Harness versioning and consumer refresh (targets `main`).

## Validation evidence

- Immutable tag `1.0` was published by the branch-push workflow and dereferences to `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`.
- The PR version-check workflow currently enforces the superseded per-PR VERSION increment; replace it with validation of automatic main-only tagging.
- Local fast/full Harness adapter checks and work-context tests passed before the branch was published.
- Existing consumer CI was verified to resolve the reusable workflow from `@refs/heads/main` and refresh its execution checkout to `job.workflow_sha`.


Hosted checks:

- [Harness push CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040170): passed workflow validation, fast checks, repetition review, PR body/commit gates and exact-head snapshot upload.
- [Version PR CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825055670): passed lifecycle tests and the exact `1.0` -> `1.1` bump.
- [Release CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49825040198): passed; verified immutable tag `1.0` remains on the baseline commit.
