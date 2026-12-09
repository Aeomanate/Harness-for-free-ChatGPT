# Standard adapter

The standard adapter is the Harness repository's own baseline. It validates the shared Harness implementation and is always executed by the reusable consumer workflow before any target-specific checks.

Consumer repositories do not replace, copy or edit this configuration. They may add a target-owned overlay outside the Harness submodule; the target integration guide defines its location and provides a ready-to-copy example.

Configuration: `ci.json`.
