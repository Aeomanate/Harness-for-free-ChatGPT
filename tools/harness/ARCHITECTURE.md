# Harness architecture

## Ownership boundaries

| Location | Owns | Must not contain |
|---|---|---|
| `.ai/standards/`, `.ai/workflows/` | Shared standards and operating procedures | Executable scripts |
| `tools/harness/core/` | Repository-neutral snapshots, adapter runner and Markdown/shell utilities | Repository identity, domain checks, session delivery or CI-provider API code |
| `tools/harness/adapters/standard/` | Harness repository's own baseline checks | Consumer-specific checks or target configuration |
| Target repository CI overlay | Optional target-owned checks | Copies or modifications of Harness core |
| `tools/harness/utilities/` | Optional reusable maintenance utilities, including consumer PR merge-candidate validation | Consumer-specific assumptions |
| `tools/harness/session/` | Session-only tool boundary | Consumer runtime dependencies or reusable CI entry points |
| `.github/workflows/` | CI event wiring and job sequencing | Domain validation implementation |
| `.github/scripts/` | Provider-specific API helpers using the runner's authenticated toolkit | Portable core or consumer policy |

## Portable core

The core owns exact-head Git Data API snapshot ingestion and verification, CI snapshot packaging, safe snapshot installation, a versioned adapter command runner, local Markdown link validation and shell syntax checks.

The core uses shell utilities and has no Node, Python, CI-provider or repository-identity dependency. Authenticated API calls are supplied by the connected GitHub service or CI toolkit outside the core.

## Session delivery tools

The session tool remains outside portable core and consumer CI. Its purpose, bundle format and execution contract are owned by the [session tool README](session/README.md).

## Adapter contract

The [core README](core/README.md) owns the adapter schema, path constraints and execution behavior.

The standard adapter at `tools/harness/adapters/standard/ci.json` is the Harness repository's baseline, not a consumer template. A target may add an overlay at `.github/harness/ci.json` in its own repository. The reusable consumer workflow runs the standard adapter and optional target overlay as separate sequential steps in one job. GitHub Actions continues after either step fails and a final step combines their outcomes into the job's required status.

The target overlay may invoke shared Harness utilities through the submodule path from the target root. Keep target-specific scripts and configuration outside the Harness submodule; do not copy shared utilities into the target.

## CI boundary

CI workflows own event routing, permissions, artifact production and job sequencing. Provider-specific event context and API actions stay in workflow YAML and GitHub-maintained actions; they are not imported into the portable core.

The standard adapter's full group validates the Harness repository. Consumer CI additionally runs the target-owned overlay and target-wide repetition inventory. The [integration guide](integration/README.md) owns the consumer setup, AI-instruction authority/reorganization and lifecycle contract; the reusable implementation is `.github/workflows/consumer-ci.yml`. Snapshot creation is an input-artifact operation, not evidence that validation passed.
