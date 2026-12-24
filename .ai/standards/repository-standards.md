# Repository standards

## Language

- English is the default language for human-authored repository content, commit messages and pull-request text.
- Translate or summarize non-English source material before recording it. Preserve source links and technical identifiers when needed; do not retain long non-English quotations.
- Automated script checks can detect some non-Latin writing systems but cannot prove that Latin-script prose is English. Human review remains necessary.

## Documentation quality

- Keep one canonical explanation for each fact, decision, constraint and procedure. Link to the owner instead of paraphrasing it elsewhere.
- Keep identifiers only when they support exact identification, lookup or tooling.
- Remove columns and prose that repeat derivable values or boilerplate. Preserve distinct decision dimensions, evidence and uncertainty.
- Prefer concise headers and fragments over sentence-length table cells. Define repeated caveats once.
- Keep source claims, observed behavior, compatibility conclusions, implementation state and test results distinct.
- Use explicit unknown/not-applicable values rather than guessing.
- Include dates and versions only when they materially support a decision or traceability; identify what a date/version refers to.

## Product maturity

- Implement the current user-requested behavior and maintain one current implementation and one documented path.
- Do not preserve or introduce support for prior behavior, interfaces, data formats, configuration, platforms, workflows, aliases, fallbacks, adapters, shims, migrations or parallel paths unless the current request explicitly requires it.
- When a requested change encounters existing behavior or code whose retention materially affects the result, ask the user whether it must remain before carrying it forward, extending it or adding support around it. Do not assume backward compatibility or silently expand the codebase.
- If the user has not approved additional support, do not add it. Keep the implementation limited to the current requested contract and the code needed for it.
- Do not remove unrelated existing code or make a destructive migration decision solely because the code appears old; ask the user when that removal or behavior change is material or ambiguous.
- Do not add duplicate historical paths, lifecycle labels or archival copies to active repository content. Preserve historical rationale in Git history, not parallel implementations or active documentation.
- Reconsider compatibility overhead only when the user explicitly requests it or real users demonstrably depend on it.

## Reports

- Keep user-facing progress and validation reports short. Prefer compact tables, status markers and progress bars over long narrative paragraphs.
- Report only outcome, evidence, blockers and next action. Link to detailed logs or archives instead of reproducing them.
- Do not repeat the same result in prose after showing it in a table.

## Blocker handling

- Before reporting a blocker, inspect the available repository state and tools and attempt straightforward, low-risk fixes within the user's authorization.
- Resolve routine branch drift, stale references, missing generated files and validation setup issues when they can be corrected safely; do not transfer avoidable work to the user.
- Do not call a task blocked merely because the first approach failed. Try the supported alternative and verify the result.
- Report a blocker only when resolution requires an external decision, unavailable permission, inaccessible resource or a material risk beyond the authorized scope. State the exact dependency and the smallest action needed.
