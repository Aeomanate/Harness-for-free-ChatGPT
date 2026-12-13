# Restore Harness GitHub Actions CI

## Original request
Reconstruction from the user's request: provide a recovery plan for the repository's failing GitHub Actions workflow and record the work in the appropriate pull request.

## Severity
Substantial

## Context and constraints

- Current main: `a6b17eb9a8f6b75b52fc8b24a1faf7b8ccfbcf3a`.
- Workflow: `.github/workflows/ci.yml`; GitHub reports it as active.
- Multiple push-triggered workflow runs on main and task branches completed as failures with zero jobs and zero artifacts. The latest inspected main run is [#49039238396](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49039238396).
- The run record shows a created and started workflow run, but the jobs endpoint returns zero jobs and the commit check-runs endpoint returns zero check runs. No job logs or uploaded artifacts exist for the inspected runs.
- Root cause confirmed from the user's GitHub Actions UI diagnostic: `.github/workflows/ci.yml` is rejected as an invalid workflow because line 71 contains an unquoted step name with a colon followed by a space. The same YAML scalar defect appears in the Fast gate 2 step name. GitHub reports a YAML syntax error before job creation, explaining the zero-job runs; this is not a commit-message checker failure.
- The workflow itself is active. Main is currently unprotected and has no required status checks.
- PR #7 and PR #8 address separate Task 04 consumer-CI defects. Keep their implementation scope separate from Harness CI restoration.
- Do not weaken checks, skip required gates, or treat a workflow run with zero jobs as a successful validation.
- Do not modify main directly, merge PRs, rewrite history or change repository administration settings without authorization.

## Recovery sequence

1. Diagnose workflow scheduling before editing CI implementation. Capture the workflow run, check-suite, check-run, workflow-definition and repository event evidence for representative main, PR and manual-dispatch runs.
2. Separate workflow parsing/trigger evaluation from job scheduling and runner allocation. Use a minimal isolated control workflow or temporary branch to test GitHub Actions scheduling without changing the production CI contract.
3. Compare push, pull-request and workflow-dispatch behavior. Verify the workflow file revision selected for each event and inspect repository Actions availability, permissions and relevant GitHub diagnostics where accessible.
4. Identify and document the root cause with reproducible evidence. If connector/API diagnostics are insufficient, record the exact GitHub Actions UI evidence or owner action required; do not guess.
5. Apply the smallest correction to the responsible workflow/configuration layer. Preserve the existing fast/full lifecycle, PR-format gates, repetition review, patch-applier contract, snapshot generation and artifact upload.
6. Add regression checks for the discovered cause and for the expected event-to-job routing. Keep static workflow validation separate from proof that GitHub scheduled and executed a job.
7. Verify the repaired workflow on exact heads: push fast checks, draft PR fast checks, non-draft PR full checks, and workflow_dispatch fast and snapshot modes. Confirm jobs, step outcomes, reports and exact-head snapshot artifacts.
8. Revalidate PR #7 and PR #8 after the Harness CI repair. Resolve any failures exposed by the first real hosted runs.
9. Once status-check names and behavior are stable, configure required branch protection checks and verify that a failing or missing check blocks merging. Record any required repository-owner action separately.

## Acceptance criteria

- The root cause of zero-job workflow failures is identified and supported by reproducible evidence.
- GitHub schedules at least one expected job for each supported CI event.
- Push, draft PR, non-draft PR and manual fast/snapshot modes follow the documented routing contract.
- No required validation step is silently skipped or converted into a pass.
- Fast and full reports are uploaded when their corresponding checks run; snapshot mode produces an artifact tied to the exact triggering commit.
- Exact-head hosted runs demonstrate the fast and full adapter outcomes, not merely workflow syntax validity.
- PR #7 and PR #8 receive hosted validation after CI restoration.
- Required status checks are configured only after their names and behavior are stable; any permission limitation is recorded explicitly.
- Task 04 real-consumer acceptance can proceed without relying on a broken Harness CI workflow.

## Subtasks

- [x] Capture failure evidence | Record representative run metadata, job/check-run results, diagnostics and workflow revisions.
- [x] Isolate scheduling failure | GitHub's invalid-workflow diagnostic confirms parsing fails before job scheduling.
- [ ] Verify Actions configuration | Inspect workflow state, repository availability, permissions and required event capabilities.
- [x] Identify reproducible root cause | Record the unquoted-colon YAML scalar error at line 71 and the matching second step-name defect.
- [x] Repair the responsible layer | Quote both Fast gate step names without changing validation behavior.
- [ ] Add regression coverage | Check the discovered cause and expected event-to-job routing.
- [x] Pre-push validation command | Run one local gate for outgoing commit messages, workflow definitions and fast checks.
- [ ] Validate all CI modes | Run exact-head push, draft, non-draft and manual fast/snapshot scenarios.
- [ ] Verify artifacts and reports | Confirm exact-head snapshot and expected fast/full evidence uploads.
- [ ] Revalidate consumer-CI fixes | Run PR #7 and PR #8 through restored hosted CI and resolve surfaced failures.
- [ ] Enforce required checks | Configure and verify branch protection after status-check behavior is stable.

## Pull-request allocation

- PR #9: Task 09 recovery plan, diagnosis, workflow repair and local pre-push validation. Hosted verification remains in progress.
- PR #7 and PR #8 remain separate Task 04 implementation PRs; validate them after PR #9 restores hosted CI.
- Task 04 owns real-consumer runtime acceptance after the CI and consumer-CI fixes are integrated.
