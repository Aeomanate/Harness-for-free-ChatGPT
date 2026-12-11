# Consumer CI security and reliability

## Original request

Create tasks for the confirmed gaps found while reviewing the reusable Harness and its consumer integration.

## Context and constraints

- Keep the reusable workflow usable by unrelated consuming repositories.
- Do not expose credentials or mutable validation evidence to target-controlled commands.
- Preserve the tested target revision and Harness revision in generated reports.
- Keep the CI resource model simple and avoid duplicate workflow runs.
- Preserve the PR #1 dependency.

## Subtasks

- [ ] Isolate workflow credentials | Prevent target-controlled checks from reading credentials with write access.
- [ ] Protect Harness evidence | Run Harness-owned checks and preserve their reports before executing target-controlled commands.
- [ ] Validate configured paths | Reject unsafe Harness locations and symlink escapes; require the canonical Harness remote and initialize only that submodule.
- [ ] Preserve pinned dependencies | Initialize nested submodules from recorded revisions rather than remote branch tips.
- [ ] Correct validation triggers | Run full validation for every non-draft PR update and ready transition.
- [ ] Avoid duplicate consumer runs | Prevent branch pushes from duplicating pull-request validation.
- [ ] Scope draft restoration | Restore draft state only when the aggregated required validation result fails.
- [ ] Bind reports to tested revisions | Capture and verify the target and Harness revisions used by all checks and artifacts.
- [ ] Fix syntax-check roots | Ensure the portable syntax check scans the Harness checkout and fails when expected inputs are absent.
- [ ] Separate provider checks | Keep provider-specific syntax requirements out of the portable core.
- [ ] Validate workflow definitions | Add a maintained validator for workflow YAML and expressions.
- [ ] Update action dependencies | Use supported action releases and verify their runtime requirements.
- [x] Repair task and PR records | Make task checklists, PR allocation and PR descriptions satisfy the repository's own validation rules.

## Pull-request allocation

- PR #2

## Implementation progress

The PR #2 branch now contains implementation for credential isolation (non-persistent checkout auth; empty token variables for target commands; explicit token inputs only to Harness-owned Actions), pre-overlay evidence upload plus deletion of local evidence copies before target execution, configured-path containment and canonical remote validation, selective Harness submodule initialization, pinned nested submodules, non-draft validation triggers, duplicate-push routing, same-job draft restoration, tested-revision metadata, Harness-root syntax checks, provider-only workflow validation and current pinned Actions releases. The record-repair item is complete. Implementation items remain open until executable validation is available.

**Verification status:** An exact-head snapshot is available. Draft-PR CI passed workflow-definition validation, changed-file repetition and snapshot generation. The standard fast adapter suite passed all 10 checks; work-context integration and the full Markdown-link scan also passed locally. Consumer target runtime checks and full repository inventory remain unverified because this PR is draft and no consuming target event is being exercised. Implementation items remain open until applicable end-to-end validation.
