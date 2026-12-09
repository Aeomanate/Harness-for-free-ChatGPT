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

- [ ] Resolve consumer paths | Make documented commands and tools work from a target repository with the Harness installed as a submodule.
- [ ] Align link validation | Validate the Markdown link forms and fragments claimed by the documentation.
- [ ] Clarify repetition reports | Make defaults, file scope, worker limits and Git fallback behavior explicit and testable.
- [ ] Protect work-context output | Prevent overwrites, identify repositories reliably and handle symbolic links consistently.
- [ ] Define submodule snapshots | Make archive selection and manifest generation agree on nested repository entries.
- [ ] Harden archive validation | Reject unsafe paths and file-directory collisions before changing the destination.
- [ ] Add adversarial coverage | Test output collisions, unusual paths, symbolic links, nested submodules and rollback behavior.
- [x] Correct ownership guidance | Align adapter ownership and give each verification result one canonical home.

## Pull-request allocation

- PR #1
