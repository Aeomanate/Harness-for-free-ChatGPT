# Portable consumer paths and snapshot integrity

## Original request

Create tasks for the confirmed gaps found while reviewing the reusable Harness and its consumer integration.

## Context and constraints

- Keep the reusable core independent of a particular consuming repository layout.
- Treat the Harness checkout and the consuming repository as separate ownership roots.
- Preserve tracked user data and repository state during snapshot creation and installation.
- Keep documentation aligned with executable behavior.
- Keep this work within the reusable tooling changes.

## Subtasks

- [x] Resolve consumer paths | Make documented commands and tools work from a target repository with the Harness installed as a submodule.
  - CI passed for the target-submodule fixture: adapter runner, Markdown checker, commit-message checker, snapshot builder and work-context builder all resolve the consumer root.
- [x] Align link validation | Validate the Markdown link forms and fragments claimed by the documentation.
- [x] Clarify repetition reports | Make defaults, file scope, worker limits and Git fallback behavior explicit and testable.
- [x] Protect work-context output | Prevent overwrites, identify repositories reliably and handle symbolic links consistently.
- [x] Define submodule snapshots | Make archive selection and manifest generation agree on nested repository entries.
- [x] Harden archive validation | Reject unsafe paths and file-directory collisions before changing the destination.
- [x] Add adversarial coverage | Test output collisions, unusual paths, symbolic links, nested submodules and rollback behavior.
  - CI passed for nested Harness gitlink recording, exclusion of nested submodule contents, a target path containing spaces and output-symlink protection. The new installer self-test adds symlink-ancestor rejection and rollback injection; its CI run is pending.
- [x] Correct ownership guidance | Align adapter ownership and give each verification result one canonical home.

## Pull-request allocation

- PR #1

## Verification

- `bash -n` passed for the snapshot builder, work-context builder and integration test.
- `bash tools/harness/integration/test_work_context.sh` passed in a local Git fixture.
- The fixture verifies direct gitlink pin recording, submodule-content exclusion, preservation of the pinned checkout, remote credential redaction, rejection of existing outputs and rejection of symlink destinations.
- Source audit confirmed the documented repetition defaults, tracked-file scope, non-Git filesystem fallback and automatic worker limits against the profiler implementation; its existing self-test exercises the non-Git fallback.
- The local fragment-function fixture passed for heading slugs, duplicate-heading suffixes, Setext headings, explicit IDs, fenced-code exclusion and missing-fragment detection. The checker self-test now covers inline, reference and fragment cases.
- Fast CI passed on the exact branch head: 9 checks executed, 0 skipped. This includes shell syntax (11 scripts), the target-submodule integration fixture, snapshot-installer rollback/archive-safety self-test, adapter/link/commit/PR-body contracts, English-script policy and repetition-profiler self-test.
- Full-mode repository checks were not run.
- Consumer-path CI passed: the target fixture invokes the adapter runner, Markdown checker, commit-message checker, snapshot builder and work-context builder through `.harness/`.
- Adversarial integration CI passed for nested submodule pins, spaced paths, output collisions and symlink destinations. The installer rollback and symlink-ancestor self-tests are wired into fast/full CI and passed in the latest fast run.

- `bash -n` passed for `install_snapshot.sh`.
- `bash tools/harness/core/install_snapshot.sh --self-test` passed, including symlink-member and file/directory-collision rejection before destination changes.
