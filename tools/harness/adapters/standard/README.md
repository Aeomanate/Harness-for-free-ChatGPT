# Standard adapter

The standard adapter config provides baseline checks for this repository. Consumer repositories should replace its commands and prerequisites with their own checks while keeping the portable core unchanged.

Configuration: ci.json.

## Consumer adapter configuration

A consuming repository owns its adapter config and should keep it outside the Harness submodule (for example, `.github/harness-ci.json`). The reusable consumer workflow sets `HARNESS_WORKSPACE_ROOT` to the target repository root so configured commands and paths resolve against the target. Do not copy project-specific checks into the shared standard adapter.
