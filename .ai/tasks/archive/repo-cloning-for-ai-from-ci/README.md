# Repo cloning for AI from CI

## Original request

"Continue. Make a full clone and name it \"Repo cloning for AI from CI\". Merge it into dev and immediately use new tool."

"Add this as option. You shouldn't receive full repo each time - only when you need the history. So, snapshot should be preserved. And add just a new request - repo clone. Proceed."

## Severity

Additive

## Priority

P2 - Add on-demand access to Git history without changing the lightweight snapshot workflow.

## Context and constraints

- Preserve the existing exact-head source snapshot artifact, its name, contents, manifest, installer and retrieval path.
- Add a separate full-repository archive artifact named for the exact commit. Its contents must be an archive of the CI checkout itself, including its existing .git metadata, refs and available history.
- Use the existing CI checkout with fetch-depth: 0 and persist-credentials: false. Do not recreate a Git repository, initialize a new .git directory, synthesize commits or reconstruct history from Git Data API responses.
- Keep the full archive as a separate request. Normal work continues to retrieve the lightweight source snapshot; retrieve the full repository archive only when Git history, refs or other repository metadata are needed.
- Build both artifacts from the same exact commit and CI checkout. Preserve the current snapshot behavior and validation gates.
- The repository currently has no .gitmodules file; archive the actual checkout without inventing submodule contents.
- Do not add manual workflow dispatch or create no-op commits to request an artifact. Use the existing eligible CI run and its artifact list.
- Keep credentials out of the archive. CI checkout already disables persisted credentials; the archive builder must verify that no authentication header or credential configuration is present before packaging.
- The downloaded artifact must be directly extractable as a working Git repository. No reconstruction/install step is permitted.

## Acceptance criteria

- Existing source snapshot generation, artifact name, manifest, installer and retrieval procedure remain unchanged.
- Eligible CI runs publish a separate full-repository archive built from the exact same checkout and commit.
- The archive contains the working tree and .git metadata, including the fetched commit history and refs available to the CI checkout.
- The archive can be extracted directly and Git commands report the exact triggering commit and its history without git init, fetch, bundle import or commit reconstruction.
- Archive creation rejects credential-bearing Git configuration and fails with an actionable error.
- The full archive is retrieved only when the agent explicitly requests "repo clone"; routine snapshot requests do not download it.
- Tests cover archive contents, exact-head identity, history/ref preservation, credential rejection, and independent snapshot/full-archive outputs.
- CI uploads and verifies both artifacts for eligible events without weakening existing validation or triggering extra workflows.

## Subtasks

- [x] Capture repo-clone request | Preserve snapshot behavior and define separate full-checkout artifact contract.
- [x] Add full-checkout archive option | Package the actual CI workspace and .git metadata without reconstruction.
- [x] Publish separate CI clone artifact | Upload exact-head archive alongside the existing source snapshot.
- [x] Add archive integrity tests | Verify history, refs, commit identity, credentials and extraction.
- [x] Add explicit repo-clone retrieval request | Keep ordinary snapshot retrieval lightweight.
- [x] Update canonical recovery guidance | Document when and how to request the full repository archive.
- [x] Validate and review implementation | Pass focused tests and exact-head CI without changing snapshot behavior.
- [x] Use the repo-clone request | Download and extract the exact-head archive as a working Git repository.
- [x] Merge implementation into dev | Merge PR #231 after required status checks pass.

## Pull-request allocation

- PR #231: P2 - Repo cloning for AI from CI (merged into dev; merge commit a1c5591cef8b711db30cb93c6fa5914bc5b034c5)
- PR #232: P2 - Repo cloning for AI from CI - #9 - Record merged outcome (merged into dev; merge commit fe04db497dd33819ac42229d2f5b7f5306dddf47)

## Implementation plan

### Draft options

- Replacing the source snapshot with a full clone would make routine retrieval unnecessarily large and break the established snapshot contract.
- Rebuilding Git history from Git Data API responses or importing a bundle would require reconstruction and would not satisfy the requested archive behavior.
- Publishing a separate archive of a real CI clone preserves the snapshot and provides a directly usable repository when history is needed.

### Accepted intent, scope and outcome

Keep the current source snapshot and its retrieval flow unchanged. Extend the snapshot builder with an explicit repo-clone output option. For eligible snapshot CI runs, create a standalone clone from the CI checkout's common Git directory, check out the exact target commit, retain available refs/history, and archive the resulting working repository including its .git directory. This also handles the draft-PR worktree, whose .git file is only a pointer to the runner's common Git directory.

Upload the clone archive as a second artifact named `repo-clone-<exact-head-sha>`. The agent's separate **repo clone** request selects and downloads that artifact from the exact CI run, then extracts it directly. The default request remains the existing lightweight source snapshot. Do not add manual workflow dispatch, alter the existing snapshot artifact, or create an additional CI run.

### Dependencies and safeguards

- Reuse the existing `fetch-depth: 0` checkout and the current exact-head selection for push and draft-PR snapshots.
- Keep checkout credentials disabled; reject any credential-bearing local Git configuration before archiving.
- Test that extraction produces a functioning Git working tree at the exact requested commit with history and refs intact.
- Validate that the existing snapshot artifact remains byte-for-byte contract-compatible and is still the default retrieval path.

## Progress evidence

- The exact-head push run for the PR head uploaded the existing source snapshot and separate repo-clone artifact. The repo-clone contract test, both artifact builds/uploads, content policy and workflow validation passed.
- Exact-head CI run #3897 passed PR commit/body gates, workflow validation, fast and full repository checks, repetition review, patch-applier contract, artifact uploads and enforcement. The subsequent body-only validation run #3899 passed.
- Local shell syntax validation passed for 29 scripts; Markdown link validation scanned 86 files with no missing local targets; `git diff --check` passed.
- Exact-head preflight opened all 19 required sources on the final implementation head.
- The repo-clone artifact was downloaded again after PR #231 merged. Its sidecar digest and byte count were verified, then it was extracted directly as a working Git repository. Git reported the exact PR head, 1,911 reachable commits and 120 refs; the extracted tree exactly matched the current dev merge tree.
