# Harness tooling folder instructions

- core/ contains repository-neutral scripts and their contract documentation.
- utilities/ contains optional reusable maintenance tools.
- adapters/ contains consumer-owned configurations and entry points.
- Keep provider authentication and API code outside core/.
- Every executable has one owner and one documented caller. Do not add duplicate entry points or compatibility wrappers.
- Update the relevant README and architecture map when adding, moving or retiring a tool.
