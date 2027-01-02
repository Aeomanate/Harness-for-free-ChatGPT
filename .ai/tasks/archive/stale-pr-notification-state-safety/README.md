# Keep stale PR notifications from mutating draft state

## Original request

"Review all Harness PRs, fix what should be fixed, and merge them to the dev."

During the review, the latest `dev` push CI failed because the stale-PR notification step attempted to convert ready PRs to draft through a GraphQL mutation unavailable to the integration token.

## Severity

Substantial

## Priority

P1 - A non-essential notification action must not fail the `dev` CI entrypoint or mutate PR review state.

## Problem

`.github/scripts/notify-stale-harness-prs.js` writes a failed freshness check and a deduplicated PR comment when Harness-owned files change after a feature PR diverges. It then attempts to convert the PR to draft. The mutation fails with `Resource not accessible by integration`, causing the dev-push CI job to fail after the useful notification has already been published.

## Scope and constraints

- Keep stale detection, failed freshness checks and deduplicated comments.
- Do not change PR draft/ready state from the stale-notification path; review-state transitions remain owner-controlled.
- Do not weaken the freshness check or allow stale PRs to merge.
- Do not add a new workflow or manual dispatch.
- Keep the fix isolated from the consumer synchronization exemption in PR #107.

## Acceptance criteria

- A stale ready PR receives a failed `Harness freshness` check and one deduplicated explanatory comment.
- The notification path does not call `convertPullRequestToDraft`, GraphQL or any PR-state mutation.
- A ready PR fixture proves notification succeeds without draft mutation.
- Existing fork filtering, main-branch filtering, freshness comparison and check publication remain unchanged.
- Harness workflow checks and fast CI pass on the exact PR head.

## Subtasks

- [x] Capture stale PR notification state-safety task | Record the exact dev-push CI failure and the owner-controlled review-state requirement.
- [x] Remove draft mutation from stale notifications | Keep freshness check and comment publication without changing PR state.
- [x] Add ready-PR regression coverage | Prove a stale ready PR is notified without a GraphQL mutation.
- [x] Validate exact PR head | Run workflow-definition checks, fast repository checks and Harness version validation.
- [x] Integrate current dev | Preserve the latest dev history and rerun exact-head fast validation.

## Pull-request allocation

- [PR #116](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/116) merged to `dev`; it removed draft mutation from stale notifications and added ready-PR regression coverage.
- [PR #107](https://github.com/Aeomanate/Harness-for-free-ChatGPT/pull/107) is separate related work for the exact consumer main-to-dev synchronization exemption.

## Verification

- Latest `dev` push run [51814167146](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/51814167146) failed only in "Notify older Harness PRs after dev advances".
- The log shows `Resource not accessible by integration` from `convertPullRequestToDraft`; the reusable CI and version checks are otherwise separate.
