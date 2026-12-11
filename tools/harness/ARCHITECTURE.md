# Harness architecture

## Ownership boundaries

| Location | Owns | Must not contain |
|---|---|---|
| .ai/rules/, .ai/workflows/ | Assistant policies and operating procedures | Executable scripts |
| tools/harness/core/ | Repository-neutral snapshots, adapter runner, patch integration and Markdown/shell utilities | Repository identity, domain checks or CI-provider API code |
| tools/harness/adapters/<name>/ | Consumer-owned check configuration and adapter-specific entry points | Generic reusable core |
| tools/harness/utilities/ | Optional reusable maintenance utilities | Consumer-specific assumptions |
| .github/workflows/ | CI event wiring and job sequencing | Domain validation implementation |
| .github/scripts/ | CI-provider API helpers using the runner's authenticated toolkit | Portable core or consumer policy |

## Portable core

The core owns exact-head Git Data API snapshot ingestion and verification, CI snapshot packaging, safe snapshot installation, a versioned adapter command runner, local Markdown link validation, shell syntax checks and ordered multi-branch patch integration.

The patch integration runner consumes one folder or ZIP argument. Bundle configuration selects target branches and ordered patch series; the runner applies patches against each branch's current remote content, commits each patch and publishes all target branches atomically. Bundles contain patch data and configuration, never executable runner copies. See `tools/harness/core/README.md` for the bundle contract.

The core uses shell utilities and has no Node, Python, CI-provider or repository-identity dependency. Authenticated API calls are supplied by the connected GitHub service or CI toolkit outside the core.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional fast, full, pr and snapshot_report arrays. Each check has a name, a non-empty command argument array, optional repository-relative required_paths and an optional safe repository-relative working_directory.

Missing prerequisites skip only that check and are reported. A command failure fails the run. Working directories are isolated in subshells.

## CI boundary

CI workflows call adapter entry points and snapshot tools. Provider-specific authentication, API calls and event context remain in .github/scripts/; they are not imported into the portable core.

Fast checks should be inexpensive and run on each push. Full checks are deliberate repository-wide validation. Snapshot creation is independent of full validation: an exact-head snapshot is an input artifact, not evidence that validation passed.
