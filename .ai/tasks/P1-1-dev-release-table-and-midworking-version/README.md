# Dev release table and mid-working version

## Original request

Require every PR merged directly into Harness `dev` since the latest `main` → `dev` synchronization to appear in the development promotion PR's header table, with its exact PR number and a short description. Validate that table against merged PR metadata and source PR bodies. Run the relevant checks on branch pushes and when a PR becomes ready for review, not on initial PR opening. Ensure each merge to `dev` publishes a new mid-working version.

## Severity

Substantial

## Priority

P1 — Release completeness and traceability are required before a development batch can be promoted to stable.

## Context and constraints

- Harness uses `main <- dev <- feature/*` with merge commits on both long-lived branches.
- The latest release-window boundary is the most recent reachable PR merged from `main` into `dev`.
- Only PRs whose base is `dev` count as direct development integrations. A PR merged into a stacked feature branch is represented by the final PR that merges that branch into `dev`.
- Preserve the existing merge-derived version model: every counted feature merge into `dev` produces `1.M.D-dev`; main-to-dev synchronization resets `D` without creating a version; direct commits do not advance `D`.
- Do not add a second version publisher or move stable publication away from the existing main-only release boundary.
- Initial PR opening is intentionally not a validation trigger. Branch pushes and `ready_for_review` are the validation events.
- Keep the implementation in Harness; do not impose this release-table policy on consuming repositories.

## Acceptance criteria

- A `dev` → `main` promotion PR places a `### Changes included in this development release` table at the start of `## Original task`, before the severity table, using exact `PR` and `Change` columns.
- The table contains every PR merged directly into `dev` after the latest reachable main-to-dev synchronization, in merge order.
- Each row links the exact PR number and provides a short description traceable to the source PR title and `Original task` body.
- Missing, extra, duplicate, malformed, stale, untraceable or unreachable PR rows fail validation.
- A push to `dev` validates the open promotion PR when one exists; a `ready_for_review` event validates the promotion PR again.
- Initial PR-open events do not trigger the main CI or version-check workflows; branch pushes and ready events do.
- The version publisher remains triggered by pushes to `dev` and creates a new `1.M.D-dev` tag and GitHub pre-release for each counted feature merge.
- The version lifecycle test and workflow-contract checks cover the triggers and table validation.
- Agentic workflow documentation defines the release-table rule and update procedure.

## Subtasks
- [x] Implement dev release contract | Add the merged-PR table checker, push/ready gates, workflow rules and immediate dev pre-releases.

- [x] Add dev release-table validation | Compare the promotion table with merged PRs, source bodies and dev ancestry.
- [x] Restrict validation events | Run CI and version checks on pushes and ready-for-review only.
- [x] Publish every dev pre-release immediately | Create the `1.M.D-dev` GitHub Release on the same dev push as its immutable tag.
- [x] Document the agentic release contract | Define table ownership, merge window and mid-working version behavior.
- [ ] Validate hosted workflow behavior | Confirm push-to-dev and ready-event gates on real runner events.
- [x] Record hosted push evidence | Record the successful fast CI and version lifecycle run results.
- [x] Update the current development promotion PR | Add the complete header table to the open `dev` → `main` PR.
- [ ] Review branch cleanup | Remove only inactive branches through the existing close-event merge-deleter workflow.

## Pull-request allocation

- One focused Harness PR targeting `dev` for the release-table checker, CI trigger changes, workflow guidance and regression tests.
- Operational cleanup of stale branches is separate from the implementation PR and does not merge into `main` or `dev`.

## Hosted validation

- Push CI run [51185622794](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51185622794) passed workflow-definition checks, fast repository checks, repetition review, patch-applier contract and exact-head snapshot upload. PR-specific commit/body gates were skipped because the branch push completed before PR #56 was created.
- Version-check run [51185622764](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51185622764) passed the release lifecycle test. The baseline VERSION comparison was skipped because no associated PR existed at that event time.
- The first push event completed after the branch had already advanced beyond its event SHA; GitHub associated PR #56 with the run, but the PR-specific commit/body gates were skipped because the event SHA no longer matched the current PR head. The ready event will validate the current head.

## Handoff

- No release PR is merged by this task.
- Full validation is required when the implementation PR is marked ready.
