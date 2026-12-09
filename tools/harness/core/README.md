# Portable harness core

Repository-neutral shell tools, maintained and versioned as part of the Harness repository. This directory is not a standalone distribution unit.

- fetch_repo_snapshot.sh — fetch and validate repository tree/blob snapshots through Connector responses.
- build_snapshot.sh — package the exact checked-out tree and Git-blob manifest in CI.
- install_snapshot.sh — safely install a snapshot archive after manifest, path, size and blob-hash verification.
- run-adapter-checks.sh — execute one adapter's fast/full/PR command group; includes contract self-tests.
- run-consumer-checks.sh — compose the Harness baseline and an optional target-owned overlay in one CI job.
- check_syntax.sh — validate shell syntax under tools/harness/.
- check_markdown_links.sh — validate local Markdown links, images and reference labels.

## Adapter contract

The adapter schema and check semantics are documented in [Harness architecture](../ARCHITECTURE.md#adapter-contract). Commands execute from their configuration's repository root unless working_directory is set. The standard adapter is Harness-owned; a consumer overlay is target-owned and is never copied into this directory.

Run the runner contract fixtures:

~~~bash
bash tools/harness/core/run-adapter-checks.sh --self-test
~~~

Run the composition contract fixtures:

~~~bash
bash tools/harness/core/run-consumer-checks.sh --self-test
~~~

## Porting

For target setup and submodule requirements, follow the [target integration guide](../integration/README.md). Keep consumer settings in the target repository's .github/harness/ci.json.
