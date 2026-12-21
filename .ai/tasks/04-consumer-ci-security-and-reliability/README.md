# Consumer CI security and reliability

## Original request

Reconstruction from the user's request: harden the reusable consumer workflow against target-controlled execution and verify its revision-bound evidence in a real consuming repository.

## Severity

Substantial

## Context and constraints

- Keep the reusable workflow usable by unrelated consuming repositories.
- Do not expose credentials or mutable validation evidence to target-controlled commands.
- Preserve the tested target revision and Harness revision in generated reports.
- Keep the CI resource model simple and avoid duplicate workflow runs.
- Full validation is a pre-merge gate; do not require redundant validation runs after merging into protected long-lived branches.
- PR #1 dependency is satisfied; the consumer runtime acceptance remains pending.
- Exact-head hosted validation of PR #7 and PR #10 passed on the restored event-driven Harness CI; real-consumer runtime acceptance remains separate.

## Acceptance criteria

- Target-controlled overlay commands run in a container that mounts only the target workspace; host runner temp, command files, credentials and mutable Harness evidence are inaccessible.
- Consumer artifacts identify the exact target commit, PR base/head, selected Harness workflow SHA and target's pinned Harness gitlink.
- A real consuming repository successfully exercises the non-draft full-validation lifecycle defined by the [consumer CI contract](../../../tools/harness/integration/README.md#reusable-target-ci) before merge; no post-merge CI run is required.
- That runtime run also verifies the ready-transfer repetition handoff tracked by Task 01.

## Implementation

- [x] Isolate workflow credentials | Target overlay receives no write-capable token or Actions runtime credentials; checkout credentials are not persisted.
- [x] Probe all runner command files | Include GITHUB_STEP_SUMMARY in the isolation probe and regression loop.
- [x] Correct Docker probe environment | Pass GITHUB_STEP_SUMMARY as an explicit Docker environment argument.
- [x] Protect Harness evidence | Upload Harness-owned reports and work context before target commands; remove all local evidence first.
- [x] Isolate target commands | Run overlay checks in a container with only the target workspace mounted; probe credentials, private evidence and host command-file isolation.
- [x] Guard container hardening | Assert the actual reusable workflow retains non-root execution, dropped capabilities, no-new-privileges, read-only filesystem, private tmpfs and network-off default.
- [x] Remove snapshot evidence before target checks | Stage the snapshot report with private evidence, then delete its target-visible copy before overlay execution.
- [x] Validate configured paths | Reject unsafe Harness paths, symlinks and escapes; require the canonical remote and direct submodule gitlink.
- [x] Preserve pinned dependencies | Initialize nested submodules at recorded gitlink revisions and verify their status.
- [x] Correct validation triggers | Select full checks for non-draft PR events; document the caller event set, including `synchronize`.
- [x] Avoid duplicate consumer runs | Route branch pushes away when an open PR owns validation.
- [x] Scope draft restoration | Restore draft only after the final validation gate fails on a non-draft PR.
- [x] Bind reports to tested revisions | Pass the refresh step's exact Harness SHA to the work-context builder; verify target commit, Harness main commit and pinned gitlink against the revision manifest.
- [x] Persist revision evidence before target execution | Write `revisions.json` before step outputs and require successful work-context packaging and verification before running the target overlay.
- [x] Preserve draft fast checks | Run the fast Harness adapter suite on every draft PR update; reserve full validation for non-draft PRs.
- [x] Avoid post-merge validation duplication | Keep full validation on the final PR candidate and exclude protected long-lived branch pushes from the consumer validation caller; verified by Harness PR #36 and consumer PR #12.
- [x] Fix syntax-check roots | Run Harness checks from the Harness root and reject missing root inputs.
- [x] Separate provider checks | Keep workflow/API validation in provider-specific workflow tooling, outside portable core.
- [x] Validate workflow definitions | Maintain a pinned actionlint validator for Harness and target workflow files.
- [x] Update action dependencies | Pin supported checkout, artifact and GitHub-script action releases.
- [x] Align dependent documentation | Apply the current two-user maturity invariant and content-based patch-runner contract to PR2; fix broken lifecycle links.
- [x] Run full Harness inventory | Full adapter passed locally after the link corrections: 10 executed, 0 skipped, 0 failed; 52 files and 31 Markdown files inventoried.

## Verification note

- Push run 50760989314 exposed a malformed Docker test argument after the new step-summary probe was added. The test now passes `GITHUB_STEP_SUMMARY` with an explicit `--env` flag; rerun validation is pending.

## Hosted revalidation

- [x] Revalidate PR7 and PR10 | PR #7 ready-event run #49118988289 and PR #10 ready-event run #49119033412 passed exact-head hosted checks; both full adapters executed 11/11 with no skips or failures.

## Runtime acceptance

- [ ] Exercise an actual consumer | Run the reusable workflow from a real consuming repository, not a Harness self-test.
- [ ] Verify credential and evidence isolation | Use a target-controlled probe to confirm no write-capable credentials or mutable Harness evidence are accessible.
- [ ] Verify revision integrity | Confirm the consumer artifact identifies the exact target, PR and Harness revisions used by the run.
- [ ] Run the non-draft consumer lifecycle | Exercise the full validation lifecycle on an exact non-draft PR event.

## Pull-request allocation

- PR #2: original reusable consumer-CI implementation; depends on PR #1.
- PR #7: revision-manifest persistence and work-context evidence gate; hosted revalidation follows Task 09.
- PR #10: remote credential redaction on the intended -v2 branch; supersedes PR #8.
- PR #9: owns the Task 09 recovery plan and implementation; complete CI restoration before hosted revalidation and real-consumer acceptance.

## Verification status

- Detailed evidence for early PR2 snapshots, draft CI and the local full-adapter rerun is preserved in the [archived PR1/PR2 content audit](../archive/pr1-pr2-content-audit/artefacts/content-audit.md). Keep that historical CI chronology in its audit artefact rather than duplicating it here.
- PR #1 head `b69a0f0cd2b154c6374b1ea6c9d8fd4500c9112e` passed CI run #48824121526. PR #2 head `4a876e6a36281d6d36fe75e2508a87119242ef43` passed CI run #48832946350. Both PRs have since merged (PR #1 first, PR #2 second); these run IDs are historical validation evidence, not current status.
- Real-consumer runtime acceptance remains outstanding after both merges. At the last environment check, no accessible repository had this Harness installed as a submodule with a caller workflow. Recheck available consumer repositories before scheduling the acceptance run.
