# Standard adapter

The standard adapter is the Harness repository's own baseline. It validates the shared Harness implementation and is always executed by the reusable consumer workflow before any target-specific checks.

Consumer repositories do not replace, copy or edit this configuration. They add an optional target-owned overlay at .github/harness/ci.json in the target repository, outside the Harness submodule. The consumer workflow detects the file and runs it after the Harness baseline.

Configuration: ci.json.
