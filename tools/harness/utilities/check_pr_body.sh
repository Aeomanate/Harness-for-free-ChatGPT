#!/usr/bin/env bash
set -Eeuo pipefail
SELF_TEST=0; BODY_FILE=""
usage(){ printf 'Usage: check_pr_body.sh --file BODY | --self-test\n'; }
fail(){ printf 'ERROR: %s\n' "$*" >&2; printf '%s\n' '[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.' >&2; exit 1; }
while (($#)); do
  case "$1" in
    --file) (($#>=2)) || fail '--file requires a path'; BODY_FILE=$2; shift 2;;
    --self-test) SELF_TEST=1; shift;;
    -h|--help) usage; exit 0;;
    *) fail "Unknown argument: $1";;
  esac
done
if ((SELF_TEST)); then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  cat > "$tmp/body.md" <<'BODY'
## Problem

The current process cannot identify the required outcome from the existing pull request description without reconstructing the missing context.

## Impact

Reviewers may misunderstand the reason for the change and fail to assess whether the proposed implementation solves the actual issue.

## Original task

| Severity | Original tasks |
|---|---|
| **Substantial** | A |
| **Additive** | <ul><li>B</li><li>C</li></ul> |
| **Fixes** | D |

## Execution / implementation

- Completed work.

## Handoff

- User reviews and merges.
BODY
  bash "$0" --file "$tmp/body.md" || fail 'Self-test rejected a valid PR body'
  guidance='[instructions] STOP: Check whether repository guidance was missed. Read INDEX.md and AGENTS.md, then every indexed standard/rule and workflow carefully before editing or retrying.'
  sed '/^## Problem$/,/^## Impact$/d' "$tmp/body.md" > "$tmp/no-problem.md"
  invalid_output="$(bash "$0" --file "$tmp/no-problem.md" 2>&1)" && fail 'Self-test accepted a missing Problem section'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Missing Problem failure omitted mandatory-reading guidance'
  cat > "$tmp/empty-impact.md" <<'BODY'
## Problem

The current process cannot identify the required outcome from the existing pull request description without reconstructing the missing context.

## Impact

## Original task

| Severity | Original tasks |
|---|---|
| **Substantial** | A |
| **Additive** | — |
| **Fixes** | — |

## Execution / implementation

- Completed work.

## Handoff

- User reviews and merges.
BODY
  invalid_output="$(bash "$0" --file "$tmp/empty-impact.md" 2>&1)" && fail 'Self-test accepted an empty Impact section'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Empty Impact failure omitted mandatory-reading guidance'
  sed 's/The current process cannot identify the required outcome from the existing pull request description without reconstructing the missing context./TODO: add a meaningful problem statement here before review./' "$tmp/body.md" > "$tmp/placeholder.md"
  invalid_output="$(bash "$0" --file "$tmp/placeholder.md" 2>&1)" && fail 'Self-test accepted placeholder Problem content'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Placeholder failure omitted mandatory-reading guidance'
  sed '/| \*\*Additive\*\* |/d' "$tmp/body.md" > "$tmp/bad.md"
  invalid_output="$(bash "$0" --file "$tmp/bad.md" 2>&1)" && fail 'Self-test accepted a missing severity row'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Missing severity failure omitted mandatory-reading guidance'
  printf 'No section headings\n' > "$tmp/no-headings.md"
  invalid_output="$(bash "$0" --file "$tmp/no-headings.md" 2>&1)" && fail 'Self-test accepted a body with no section headings'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Empty heading scan omitted mandatory-reading guidance'
  sed 's#</ul> |# |#' "$tmp/body.md" > "$tmp/bad-list.md"
  invalid_output="$(bash "$0" --file "$tmp/bad-list.md" 2>&1)" && fail 'Self-test accepted unbalanced HTML list markup'
  grep -Fq "$guidance" <<< "$invalid_output" || fail 'Malformed HTML failure omitted mandatory-reading guidance'
  printf 'PR body checker self-test passed (problem/impact sections, severity rows and HTML list nesting).\n'
  exit 0
fi
[[ -s "$BODY_FILE" ]] || { usage >&2; fail 'PR body is missing or empty'; }
top="$(grep '^## ' "$BODY_FILE" | tr -d '\r' || true)"
[[ "$top" == $'## Problem\n## Impact\n## Original task\n## Execution / implementation\n## Handoff' ]] || fail 'PR body must contain exactly Problem, Impact, Original task, Execution / implementation and Handoff in order'
validate_section(){
  local heading="$1" body compact
  body="$(awk -v wanted="$heading" '
    $0 == "## " wanted { found=1; next }
    /^## / { if (found) exit }
    found { print }
    END { if (!found) exit 2 }
  ' "$BODY_FILE")" || fail "Required section missing: $heading"
  compact="$(printf '%s' "$body" | tr -d '[:space:]')"
  (("${#compact}" >= 40)) || fail "$heading section is empty or too short; provide a concrete explanation (at least 40 non-whitespace characters)"
  if grep -Eiq '(^|[^[:alnum:]_])(TODO|TBD|TBA|PLACEHOLDER)([^[:alnum:]_]|$)' <<< "$body"; then
    fail "$heading section contains unresolved placeholder text"
  fi
}
validate_section "Problem"
validate_section "Impact"
task_table="$(sed -n '/^## Original task$/,/^## Execution \/ implementation$/p' "$BODY_FILE")"
severity_rows="$(grep -E '^\| \*\*(Substantial|Additive|Fixes)\*\* \|' <<< "$task_table" | sed -E 's/^\| \*\*([^*]+)\*\* \|.*/\1/' || true)"
[[ "$severity_rows" == $'Substantial\nAdditive\nFixes' ]] || fail 'Original task table must contain exactly Substantial, Additive and Fixes in order'
grep -Fqx '| Severity | Original tasks |' <<< "$task_table" || fail 'Original task table header missing'
if ! awk '
  { rest=$0; while (match(rest, /<\/?ul>/)) { tag=substr(rest,RSTART,RLENGTH); if (tag=="<ul>") depth++; else if (--depth < 0) invalid=1; rest=substr(rest,RSTART+RLENGTH) } }
  END { if (invalid || depth != 0) exit 1 }
' <<< "$task_table"; then fail 'Original task table contains unbalanced HTML unordered-list tags'; fi
printf 'PR body invariant passed: problem/impact sections, section order, severity table and HTML list nesting.\n'
