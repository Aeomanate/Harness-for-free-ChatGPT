# Portable harness core

Repository-neutral shell tools, maintained and versioned as part of the Harness repository. Consumers should use the submodule rather than copy this directory; keep the core as a coherent unit.

- `fetch_repo_snapshot.sh` — fetch and validate repository tree/blob snapshots through Connector responses.
- `build_snapshot.sh` — package committed regular files and record direct submodule gitlink pins in the CI manifest.
- `install_snapshot.sh` — safely install a snapshot archive after manifest, path, size and blob-hash verification.
- `run-adapter-checks.sh` — execute adapter fast/full/PR/report command groups; includes contract self-tests.
- `check_syntax.sh` — validate shell syntax under `tools/harness/`.
- `check_markdown_links.sh` — validate local Markdown links/images, reference labels, GitHub-style heading fragments and explicit HTML IDs/names.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional fast, full, pr and snapshot_report arrays. Each check has a name, a non-empty command argument array, optional required_paths and optional working_directory. The schema and check semantics are documented in [Harness architecture](../ARCHITECTURE.md#adapter-contract).

Missing prerequisites skip only that check and are reported. A command failure fails the run. Working directories are isolated in subshells.

Run the contract fixtures:

~~~bash
bash tools/harness/core/run-adapter-checks.sh --self-test
bash tools/harness/core/check_syntax.sh --self-test
~~~

## Porting

For target setup and submodule requirements, follow the [target integration guide](../integration/README.md). Keep consumer paths, commands and policy in the adapter; the standard adapter is Harness-owned and a consumer overlay is target-owned. Snapshot archives exclude submodule contents; direct gitlink paths and pinned commits remain in the manifest. The installer preflights member types and file/directory collisions before extraction, then verifies archive members and file contents against the manifest. Root-sensitive tools honor `HARNESS_WORKSPACE_ROOT`; the Markdown link checker and commit-message checker also accept explicit `--root` overrides. Provider-specific workflow validation belongs under `.github/`, not in the portable core. The core does not require Node or Python.
