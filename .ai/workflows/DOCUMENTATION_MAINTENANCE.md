# Documentation maintenance

In a consuming repository, prefix shared tool paths with the configured Harness submodule path (the examples use `.harness/`). When working inside the Harness repository itself, use `tools/harness/` directly. The repetition profiler requires Python 3.10+.

Load the language and density rules from ../rules/REPOSITORY_INVARIANT.md and canonical ownership from ../rules/CONTENT_OWNERSHIP.md.

## Change discipline

1. Find the canonical owner.
2. Update the owner first.
3. Change dependents only when their meaning or navigation changes.
4. Remove duplicated copies; do not replace them with paraphrases.
5. Keep unrelated domains separate.
6. Preserve uncertainty and conflicting evidence.
7. Validate links, references, repeated facts and unexplained fields.

Apply this sequence when changing repository documentation and its navigation. It is a maintenance procedure, not a repository invariant.

## Repetition review

Run `python3 .harness/tools/harness/utilities/repeated_phrases.py` from a consuming repository root. The profiler scans tracked files when Git is available; if `git ls-files` fails, it logs a warning and falls back to a recursive filesystem scan. Both paths exclude the configured build, vendor, cache and VCS directories. Only Markdown files contribute prose segments; identical-content detection covers all discovered files.

Defaults: current directory as root; 4–18-word phrase windows; at least 2 independent segments; 5-word minimum sentences; clustered view; 200 rows per report section; automatic worker selection. The report includes identical-file groups, repeated sentences and clustered phrase windows. The row limit applies separately to each section; `--top 0` removes the limit.

- `--view clusters`: grouped phrase clusters (default).
- `--view raw`: raw repeated phrase windows; pass `--top 0` to inspect all windows.
- `--view both`: clusters and raw windows; pass `--top 0` for exhaustive output.
- `--top 30`: limit each report section to the 30 highest-ranked rows.
- `--changed-from BASE_SHA`: compare an explicit full base commit with `HEAD` (or the commit supplied by `--head`) using the two-commit tree diff `BASE..HEAD`, not a merge-base three-dot PR range. Only added, copied, modified and renamed files that still exist are included.
- `--exclude`: add a directory or relative path to the exclusions.
- `--output`: write a report; an output file inside the scan root is excluded from its own inventory.

Automatic workers respect available CPUs, container CPU quotas and memory limits, with a hard maximum of 8. The profiler stays serial for corpora below 8 MiB or CPU allocations of 2 or fewer. A positive `--jobs` value caps automatic workers; it does not force that many workers.

Examples:

```sh
python3 .harness/tools/harness/utilities/repeated_phrases.py --view clusters --top 30
python3 .harness/tools/harness/utilities/repeated_phrases.py --view raw --top 0
python3 .harness/tools/harness/utilities/repeated_phrases.py --view both --top 0
```

Treat profiler output as review evidence, not an auto-delete list. Preserve repeated domain terms, required labels, independent constraints and intentional summaries. State each fact once, link to its canonical owner and remove repeated prose only when it adds no new constraint or evidence. CI triggers and report production are implemented by the repository workflows; the [session workflow](WORKFLOW.md#implementation-and-validation) owns assistant-side validation review and handoff.

## Link and density checks

- Run `HARNESS_WORKSPACE_ROOT="$PWD" bash .harness/tools/harness/core/check_markdown_links.sh` after moving or editing Markdown files.
- Apply table/prose density rules from ../rules/REPOSITORY_INVARIANT.md; this workflow owns only the review procedure.
