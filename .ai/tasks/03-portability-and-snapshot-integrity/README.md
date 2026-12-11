# Portable consumer paths and snapshot integrity

## Original request

Create tasks for the confirmed gaps found while reviewing the reusable Harness and its consumer integration.

## Context and constraints

- Keep the portable core independent of a particular consuming repository layout.
- Treat the Harness checkout and consuming repository as separate ownership roots.
- Preserve tracked user data and repository state during snapshot creation and installation.
- Keep documentation aligned with executable behavior.
- Keep ChatGPT-session delivery tools outside the consumer dependency surface.

## Subtasks

- [x] Resolve consumer paths | Make documented commands and tools work from a target repository with the Harness installed as a submodule.
- [x] Align link validation | Validate the Markdown link forms and fragments claimed by the documentation.
- [x] Clarify repetition reports | Make defaults, file scope, worker limits and Git fallback behavior explicit and testable.
- [x] Protect work-context output | Prevent overwrites, identify repositories reliably and handle symbolic links consistently.
- [x] Define submodule snapshots | Make archive selection and manifest generation agree on nested repository entries.
- [x] Harden archive validation | Reject unsafe paths and file-directory collisions before changing the destination.
- [x] Add adversarial coverage | Test output collisions, unusual paths, symbolic links, nested submodules and rollback behavior.
- [x] Correct ownership guidance | Align adapter ownership, keep session-only delivery outside consumer core and assign each verification result one canonical home.
- [x] Harden multi-branch patch transactions | Prepare every branch in detached worktrees and publish only after all series succeed.
- [x] Define staged PR review progression | Limit the first pass to architecture inventory and deepen all subsequent implementation reviews.
- [x] Keep CI actions on supported Node runtime | Pin Node 24-compatible releases in the Harness workflow and standalone example.
- [x] Anchor Harness-only syntax scans to the submodule | Resolve the Harness repository from the script path, not the consumer's GITHUB_WORKSPACE or target-root override.
- [x] Document portable tool dependencies | Declare jq and realpath requirements in the core and integration guides.
- [x] Keep workflow commands syntactically exact | Validate inline command examples and close all code spans.

## Pull-request allocation

- PR #1

## Verification

- Previous exact PR #1 head `e7655b03b7080c59762b6191b35aadde07538ce0` passed fast CI run #88: 9 checks executed, 0 skipped. This is prior-head evidence, not validation of the new commit.
- PR #2 full-mode CI run #91 passed on the combined tree at merge commit `762e75441989b1f0686817823059c9ab8c466a91`; full checks were not run on the standalone previous PR #1 head.
- The work-context fixture passed locally with explicit tested Harness SHA selection, a remote-main advance after that SHA was fetched, tracked-symlink rejection, output-inside-target rejection, output symlink rejection, submodule pin preservation and manifest checks.
- Snapshot-builder fixture passed locally for symlink output-root and output-file rejection without writing through the symlinks.
- The session patch-applier fixture passed locally: complete manifest coverage, injected second-branch failure, unchanged local/remote refs, preserved checkout and `FETCH_HEAD`, ZIP directory entries, stacked-branch integration and successful atomic publication.
- Adapter runner self-test passed locally, including symlink containment and a legal filename containing `v1..2`; commit checker self-test passed without an `.ai/tasks/archive/` directory.
- Repetition-profiler self-test passed and confirmed that failed Git file enumeration emits a warning before filesystem fallback.
- A temporary local adapter configuration with the session contract check added passed fast and full modes: 11 checks each, 0 skipped and 0 failed. The final placement is a Harness-only CI step, not part of the consumer adapter.
- Hosted fast CI passed on current PR #1 head `bb456b410a19486c94aaca4b6447e8152be8544e` in run #48821238497: 9 adapter checks executed, 0 skipped; work-context integration (including the consumer-root syntax-scan regression), session patch-applier transaction, backslash/special-file rejection, workflow and PR-body checks passed. The Node 24 action updates produced no runtime deprecation warnings. Full-mode hosted validation remains pending while both PRs stay draft.
