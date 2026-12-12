# Consumer CI security and reliability

## Original request

Harden the reusable consumer workflow against target-controlled execution and verify its revision-bound evidence in a real consuming repository.

## Context and constraints

- Keep the reusable workflow usable by unrelated consuming repositories.
- Do not expose credentials or mutable validation evidence to target-controlled commands.
- Preserve the tested target revision and Harness revision in generated reports.
- Keep the CI resource model simple and avoid duplicate workflow runs.
- Preserve the PR #1 dependency.

## Implementation

- [x] Isolate workflow credentials | Target overlay receives no write-capable token or Actions runtime credentials; checkout credentials are not persisted. Runner command-file variables are blanked for target commands.
- [x] Protect Harness evidence | Upload Harness-owned reports and work context before target commands; remove the local evidence workspace first.
- [x] Validate configured paths | Reject unsafe Harness paths, symlinks and escapes; require the canonical remote and direct submodule gitlink.
- [x] Preserve pinned dependencies | Initialize nested submodules at recorded gitlink revisions and verify their status.
- [x] Correct validation triggers | Select full checks for non-draft PR events; document the caller event set, including `synchronize`.
- [x] Avoid duplicate consumer runs | Route branch pushes away when an open PR owns validation.
- [x] Scope draft restoration | Restore draft only after the final validation gate fails on a non-draft PR.
- [x] Bind reports to tested revisions | Pass the refresh step's exact Harness SHA to the work-context builder; verify target commit, Harness main commit and pinned gitlink against the revision manifest.
- [x] Preserve draft fast checks | Run the fast Harness adapter suite on every draft PR update; reserve full validation for non-draft PRs.
- [x] Fix syntax-check roots | Run Harness checks from the Harness root and reject missing root inputs.
- [x] Separate provider checks | Keep workflow/API validation in provider-specific workflow tooling, outside portable core.
- [x] Validate workflow definitions | Maintain a pinned actionlint validator for Harness and target workflow files.
- [x] Update action dependencies | Pin supported checkout, artifact and GitHub-script action releases.
- [x] Align dependent documentation | Apply the current two-user maturity invariant and content-based patch-runner contract to PR2; fix broken lifecycle links.
- [x] Run full Harness inventory | Full adapter passed locally after the link corrections: 10 executed, 0 skipped, 0 failed; 52 files and 31 Markdown files inventoried.

## Runtime acceptance

- [ ] Exercise an actual consumer | Run the reusable workflow from a real consuming repository, not a Harness self-test.
- [ ] Verify credential and evidence isolation | Use a target-controlled probe to confirm no write-capable credentials or mutable Harness evidence are accessible.
- [ ] Verify revision integrity | Confirm the consumer artifact identifies the exact target, PR and Harness revisions used by the run.
- [ ] Run the non-draft consumer lifecycle | Exercise full checks and the target-wide repetition inventory on an exact non-draft PR event.

## Pull-request allocation

- PR #2; depends on PR #1.

## Verification status

- Previous PR2 snapshot at `339e581f570931a9bf56002ab6168783566bc93e` was verified against its CI artifact manifest. The work-context builder now accepts the refresh step's full SHA without fetching again, and the workflow compares the packaged `.harness.commit` to the tested `harness_main_sha`.
- Full adapter initially found three broken links to a missing session-workflow fragment. PR2 commit `65cefe137f52fd41cc00737ab3689970bc902045` corrected the references, aligned inherited policy/docs with PR1 and blanked runner command-file variables in the target overlay environment.
- A local full-adapter rerun on the previous snapshot with those same link corrections passed all 10 checks. PR2 code head `5cbc3d5c7f62610e7d273d945fea17a01dbdeb69` passed draft CI run #48823274615: actionlint validated 3 workflow definitions, 10 fast adapter checks passed with 0 skipped, changed-file repetition passed, the session patch-applier fixture passed, the fast adapter log and repetition report uploaded successfully, and an exact-head source snapshot was uploaded. The work-context fixture verified the exact Harness SHA, target-root syntax behavior and output-safety contract. Full hosted checks were skipped because the PR remains draft; the local full adapter suite passed 10 checks with 0 skipped. The subsequent task-record commit only refreshes this verification evidence. The provenance correction selects `job.workflow_repository`, `job.workflow_ref` and `job.workflow_sha` from GitHub's reusable-workflow job context. PR2 head `cdf77f2527b81168987c16936c7c64753e6a56bf` passed full hosted CI run #48832112720: workflow validation, full repository checks, repetition review, patch-applier contract, report upload, PR body check and final enforcement all passed. The actionlint checker now uses `kjanat/actionlint` v1.17.1 without diagnostic suppression and includes positive/negative regression fixtures for documented job context fields and misspelled fields. PR1 head `b69a0f0cd2b154c6374b1ea6c9d8fd4500c9112e` passed CI run #48824121526. Both PRs are open, ready for review and mergeable; PR2 is based on PR1 and is zero commits behind. A real consuming-repository runtime run remains post-merge acceptance.
- No accessible repository currently has this Harness installed as a submodule with a caller workflow. PR2 refreshes `origin/main`; the required `run-adapter-checks.sh` is on PR1 but not yet on main. Consumer runtime validation therefore waits for PR1 to be merged and a real consumer target to be selected.