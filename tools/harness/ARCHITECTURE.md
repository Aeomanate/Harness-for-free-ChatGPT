# Harness architecture

## Ownership boundaries

| Location | Owns | Must not contain |
|---|---|---|
| .ai/rules/, .ai/workflows/ | Assistant policies and operating procedures | Executable scripts |
| tools/harness/core/ | Repository-neutral snapshots, adapter runner and Markdown/shell utilities | Repository identity, domain checks or CI-provider API code |
| tools/harness/adapters/standard/ | Harness repository's own baseline checks | Consumer-specific checks or target configuration |
| Target repository .github/harness/ci.json | Optional target-owned overlay checks | Copies or modifications of Harness core |
| tools/harness/utilities/ | Optional reusable maintenance utilities | Consumer-specific assumptions |
| .github/workflows/ | CI event wiring and job sequencing | Domain validation implementation |
| .github/scripts/ | CI-provider API helpers using the runner's authenticated toolkit | Portable core or consumer policy |

## Portable core

The core owns exact-head Git Data API snapshot ingestion and verification, CI snapshot packaging, safe snapshot installation, a versioned adapter command runner, local Markdown link validation and shell syntax checks.

The core uses shell utilities and has no Node, Python, CI-provider or repository-identity dependency. Authenticated API calls are supplied by the connected GitHub service or CI toolkit outside the core.

## Adapter contract

A version-1 adapter config contains a non-empty adapter identifier and optional fast, full and pr arrays. Each check has a name, a non-empty command argument array, optional repository-relative required_paths and an optional safe repository-relative working_directory. Commands run from the configured repository root unless working_directory is set. Missing required_paths skip only that check and are reported; command failures fail the run. Working directories are isolated in subshells.

The standard adapter at tools/harness/adapters/standard/ci.json is the Harness repository's baseline, not a consumer template. A target may add an overlay at .github/harness/ci.json in its own repository. The reusable consumer workflow invokes run-consumer-checks.sh, which executes the standard adapter with the Harness submodule as its root, then executes the optional target overlay with the target repository as its root. Both phases run in one Actions job and their failures are aggregated.

The target overlay may use shared utilities through paths such as .harness/tools/harness/utilities/check_english_only.sh. These commands run from the target root, so the submodule path is explicit. Keep all target-specific scripts and configuration outside the Harness submodule.

## CI boundary

CI workflows call adapter entry points and snapshot tools. Provider-specific authentication, API calls and event context remain in .github/scripts/; they are not imported into the portable core.

Fast checks should be inexpensive and run on each push. Full checks are deliberate repository-wide validation. The full repetition inventory is scheduled by CI only on the user-triggered ready_for_review transition; it is not part of the standard adapter command list. Snapshot creation is independent of full validation: an exact-head snapshot is an input artifact, not evidence that validation passed.

## Consumer CI lifecycle

The reusable workflow at .github/workflows/consumer-ci.yml owns target checkout, ephemeral Harness-main refresh, fast/full phase selection, work-context artifact creation and failed-full draft restoration. The target-owned overlay is optional; the Harness baseline always runs. The target gitlink remains a reproducible historical pin; each CI run resolves and records the latest Harness main independently.
