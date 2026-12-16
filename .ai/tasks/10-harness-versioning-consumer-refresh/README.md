# Harness versioning and consumer refresh

## Original request

“Mark the current first integration commit with tag 1.0. Any new harness version should automatically update during work on any consumer repo's PRs; ensure this is automated in CI for any PR. Bump the harness version starting with any new PR.”

## Severity

Substantial

## Context and constraints

- The initial Harness integration revision is `ec2e45c3e3d47a7f6ab2ceb0f7f62d61d68ad222`; immutable tag `1.0` must resolve to this exact commit.
- This PR is the first versioned Harness change and advances `VERSION` from the implicit `1.0` baseline to `1.1`.
- Every later Harness PR must advance the two-part version exactly once; its release tag is published only after the change reaches `main`.
- Consumer CI already uses the exact reusable-workflow revision resolved at run start and refreshes the execution copy of the Harness submodule to that SHA; the selected snapshot contains `VERSION`, while the manifest records the selected SHA separately from the pinned gitlink.
- Consumer committed gitlinks remain pinned and are not rewritten by CI; the Harness workflow caller must use `@main` to receive new releases automatically.
- Do not modify `main`, merge PRs, or rewrite history.

## Acceptance criteria

- Tag `1.0` is created once and permanently points to the initial integration commit.
- Every Harness PR, including drafts, must bump `VERSION` exactly one minor step.
- Main pushes publish an immutable matching version tag; branch pushes may only bootstrap the initial `1.0` tag.
- Every consumer PR CI run refreshes its Harness execution checkout to the exact reusable workflow SHA; the immutable source snapshot contains `VERSION`, and the revision manifest keeps the selected SHA and pinned gitlink separate.
- Work-context ZIPs include `VERSION` from the selected Harness commit; their manifest records the exact commit and pinned gitlink.
- Consumer gitlinks and PR histories remain unchanged by CI.
- Local tests cover version validation, baseline tagging, main-only publication, idempotence and rejection of unversioned/incorrect bumps.

## Subtasks

- [ ] Define release version contract | Add the initial baseline, `VERSION` and exact one-step PR bump validation.
- [ ] Publish immutable version tags | Add event-driven tag creation with fixed 1.0 target and main-only later releases.
- [ ] Refresh consumer PR execution | Confirm `@main` resolution and exact-SHA checkout without rewriting target gitlinks.
- [ ] Version work-context evidence | Keep the selected VERSION file and exact commit alongside the pinned gitlink.
- [ ] Test release lifecycle | Cover initial tag, PR bump, main publication and feature-branch gating.
- [ ] Validate hosted CI | Verify push and PR checks on the exact branch head.

## Pull-request allocation

- PR: Harness versioning and consumer refresh (targets `main`).
