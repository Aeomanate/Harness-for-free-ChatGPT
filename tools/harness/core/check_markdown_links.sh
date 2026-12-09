#!/usr/bin/env bash
# Validate inline and reference-style local Markdown links/images.
set -Eeuo pipefail

usage() {
  cat <<'USAGE'
Usage: check_markdown_links.sh [MARKDOWN_FILE_OR_DIRECTORY ...]

With no paths, scans every .md file in the repository (excluding .git and node_modules).
Checks inline links/images and full, collapsed and shortcut reference links.
External URLs and fragment-only targets are skipped. Exit 1 for missing targets or
undefined full/collapsed reference labels.
USAGE
}

if [[ "${1:-}" == -h || "${1:-}" == --help ]]; then usage; exit 0; fi
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 2; }
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
if GIT_ROOT="$(git -C "$ROOT" rev-parse --show-toplevel 2>/dev/null)"; then
  ROOT="$(cd -- "$GIT_ROOT" && pwd -P)"
fi
if [[ "${1:-}" == "--self-test" ]]; then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  cat > "$tmp/fenced.md" <<'FENCED'
# Code sample
~~~text
[not a real link][https://example.invalid]
[not a real link](missing-file.md)
~~~
FENCED
  bash "$0" "$tmp/fenced.md" >/dev/null || fail 'Self-test treated a fenced code sample as Markdown links'
  cat > "$tmp/real.md" <<'REAL'
[real link](missing-file.md)
REAL
  if bash "$0" "$tmp/real.md" >/dev/null 2>&1; then fail 'Self-test ignored a real missing Markdown link'; fi
  printf 'Markdown link checker self-test passed (fenced code ignored; real links checked).\n'
  exit 0
fi

paths=()
while (($#)); do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --) shift; while (($#)); do paths+=("$1"); shift; done ;;
    -*) fail "unknown option: $1" ;;
    *) paths+=("$1"); shift ;;
  esac
done

files=()
add_markdown_tree() {
  local dir="$1"
  while IFS= read -r -d '' file; do files+=("$file"); done < <(
    find "$dir" -type d \( -name .git -o -name node_modules \) -prune -o \
      -type f -iname '*.md' -print0
  )
}
if (("${#paths[@]}" == 0)); then
  add_markdown_tree "$ROOT"
else
  for item in "${paths[@]}"; do
    if [[ "$item" == /* ]]; then path="$item"; else path="$ROOT/$item"; fi
    [[ -e "$path" ]] || fail "input not found: $item"
    if [[ -d "$path" ]]; then add_markdown_tree "$path"
    elif [[ -f "$path" && "$path" == *.[mM][dD] ]]; then files+=("$path")
    else fail "expected a Markdown file or directory: $item"; fi
  done
fi
(("${#files[@]}" > 0)) || fail 'no Markdown files found'

checked=0
missing=0
external=0
undefined=0
normalize_label() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//'
}
check_target() {
  local file="$1" line="$2" target="$3" resolved
  [[ -n "$target" ]] || return 0
  if [[ "$target" =~ ^[A-Za-z][A-Za-z0-9+.-]*: ]] || [[ "$target" == //* ]]; then
    ((external += 1)); return 0
  fi
  target="${target%%#*}"
  target="${target%%\?*}"
  [[ -n "$target" ]] || return 0
  ((checked += 1))
  if [[ "$target" == /* ]]; then resolved="$ROOT/${target#/}"
  else resolved="$(dirname -- "$file")/$target"; fi
  if [[ ! -e "$resolved" ]]; then
    printf 'MISSING %s:%s -> %s\n' "${file#"$ROOT"/}" "$line" "$target"
    ((missing += 1))
  fi
}

tmpdir="$(mktemp -d)"; trap 'rm -rf "$tmpdir"' EXIT
file_index=0
for file in "${files[@]}"; do
  filtered="$tmpdir/file-$file_index.md"; ((file_index += 1))
  awk '
    /^[[:space:]]*(```+|~~~+)/ {
      match($0, /(```+|~~~+)/); marker=substr($0, RSTART, RLENGTH)
      if (fence == "") fence=marker
      else if (substr(marker,1,1) == substr(fence,1,1) && length(marker) >= length(fence)) fence=""
      print ""; next
    }
    fence != "" { print ""; next }
    { print }
  ' "$file" > "$filtered"
  declare -A ref_targets=()
  declare -A ref_lines=()
  # Collect definitions first so references may precede their definitions.
  line_no=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    ((line_no += 1))
    if [[ "$line" =~ ^[[:space:]]{0,3}\[([^]]+)\]:[[:space:]]*(\<[^\>]+\>|[^[:space:]]+) ]]; then
      label="$(normalize_label "${BASH_REMATCH[1]}")"
      target="${BASH_REMATCH[2]}"
      target="${target#<}"; target="${target%>}"
      ref_targets["$label"]="$target"
      ref_lines["$label"]="$line_no"
    fi
  done < "$filtered"

  # Validate every definition, including unused definitions.
  for label in "${!ref_targets[@]}"; do
    check_target "$file" "${ref_lines[$label]}" "${ref_targets[$label]}"
  done

  # Inline links and images.
  while IFS=: read -r line match; do
    [[ -n "$match" ]] || continue
    target="${match#](}"; target="${target%)}"
    if [[ "$target" == \<* ]]; then target="${target#<}"; target="${target%%>*}"
    else target="${target%%[[:space:]]*}"; fi
    check_target "$file" "$line" "$target"
  done < <(grep -n -oE '\]\([^)]*\)' "$filtered" 2>/dev/null || true)

  # Full and collapsed reference links. Missing labels are errors.
  while IFS=: read -r line match; do
    [[ -n "$match" ]] || continue
    if [[ "$match" =~ ^\[([^][]+)\]\[([^][]*)\]$ ]]; then
      label="${BASH_REMATCH[2]}"
      [[ -n "$label" ]] || label="${BASH_REMATCH[1]}"
      label="$(normalize_label "$label")"
      if [[ ! -v "ref_targets[$label]" ]]; then
        printf 'UNDEFINED REF %s:%s -> %s\n' "${file#"$ROOT"/}" "$line" "$label"
        ((undefined += 1))
      fi
    fi
  done < <(grep -n -oE '\[[^][]+\]\[[^][]*\]' "$filtered" 2>/dev/null || true)
done

printf 'Scanned %d Markdown files: %d local targets, %d external targets skipped, %d missing, %d undefined references\n' \
  "${#files[@]}" "$checked" "$external" "$missing" "$undefined"
(( missing == 0 && undefined == 0 ))
