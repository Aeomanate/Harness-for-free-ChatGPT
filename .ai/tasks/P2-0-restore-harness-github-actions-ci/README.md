# Restore Harness GitHub Actions CI

## Original request
Reconstruction from the user's request: provide a recovery plan for the repository's failing GitHub Actions workflow and record the work in the appropriate pull request.

## Severity
Substantial

## Priority

P2 — First within P2; core CI is restored, with owner-only permissions work remaining.

## Context and constraints

- Workflow: `.github/workflows/ci.yml`; GitHub reports it as active.
- The initial push runs on main and task branches failed with zero jobs and zero artifacts.
- Root cause confirmed by the user's GitHub Actions UI diagnostic: `.github/workflows/ci.yml` was rejected as an invalid workflow because both Fast gate step names contained unquoted colons followed by spaces. GitHub rejected YAML parsing before job creation; this was not a commit-message checker failure.
- Main was unprotected and had no required status checks when inspected.
- PR #7 and PR #10 address separate consumer-CI defects owned by [P0 consumer CI security and reliability](../P0-0-consumer-ci-security-and-reliability/README.md). Keep their implementation scope separate from Harness CI restoration.
- Do not weaken checks, skip required gates, or treat workflow runs with zero jobs as successful validation.
- Do not modify main directly, merge PRs, rewrite history or change repository administration settings without authorization.

## Recovery sequence

1. Capture workflow run, check-run, workflow-definition and repository event evidence.
2. Distinguish workflow parsing from job scheduling and runner allocation.
3. Compare push, draft-PR and non-draft-PR event routing.
4. Identify and document the root cause with reproducible evidence.
5. Apply the smallest workflow correction while preserving existing gates and artifact behavior.
6. Keep static workflow validation separate from hosted event/job validation.
7. Verify event-driven push, draft-PR and non-draft-PR modes on GitHub-hosted runners; push events must exercise fast checks and exact-head snapshot creation.
8. Revalidate PR #7 and PR #10 after CI restoration.
9. Configure required checks only after status names and behavior are stable; record permission limitations.

## Acceptance criteria

- The zero-job root cause is identified and supported by evidence.
- GitHub schedules the expected job for supported CI events.
- Push events on short-lived working branches run fast checks and build/upload an exact-head snapshot; draft PR events run fast checks and snapshots; non-draft PR events run full validation.
- Protected long-lived branch pushes do not rerun validation after a successful PR merge; release/tag publication remains a separate workflow.
- Same-repository PR `synchronize` events from `main` and `dev` still run because those branches are excluded from push validation.
- Required validation steps cannot be silently skipped or converted into a pass.
- Same-repository PR synchronize events do not allocate a second runner when the push event validates that branch; fork PR synchronize events remain validated.
- Fast/full reports and exact-head snapshot artifacts are uploaded for their corresponding modes.
- Hosted exact-head runs demonstrate fast and full adapter outcomes.
- PR #7 and PR #10 receive hosted validation after CI restoration.
- Required status checks are configured only after their names and behavior are stable.
- Task 04 real-consumer acceptance can proceed without relying on broken Harness CI.

## Subtasks

- [x] Capture failure evidence | Record zero-job runs, workflow revision and the user-provided GitHub YAML diagnostic.
- [x] Isolate scheduling failure | Confirm YAML parsing failed before job scheduling.
- [x] Verify Actions configuration | Confirm workflow is active and event-driven push/PR triggers are configured; record branch protection state.
- [ ] Restore draft after failed validation | Run #49096225145 showed GitHub denied the GITHUB_TOKEN GraphQL mutation despite pull-requests:write; requires an owner-approved credential or manual fallback.
- [x] Identify reproducible root cause | Record both invalid unquoted-colon step names.
- [x] Repair the responsible layer | Quote both step names without changing gate behavior.
- [x] Prevent duplicate same-repository runner jobs | The push event runs full validation for same-repository PR branches; the matching synchronize job is skipped before runner allocation. Fork PR synchronize events remain enabled.
- [x] Add regression coverage | Hosted actionlint validation parses every workflow; workflow-contract assertions check push/PR routing; commit-range regression covers task-label changes across history.
- [x] Pre-push validation command | Add and locally exercise `bash .github/scripts/pre-push-check.sh` against a synthetic outgoing branch; all 11 fast checks passed, including a two-commit task-label rename.
- [x] Validate event-driven CI modes | Final push run #49114804413 on head `64c8e2fd888924df4a9618fada195c087e178dc6` passed both PR gates, hosted workflow validation, fast/full adapters (11/11 each), repetition review, patch-applier contract and exact-head snapshot upload; matching same-repository PR synchronize run #49114810438 was skipped before runner allocation. Draft-PR fast/snapshot and non-draft PR full modes were separately verified in earlier runs.
- [x] Verify artifacts and reports | Fast and full reports uploaded; exact-head draft snapshot and full report verified.
- [x] Exclude post-merge validation | Keep `main` and `dev` out of push-triggered CI while preserving release publisher events and short-lived branch checks.
- [x] Preserve PR synchronize validation | Keep promotion and synchronization PR updates validated when long-lived branch pushes are excluded.
- [x] Preserve migration state | Carry PR #49's latest revalidation evidence and owner-action status into P2-0.
- [x] Complete review pass 4 | Review all eight implementation files and 22 authored commits; record remaining non-blocking permission and follow-up boundaries.
- [x] Revalidate consumer-CI fixes | Run PR #7 and corrected PR #10 through hosted CI after the Harness workflow is available on their base.
- [x] Enforce required checks | Active MainProtect ruleset protects the default branch and `dev` and requires the `validate` status context.

## Consumer-CI revalidation

- PR #7 exact-head push run [#49119211849](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49119211849) passed full repository checks and enforcement.
- PR #10 exact-head ready-event run [#49119033412](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49119033412) passed full repository checks and enforcement.

## Verification

- [PR #36 full CI](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50509057854) — commit and PR-body gates, workflow definitions, full repository checks, repetition review, and patch-applier contract passed.
- [PR #36 release lifecycle test](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/50509057870) — passed; release publishing remains separate from validation.

## Pull-request allocation

- PR #9: Task 09 diagnosis, workflow repair and local pre-push validation.
- PR #7 and PR #10 are closed; hosted revalidation completed after CI restoration (exact-head runs are linked above).
- PR #8 was closed as superseded by PR #10; the corrected PR uses the same tree on the intended branch.
- P0 consumer CI security and reliability owns real-consumer acceptance; Resume Builder PR #38 completed it using the PR #51 candidate [full run 50786633143](https://github.com/Aeomanate/ChatGPT-Resume-Builder/actions/runs/50786633143).


## Required-check configuration evidence (2026-12-28)

- Repository ruleset `MainProtect` (ID 29922125) is active for `~DEFAULT_BRANCH` and `refs/heads/dev`.
- The ruleset requires status context `validate` for both protected branch targets.
- The separate draft-restoration item remains pending: the prior GITHUB_TOKEN attempt was denied and still requires an owner-approved credential or manual fallback.
