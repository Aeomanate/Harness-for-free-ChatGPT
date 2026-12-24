#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$PWD"
RANGE=""
HARNESS_DIR=".harness"
fail(){ printf '[generated-pin-pr] ERROR: %s\n' "$*" >&2; exit 2; }
log(){ printf '[generated-pin-pr] %s\n' "$*"; }
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || fail '--root requires a path'; ROOT="$2"; shift 2 ;;
    --range) (($# >= 2)) || fail '--range requires BASE..HEAD'; RANGE="$2"; shift 2 ;;
    --harness-dir) (($# >= 2)) || fail '--harness-dir requires a path'; HARNESS_DIR="$2"; shift 2 ;;
    *) fail "unknown argument: $1" ;;
  esac
done
[[ "$RANGE" == *..* ]] || fail 'range must be BASE..HEAD'
BASE="$(cut -d. -f1 <<< "$RANGE")"
HEAD="$(cut -d. -f3 <<< "$RANGE")"
[[ "$BASE" =~ ^[0-9a-f]{40}$ && "$HEAD" =~ ^[0-9a-f]{40}$ ]] || fail 'range must contain full commit SHAs'
[[ -n "$HARNESS_DIR" && "$HARNESS_DIR" != /* && "$HARNESS_DIR" != *..* ]] || fail 'unsafe Harness path'
commit_count="$(git -C "$ROOT" rev-list --count "$RANGE")"
[[ "$commit_count" == 1 ]] || fail 'generated pin PR must contain exactly one commit'
paths="$(git -C "$ROOT" diff --name-only "$RANGE")"
path_count="$(grep -c . <<< "$paths" || true)"
((path_count >= 2)) || fail 'generated pin PR must update the gitlink and stable caller reference'
gitlink_found=0
caller_count=0
while IFS= read -r path; do
  [[ -n "$path" ]] || continue
  if [[ "$path" == "$HARNESS_DIR" ]]; then
    raw="$(git -C "$ROOT" diff --raw "$RANGE" -- "$HARNESS_DIR")"
    grep -Eq '^:160000 160000 ' <<< "$raw" || fail 'Harness path is not a submodule gitlink update'
    gitlink_found=1
  elif [[ "$path" == .github/workflows/*.yml || "$path" == .github/workflows/*.yaml ]]; then
    diff="$(git -C "$ROOT" diff --unified=0 "$RANGE" -- "$path")"
    changed_lines="$(grep -E '^[+-]' <<< "$diff" | grep -Ev '^(---|\+\+\+)')"
    line_count="$(grep -c . <<< "$changed_lines" || true)"
    [[ "$line_count" == 2 ]] || fail "caller workflow contains unrelated edits: $path"
    old_line="$(sed -n '1p' <<< "$changed_lines")"
    new_line="$(sed -n '2p' <<< "$changed_lines")"
    grep -Eq '^-.*uses: Aeomanate/Harness-for-free-ChatGPT/\.github/workflows/consumer-ci\.yml@[^\s#]+' <<< "$old_line" || fail "caller did not replace exactly one Harness workflow ref: $path"
    grep -Eq '^\+.*uses: Aeomanate/Harness-for-free-ChatGPT/\.github/workflows/consumer-ci\.yml@stable([[:space:]]|$)' <<< "$new_line" || fail "caller does not select @stable: $path"
    caller_count=$((caller_count + 1))
  else
    fail "unexpected generated pin PR path: $path"
  fi
done <<< "$paths"
((gitlink_found == 1 && caller_count > 0)) || fail 'generated pin PR is missing its gitlink or stable caller update'
log "PASS: one generated commit changes only the Harness gitlink and $caller_count stable caller reference(s)"
