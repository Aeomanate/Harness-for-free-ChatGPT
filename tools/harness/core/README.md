# Portable harness core

Repository-neutral shell tools, maintained and versioned as part of the Harness repository. This directory is not a standalone distribution unit.

- fetch_repo_snapshot.sh — fetch and validate repository tree/blob snapshots through Connector responses.
- build_snapshot.sh — package the exact checked-out tree and Git-blob manifest in CI.
- install_snapshot.sh — safely install a snapshot archive after manifest, path, size and blob-hash verification.
- run-adapter-checks.sh — execute adapter fast/full/PR command groups; includes contract self-tests.
- check_syntax.sh — validate shell syntax under tools/harness/.
- check_markdown_links.sh — validate local Markdown links, images and reference labels.

## Adapter contract

The adapter schema and check semantics are documented in [Harness architecture](../ARCHITECTURE.md#adapter-contract). This README covers core entry points and porting only.

Run the contract fixtures:

~~~bash
bash tools/harness/core/run-adapter-checks.sh --self-test
~~~

## Porting

For target setup and submodule requirements, follow the [target integration guide](../integration/README.md). Keep consumer settings in the consumer's own configuration and workflow.
