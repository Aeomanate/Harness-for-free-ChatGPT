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
- [ ] Validate configured paths | Reject unsafe Harness locations and symlink escapes in configuration and required paths.
- [ ] Preserve pinned dependencies | Initialize nested submodules from recorded revisions rather than remote branch tips.
- [ ] Correct validation triggers | Run full validation for every non-draft PR update and ready transition.
- [ ] Avoid duplicate consumer runs | Prevent branch pushes from duplicating pull-request validation.
- [ ] Scope draft restoration | Restore draft state only when the full validation result requires it.
- [ ] Bind reports to tested revisions | Capture and verify the target and Harness revisions used by all checks and artifacts.
- [ ] Fix syntax-check roots | Ensure the portable syntax check scans the Harness checkout and fails when expected inputs are absent.
- [ ] Separate provider checks | Keep provider-specific syntax requirements out of the portable core.
- [ ] Validate workflow definitions | Add a maintained validator for workflow YAML and expressions.
- [ ] Update action dependencies | Use supported action releases and verify their runtime requirements.
- [ ] Repair task and PR records | Make task checklists, PR allocation and PR descriptions satisfy the repository's own validation rules.

## Pull-request allocation

- PR #2
