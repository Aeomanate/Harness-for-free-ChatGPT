# Dev PR uniqueness and consolidation

## Original request

“After each merge to dev ensure the pr is unique and have unique effort in the dev. So, we wouldn't have PRs that fix one problem three times in one dev release. All such repeated work must go to one PR - you must recognize it and reconsider working in 'current new pr' - in favor to move the work to more general and related pr to dev.”

## Problem

The current task-first process says to compare a requested outcome against existing owners, but it does not define a mandatory comparison against all open dev PRs, unmerged work branches and PRs already merged in the current development release window. It also does not require a post-merge audit of the remaining work. This allows multiple PRs to repair the same root problem independently.

## Impact

One dev release can contain repeated PRs for the same defect. The repository accumulates duplicated fixes, repeated review/CI cost and conflicting implementations, while release notes make the work appear larger than the unique outcome actually delivered.

## Scope and decisions

- One root problem / requested outcome has one owning PR for the current dev integration window.
- Before creating a PR or continuing implementation in a new PR, compare the original request, problem, desired behavior, acceptance criteria, affected behavior and current diff against active task records, open PRs to dev, unmerged task branches and dev PRs merged since the latest main-to-dev synchronization.
- Compare meaning and outcome, not only PR titles, task names or changed paths.
- If the work addresses the same root problem or desired behavior, stop the new PR and move the changes into the most general coherent existing PR. Expand that PR when appropriate; do not create a narrower follow-up that repeats the same fix.
- Keep separate PRs only when they deliver independently reviewable outcomes and either can be merged without the other. Record the distinction in the review.
- After every merge to dev, re-scan all remaining open dev PRs and active task branches against the newly merged outcome and against one another. Consolidate duplicates before marking the remaining PRs ready.
- If duplicate work is already merged, do not repeat the fix in another PR. Reconcile the actual merged behavior and place any necessary correction in one existing broader owner PR or one corrective PR.
- Record an evidence-based overlap review in each PR's Handoff section. CI may enforce the presence and shape of this record, but semantic uniqueness remains an agent/reviewer responsibility; do not claim a text checker can prove semantic uniqueness.

## Acceptance criteria

- The task-first workflow requires an overlap inventory before implementation/PR creation, including open dev PRs, unmerged task branches and merged dev PRs in the current release window.
- The PR review workflow requires semantic comparison of original requested outcomes and actual behavior, not title/path similarity alone.
- The post-merge workflow explicitly requires re-auditing every remaining open PR and active task branch after each merge to dev.
- A duplicate outcome is consolidated into one general related PR; a new PR is not created for a repeated fix.
- PR Handoff records the related PRs/branches reviewed, the unique outcome, and the consolidation decision.
- Structural PR validation requires the overlap-review record but does not attempt unreliable semantic inference.
- Behavior tests cover missing/empty overlap review, a distinct independent outcome, an exact duplicate outcome and a consolidation decision.
- Root README and workflow indexes link to the canonical uniqueness procedure.

## Subtasks

- [x] Capture duplicate-work review plan | Record the one-problem/one-PR rule and mandatory comparison set.
- [x] Update task-first ownership procedure | Require comparison against active and recently merged dev work.
- [x] Update PR review and Handoff contract | Require a semantic overlap review and consolidation decision.
- [x] Update post-merge dev procedure | Re-audit all remaining PRs and active branches after every merge.
- [x] Update PR body template and structural validator | Require the overlap-review subsection without claiming semantic automation.
- [x] Add behavior tests | Cover missing, distinct, duplicate and consolidated work cases.
- [x] Verify current open and unmerged work inventory | Ensure no existing duplicate work is carried into this PR.
- [x] Run exact-head fast/full validation and repetition review | PR #201's refreshed exact head passed full CI and repetition review.


## Verification evidence (2026-12-27)

- Current dev PR inventory: #201 is the only open PR targeting `dev`.
- Active unmerged task branch reviewed: `P1-7-owner-approved-stable-release-ledger`. Its outcome is stable-release owner approval and ledger enforcement; it does not duplicate this PR's dev PR ownership/consolidation policy.
- Merged dev PRs since main-to-dev sync #196 reviewed: #198 (severity policy), #199 (cleanup record), #200 (source severity audit and historical release-note backfill). Their requested outcomes are distinct from this PR.
- PR #200's source branch is merged; no remaining branch contains a second implementation of the same severity audit.
- The P1-8 branch was refreshed with exact current `dev` through maintenance PR #202. The merge base now equals current dev; zero commits behind.
- Exact-head local `check_pr_body.sh --self-test` passed, including missing/incomplete overlap reports and explicit consolidation disposition. Full standard adapter suite passed 22/22.
- Post-refresh hosted push CI passed (run 2753); Harness version validation passed (run 1516).
- Full ready-for-review PR validation remains the final gate.


## Final validation evidence (2026-12-28)

- PR #201 was refreshed with current `dev` through maintenance PR #202, then merged to `dev`.
- Exact-head full CI and repetition review passed in run #52132369244; Harness version validation passed in run #52132369330.
- The post-merge semantic overlap scan found no duplicate implementation among remaining active work.
