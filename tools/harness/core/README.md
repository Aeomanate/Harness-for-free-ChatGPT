# Portable harness core

Repository-neutral shell tools. Copy/version this directory as a unit.

- fetch_repo_snapshot.sh — validate and materialize a complete Git Data API snapshot from Connector responses.
- build_snapshot.sh — package committed regular files and record direct submodule gitlink pins in the CI manifest.
- install_snapshot.sh — safely install a snapshot archive after manifest, path, size and blob-hash verification.
- integrate_patch_bundle.sh — validate an ordered patch-only ZIP against its exact base, prepare one commit per patch in a detached worktree, then publish the prepared branch on a second invocation.
- run-adapter-checks.sh — execute adapter fast/full/PR/report command groups; includes contract self-tests.
- check_syntax.sh — validate shell syntax under tools/harness/.
- check_markdown_links.sh — validate local Markdown links/images, reference labels, GitHub-style heading fragments and explicit HTML IDs/names.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional fast, full, pr and snapshot_report arrays. Each check has a name, a non-empty command argument array, optional required_paths and optional working_directory.

Missing prerequisites skip only that check and are reported. A command failure fails the run. Working directories are isolated in subshells.

Run the contract fixtures:

~~~bash
bash tools/harness/core/run-adapter-checks.sh --self-test
~~~

## Porting

Copy this directory into a repository, provide a repository-owned adapter config and call it from that repository's workflow. Keep consumer paths, commands and policy in the adapter. Snapshot archives exclude submodule contents; direct gitlink paths and pinned commits remain in the manifest. The installer preflights member types and file/directory collisions before extraction, then verifies archive members and file contents against the manifest. Root-sensitive tools honor `HARNESS_WORKSPACE_ROOT` so commands invoked through a target repository submodule operate on the target tree. The Markdown link checker and commit-message checker also accept explicit `--root` overrides. The core does not require Node or Python. Patch-bundle validation uses `zipinfo`, `unzip`, `sha256sum` and standard shell utilities.

## Patch bundle integration

The patch runner stays in the repository at `tools/harness/core/integrate_patch_bundle.sh`; patch bundles contain no runner or helper scripts. Invoke it with exactly one argument: a patch folder or ZIP archive.

A bundle contains `patches.conf`, `MANIFEST.sha256`, and `patches/`. The tab-separated config lists target branches and their ordered series files:

~~~text
branch<TAB>target-branch<TAB>patches/target/series.tsv
~~~

Each series file contains tab-separated patch paths (relative to `patches/`) and one-line English commit messages. The runner fetches each target branch's current remote content, switches branches, applies each patch using its content context, and commits it. It does not pin or compare a base commit/tree SHA and does not depend on the branch checked out when invoked. After every series applies, it publishes all target branches with one atomic push and restores the original checkout. A patch that does not apply, or that produces no change, is an error; already-applied patches are not silently skipped.

Run from any clean checkout in the target repository:

~~~bash
bash tools/harness/core/integrate_patch_bundle.sh PATH_TO_PATCH_FOLDER_OR_ZIP
~~~
