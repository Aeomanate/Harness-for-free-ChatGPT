# Portable harness core

Repository-neutral shell tools. This directory is owned by the Harness repository and is consumed through the Harness Git submodule. Never copy, vendor, fork, or independently version this directory inside a target repository.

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

Do not copy or vendor this directory. Follow the [target integration guide](../integration/README.md) to attach Harness and any separate domain modules as submodules. Keep consumer settings in the consumer's own configuration and workflow.
