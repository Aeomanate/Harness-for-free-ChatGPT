# Harness tooling folder instructions

- `core/` contains repository-neutral scripts and their contract documentation; consuming repositories use them through the Harness submodule.
- `utilities/` contains optional reusable maintenance tools.
- `adapters/standard/` contains the Harness-owned baseline adapter. Consumer-specific overlays and checks remain in the target repository.
- `session/` contains ChatGPT-session delivery tools. These are not consumer dependencies and must not be called from reusable consumer CI.
- Keep provider authentication and API code outside `core/`.
- Every executable has one owner and one documented caller. Do not add duplicate entry points or compatibility wrappers.
- Update the relevant README and architecture map when adding, moving or retiring a tool.
