# ChatGPT-session patch delivery

This tool exists for one workflow: an online ChatGPT session produces a large batch of changes in its local working container, and the user needs to apply that batch to a local checkout. For a large change set, one reviewed patch archive is more reliable and faster to transfer than updating many files individually through the GitHub Connector.

It is **not** a consumer-repository feature. Do not install it as a consumer dependency, call it from reusable consumer CI, or copy it into target repositories. Small changes should continue to use the GitHub Connector directly.

## Bundle contract

The runner is stored in this Harness repository at [`apply_patch_bundle.sh`](apply_patch_bundle.sh). The archive contains data only, never a copy of the runner or helper scripts. Invoke the runner with exactly one argument: a patch directory or ZIP archive.

A bundle contains:

- `patches.conf` — ordered target branches and optional branch dependencies.
- `MANIFEST.sha256` — checksums for every payload file exactly once; the manifest does not hash itself.
- `patches/` — ordered patch series and patch files.

Example `patches.conf`:

~~~text
branch<TAB>harness/extract-common-workflows<TAB>patches/pr1/series.tsv
branch<TAB>harness/consumer-ci-lifecycle<TAB>patches/pr2/series.tsv
depends<TAB>harness/consumer-ci-lifecycle<TAB>harness/extract-common-workflows
~~~

Each series file contains tab-separated patch paths (relative to `patches/`) and one-line English commit messages. A `depends` record means the child branch is prepared on top of the prepared parent candidate, preserving stacked-PR changes. The parent branch record must appear first.

ZIP archives may include ordinary directory entries such as `patches/` and `patches/pr1/`. Absolute paths, traversal, backslashes, control characters, symlinks, special files, unexpected files, duplicate entries, incomplete manifests and invalid patch records are rejected before branch preparation.

## Runtime prerequisites

- Bash 4.0 or newer.
- Git with worktree support and a remote that supports atomic pushes.
- `sha256sum`, `awk`, `sort`, `uniq`, `unzip`, `zipinfo`, `find`, `sed`, `dirname`, `basename`, `mktemp`, `cp`, `mkdir` and `rm`.
- Configured Git `user.name` and `user.email` in the target checkout.
- Exactly one `origin` fetch URL and one push URL, with identical URL values; split or multi-URL remotes are rejected to preserve the single-target atomic-push guarantee.

The runner checks its Bash version and all required external commands before resolving the bundle path or preparing any target branch. The linked 1.10.0 stable release predates these complete preflight checks; it still requires Bash 4+ and the listed commands, but does not explicitly guard the Bash version or check every dependency. The complete preflight becomes available in a stable release only after this change is integrated and promoted.

## Execution contract

Run from any clean checkout of the target repository with an `origin` remote and configured `user.name` / `user.email`:

~~~bash
bash tools/harness/session/apply_patch_bundle.sh PATH_TO_PATCH_FOLDER_OR_ZIP
~~~

The runner requires `origin` to resolve to one identical fetch and push URL, then fetches the latest remote tip for each target branch and applies content-based patches in detached temporary worktrees. It does not switch the user's checkout or update local branch refs. It restores the original `FETCH_HEAD`, prepares every branch before publication, and publishes all branch updates in one atomic push. If preparation fails, local branch refs and remote branches remain unchanged; if the remote moves before publication, the atomic push is rejected rather than overwriting the newer work.

Bundles intentionally do not pin a base commit or tree SHA: patches are checked against the freshly fetched branch contents. A patch that does not apply, or that produces no change, is an error; already-applied patches are not silently skipped. The runner requires a clean working tree and a Git remote that supports atomic pushes.

## Obtain and use without Harness integration

The runner is a standalone Bash script. Its canonical source remains in this repository; a target repository does not need the Harness submodule, Harness CI, configuration files or copied helper scripts.

For a reproducible tool version, obtain the script from an immutable stable release tag:

- [Harness 1.10.0 — apply_patch_bundle.sh](https://github.com/Aeomanate/Harness-for-free-ChatGPT/blob/1.10.0/tools/harness/session/apply_patch_bundle.sh)
- [Raw script](https://raw.githubusercontent.com/Aeomanate/Harness-for-free-ChatGPT/1.10.0/tools/harness/session/apply_patch_bundle.sh)

Save the raw file outside the target checkout (for example, in a temporary tools directory), inspect the selected version, and invoke it with the patch directory or ZIP as its only argument:

~~~bash
bash /path/to/apply_patch_bundle.sh /path/to/patch-bundle.zip
~~~

The target checkout needs a clean working tree, an `origin` remote that supports atomic pushes, and configured Git author identity. The machine running the script needs the runtime prerequisites listed above. The target repository itself does not need Harness configuration or a Harness submodule.

When a newer stable Harness release is published, use that release's immutable tag in the source links. Do not silently switch an in-progress patch batch to a different runner version.

## Portability evidence

The regression fixture runs the runner by its external script path while the target is a separate temporary Git repository with no Harness files or submodule. It prepares two dependent branch/PR series, injects a later-branch failure to verify no partial publication, and then validates a successful atomic retry. This is evidence of target independence and multi-branch behavior; it is not a runtime test against a separately hosted consumer repository.

## Regression test

Run the [local bare-remote fixture](test_apply_patch_bundle.sh):

~~~bash
bash tools/harness/session/test_apply_patch_bundle.sh
~~~

It verifies manifest completeness, failure on a later branch without partial local/remote updates, preserved checkout and `FETCH_HEAD`, normal ZIP directory entries, stacked-branch integration and successful atomic publication.
