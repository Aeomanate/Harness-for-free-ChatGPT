# Documentation maintenance

Load the language and density rules from ../rules/REPOSITORY_INVARIANT.md and canonical ownership from ../rules/CONTENT_OWNERSHIP.md.

## Repetition review

- Run python3 tools/harness/utilities/repeated_phrases.py to inventory repeated sentences and long phrases across Markdown paragraphs and table cells.
- Use --view raw to inspect every repeated window, --view clusters for grouped overlaps, or --view both for both views.
- Treat profiler output as review evidence, not an auto-delete list. Preserve repeated domain terms, required labels, independent constraints and intentional summaries.
- State each fact once, link to its canonical owner and remove repeated prose only when it adds no new constraint or evidence.

## Link and density checks

- Run bash tools/harness/core/check_markdown_links.sh after moving or editing Markdown files.
- Apply table/prose density rules from ../rules/REPOSITORY_INVARIANT.md; this workflow owns only the review procedure.
