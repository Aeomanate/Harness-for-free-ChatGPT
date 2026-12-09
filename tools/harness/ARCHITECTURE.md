# Harness architecture

## Ownership boundaries

| Location | Owns | Must not contain |
|---|---|---|
| `.ai/rules/`, `.ai/workflows/` | Assistant policies and operating procedures | Executable scripts |
| `tools/harness/core/` | Repository-neutral snapshots, adapter runner and Markdown/shell utilities | Repository identity, domain checks or CI-provider API code |
| `tools/harness/adapters/standard/` | Harness repository's own baseline checks | Consumer-specific checks or target configuration |
| Target repository CI overlay | Optional target-owned checks | Copies or modifications of Harness core |
| `tools/harness/utilities/` | Optional reusable maintenance utilities | Consumer-specific assumptions |
| `.github/workflows/` | CI event wiring and job sequencing | Domain validation implementation |

## Portable core

The core owns exact-head Git Data API snapshot ingestion and verification, CI snapshot packaging, safe snapshot installation, a versioned adapter command runner, local Markdown link validation and shell syntax checks.

The core uses shell utilities and has no Node, Python, CI-provider or repository-identity dependency. Authenticated API calls are supplied by the connected GitHub service or CI toolkit outside the core.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional `fast`, `full` and `pr` arrays. Each check has a name, a non-empty command argument array, optional repository-relative `required_paths` and an optional safe repository-relative `working_directory`. Commands run from the configured repository root unless `working_directory` is set. Missing `required_paths` skip only that check and are reported; command failures fail the run. Working directories are isolated in subshells.

The standard adapter at `tools/harness/adapters/standard/ci.json` is the Harness repository's baseline, not a consumer template. A target may add an overlay at `.github/harness/ci.json` in its own repository. The reusable consumer workflow runs the standard adapter and optional target overlay as separate sequential steps in one job. GitHub Actions continues after either step fails and a final step combines their outcomes into the job's required status.

The target overlay may invoke shared Harness utilities through the submodule path from the target root. Keep target-specific scripts and configuration outside the Harness submodule; do not copy shared utilities into the target.

## CI boundary

CI workflows call adapter entry points and snapshot tools. GitHub event context, permissions and API actions stay in workflow YAML and GitHub-maintained actions; they are not imported into the portable core.

Fast checks should be inexpensive. Full checks are deliberate repository-wide validation. The standard adapter's full group includes the Harness repetition inventory; consumer CI additionally scans the target repository on every non-draft PR event. The [session workflow](../../.ai/workflows/WORKFLOW.md#ci-and-pull-request-lifecycle) owns the trigger and report-review procedure. Snapshot creation is independent of full validation: an exact-head snapshot is an input artifact, not evidence that validation passed.

## Consumer CI lifecycle

The reusable workflow at `.github/workflows/consumer-ci.yml` owns target checkout, ephemeral Harness-main refresh, baseline/overlay sequencing, work-context artifact creation and failed-full draft restoration. GitHub Actions handles step conditions and failure aggregation inside one job; no custom composition runner or second restoration job is needed. The target gitlink remains a reproducible historical pin; each CI run resolves and records the latest Harness main independently.
