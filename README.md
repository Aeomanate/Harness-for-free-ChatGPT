# Reusable Work Harness

A repository-neutral set of assistant workflows, shell tools and CI building blocks for structured software and documentation work.

## Start here

1. Read .ai/workflows/WORKFLOW.md.
2. Load only the rules and workflows relevant to the current task.
3. Use portable scripts under tools/harness/; keep consumer-specific commands in an adapter configuration.

## Contents

- .ai/ — operating rules, task workflows and templates.
- tools/harness/core/ — repository-neutral snapshots, adapter execution and Markdown/shell validation.
- tools/harness/utilities/ — optional repository-maintenance utilities.
- tools/harness/adapters/ — consumer-owned check configurations.
- .github/ — thin CI wiring and one-shot CI request handling.

The harness contains no application implementation or project-specific requirements. Consumer repositories provide their own adapter configuration and domain checks.
