# Portable harness core

Repository-neutral shell tools. This directory is owned by the Harness repository and is consumed through the Harness Git submodule. Never copy, vendor, fork, or independently version this directory inside a target repository.

- fetch_repo_snapshot.sh — validate and materialize a complete Git Data API snapshot from Connector responses.
- build_snapshot.sh — package the exact checked-out tree and Git-blob manifest in CI.
- install_snapshot.sh — safely install a snapshot archive after manifest, path, size and blob-hash verification.
- run-adapter-checks.sh — execute adapter fast/full/PR/report command groups; includes contract self-tests.
- check_syntax.sh — validate shell syntax under tools/harness/.
- check_markdown_links.sh — validate local Markdown links, images and reference labels.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional fast, full and pr arrays. Each check has a name, a non-empty command argument array, optional required_paths and optional working_directory. Repetition review is orchestrated by CI: fast runs inspect only the triggering commit's changed files with `--changed-from BASE_SHA --head COMMIT_SHA`, while the full repository inventory is reserved for the ready-for-review transition. A snapshot request may set `change_sha` to retry a missing or failed commit report without changing the snapshot's target head.

Missing prerequisites skip only that check and are reported. A command failure fails the run. Working directories are isolated in subshells.

Run the contract fixtures:

~~~bash
bash tools/harness/core/run-adapter-checks.sh --self-test
~~~

## Porting

Do not port this directory by copying it. Add the whole Harness repository as a Git submodule (normally at `.harness/`) and invoke the tools through that submodule path. Keep consumer paths, commands and policy in a target-owned adapter config and target-owned workflow; do not duplicate Harness implementation files. If a target needs domain-specific knowledge modules maintained in separate repositories, attach those repositories as Git submodules at their declared integration paths and initialize them recursively. The core does not require Node or Python.
