# PR #5 implementation review — pass 3

## Review boundary

- Reviewed PR #5, `Consumer setup and instruction composition`.
- Code-review head: `cd549f25b3998e27f935c0981decc69e0b6fbe26`.
- Base: `3304cd584c9d0ad199f5988421e726ce441306c1`.
- Scope: all 16 changed files; implementation behavior, failure paths, portability, generated package navigation, CI routing and documentation ownership.
- Consumer runtime acceptance is separate and remains tracked by consumer CI security and reliability.

## Pass 2 completion status

Pass 2's implementation fixes were applied, but hosted verification is not complete:

- Run [#49020597602](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49020597602) used an older PR head. Workflow validation, fast adapter (11/11), commit-range validation, repetition review, patch-applier contract and snapshot creation succeeded; PR-body validation failed because the body then had the superseded section structure.
- Earlier run [#49019452613](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49019452613) failed both commit-message and PR-body gates. Those issues were subsequently corrected.
- The current PR body uses the required three sections and the current commit subjects have been normalized. The exact-head workflow record is a failed `push` run with zero jobs and no artifacts/status checks; it provides no validation evidence. No usable exact-head CI result or snapshot exists. The older snapshot is stale and is not accepted as current evidence.
- Full repository checks remain skipped while the PR is draft.

## File-by-file review

| Changed file | Pass 3 disposition | Difference from prior pass |
|---|---|---|
| `.ai/README.md` | Correct navigation owner; no duplicated setup procedure. | Unchanged; formatting only. |
| `.ai/standards/README.md` | Correctly makes the complete shared standard set mandatory. | Unchanged. |
| `.ai/tasks/archive/consumer-ci-lifecycle/README.md` | Correct task owner for consumer lifecycle and PR #5 allocation. | New subtasks and PR allocation are consistent. |
| `.ai/workflows/README.md` | Correctly requires the full workflow set. | Unchanged. |
| `.ai/workflows/WORKFLOW.md` | Consumer startup now delegates to the canonical integration guide rather than duplicating its steps. | Resolved prior duplication concern. |
| `.github/workflows/ci.yml` | Gate order and edited-event fast-only routing are sound. Fixed a double-escaped newline in the commit-range diagnostic. | New pass-3 finding; fixed in commit `f9fb0a859ccc06359114d886019ee73a939ed842`. |
| `INDEX.md` | Component ownership points to the canonical integration guide. | Unchanged. |
| `README.md` | Entry point links to the canonical integration guide without restating its procedure. | Unchanged. |
| `tools/harness/ARCHITECTURE.md` | Architecture boundary now identifies the integration guide as setup/authority owner. | Unchanged. |
| `tools/harness/core/WORK_CONTEXT.md` | Package-format document defers consumer procedure to the integration guide and describes generated-index alignment. | Unchanged. |
| `tools/harness/core/create_work_context.sh` | Generated reading order covers Harness instructions, canonical integration contract, target indexes and the no-target-index fallback; target and Harness revisions remain explicit. | No new defect found. |
| `tools/harness/integration/README.md` | Canonical owner for setup, instruction inventory, authority, CI caller/overlay and package handling. Layer boundaries are explicit and conflict handling is fail-closed. | Architecture intent preserved; implementation review found no blocker. |
| `tools/harness/integration/test_work_context.sh` | Exercises canonical-guide inclusion, target root/nested instructions and the no-`INDEX.md` fallback. | Regression coverage added; no new defect found. |
| `tools/harness/utilities/README.md` | Correctly documents PR range checker behavior and merge-commit exclusion. | Unchanged. |
| `tools/harness/utilities/check_pr_body.sh` | Found that empty `grep` results inside command substitutions could terminate under `set -e` before the guidance failure handler. Added safe empty scans and regression tests for missing headings, zero severity rows and malformed HTML guidance. | New pass-3 finding; fixed in commits `f3319d6531022df3d5dcfdb5437fbd62c677983f` and `cd549f25b3998e27f935c0981decc69e0b6fbe26`. |
| `tools/harness/utilities/check_pr_commits.sh` | Missing range, invalid root and failed range enumeration now route through the diagnostic that directs agents to read the mandatory instructions. | New pass-3 finding; fixed in commit `0d6f1e8d12a3a1d2d348a250793e71ced7945bfa`. |

## Focused validation

- Local Bash syntax check and `check_pr_body.sh --self-test`: passed on the reviewed implementation.
- The PR body self-test now checks that missing headings, absent severity rows and malformed HTML all emit the mandatory-reading guidance.
- No usable hosted validation has run on the reviewed head. Do not mark hosted verification complete until the exact current head has a successful push-event run.

## Conclusion

- Pass 3 found and corrected one CI diagnostic defect and failure-path gaps in both PR format checkers.
- No remaining confirmed implementation blocker was found in the reviewed diff.
- Pass 2 is not fully closed until exact-head hosted fast CI succeeds.
- Full non-draft validation and real-consumer runtime acceptance remain separate gates.


## Post-review CI trigger adjustment

The user clarified that PR checks are the agent's responsibility and must not require the user to edit the PR description. The Harness CI workflow now:

- Runs fast adapter checks, changed-file repetition review and report uploads on branch `push` events.
- Resolves an open PR by branch through the GitHub API, then validates its complete commit range and current body on the push. Full checks and draft restoration use the resolved PR state.
- Keeps normal PR lifecycle events for `opened`, `synchronize`, `reopened` and `ready_for_review`; removes the `edited` event dependency.
- Extends `.github/scripts/check-workflows.sh` to guard push routing, report uploads, associated-PR lookup and the absence of an `edited` dependency.
- Leaves the reusable consumer CI contract unchanged; this adjustment is for the Harness repository's own CI only.

Evidence: exact-head push run [#49027208080](https://github.com/Aeomanate/Harness-for-free-ChatGPT/actions/runs/49027208080) was created for head `bf813700` but completed with zero jobs and no artifacts. The default-branch workflow does not yet declare the new `push` trigger, so this run is not validation evidence for the PR-branch workflow. Once the trigger definition is present on the default branch, subsequent agent pushes can execute it. The exact PR head still has no successful hosted validation; do not mark pass 2 hosted verification complete.
