# Reconcile completed task checklists

## Original request

> "Continue cleaning." (2026-12-28)

Reconcile stale task checkboxes against the actual merged PR history, hosted CI evidence and active repository rules. Preserve genuine owner and consumer blockers instead of treating every unchecked item as unfinished implementation.

## Severity

Additive

## Priority

P2 — improves backlog accuracy and prevents repeated work without changing runtime behavior or release history.

## Problem

Several active task records still show merged implementation, successful exact-head validation or configured repository protections as unfinished. This makes the backlog overstate completed work and obscures the small set of genuine pending actions.

## Impact

Agents may repeat completed work, leave stale branches/tasks active, or mistake an owner-controlled release/consumer gate for an implementation defect.

## Scope and constraints

- This task reconciles task records only; it does not change source code, release objects, tags, `main` or `dev` behavior.
- Preserve every original request and historical subtask label. Change completion state and add evidence; do not rewrite task identity.
- Mark an item complete only when a merged PR, successful exact-head validation, or authoritative active ruleset proves the outcome.
- Preserve explicit user-approval gates, consumer-side acceptance requirements and unavailable owner actions as pending.
- Do not merge a stable promotion or publish a stable release.
- Review only active task records; archived task records remain historical.

## Acceptance criteria

- Every newly completed checkbox has a direct PR, CI or ruleset evidence reference.
- Completed implementation and validation work is no longer shown as pending.
- Genuine owner/consumer blockers remain explicitly unchecked and have concise explanations.
- The PR contains only task-record reconciliation; no implementation or release-history changes.
- Exact-head commit/body gates, workflow validation, full repository checks, repetition review and version lifecycle validation pass.

## Ordered subtasks

- [x] Capture cleanup request and audit plan | Record the request, evidence standard, scope and owner/consumer boundaries.
- [ ] Audit completed task states | Verify candidate items against merged PRs, exact-head CI and active rulesets.
- [ ] Reconcile verified completion states | Update only task records with direct evidence.
- [ ] Preserve unresolved blockers | Keep stable promotion, consumer acceptance and owner-only actions pending.
- [ ] Validate exact PR head | Run fast/full CI, workflow checks, repetition review and version lifecycle.
- [ ] Merge task-state reconciliation | Merge to `dev` only after exact-head validation passes.

## Audit findings

The implementation commit will record the evidence for each task file it changes. It will not close the remaining owner/consumer work merely to reduce the unchecked-item count.

## Pull-request allocation

- Unassigned
