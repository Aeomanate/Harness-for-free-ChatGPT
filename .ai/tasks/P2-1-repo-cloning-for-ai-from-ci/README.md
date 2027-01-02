# Repo cloning for AI from CI

## Original request

"Continue. Make a full clone and name it \"Repo cloning for AI from CI\". Merge it into dev and immediately use new tool."

"Add this as option. You shouldn't receive full repo each time - only when you need the history. So, snapshot should be preserved. And add just a new request - repo clone. Proceed."

## Severity

Additive

## Priority

P2 — Add on-demand access to Git history without changing the lightweight snapshot workflow.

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

- [ ] Capture repo-clone request and design | Preserve snapshot behavior and define separate full-checkout artifact contract.
- [ ] Add full-checkout archive option | Package the actual CI workspace and .git metadata without reconstruction.
- [ ] Publish separate CI clone artifact | Upload exact-head archive alongside the existing source snapshot.
- [ ] Add archive integrity tests | Verify history, refs, commit identity, credentials and extraction.
- [ ] Add explicit repo-clone retrieval request | Keep ordinary snapshot retrieval lightweight.
- [ ] Update canonical recovery guidance | Document when and how to request the full repository archive.
- [ ] Validate and review implementation | Pass focused tests and exact-head CI without changing snapshot behavior.
- [ ] Merge and use the new request | Merge to dev and retrieve the full archive from the resulting exact-head CI run.

## Pull-request allocation

- Unassigned
