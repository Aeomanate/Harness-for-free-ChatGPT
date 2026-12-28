#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT="$(cd -- "$SCRIPT_DIR/../../.." && pwd -P)"
SELF_TEST=0
while (($#)); do
  case "$1" in
    --root) (($# >= 2)) || { printf 'ERROR: --root requires a path\n' >&2; exit 2; }; ROOT="$2"; shift 2 ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) printf 'Usage: check_english_only.sh [--root REPO] [--self-test]\n'; exit 0 ;;
    *) printf 'ERROR: unknown option: %s\n' "$1" >&2; exit 2 ;;
  esac
done
fail(){ printf 'ERROR: %s\n' "$*" >&2; exit 1; }
# Reject non-Latin writing systems in tracked text. Latin-script English prose
# still requires human review; technical identifiers remain valid; non-Latin proper names must be transliterated.
PATTERN='(*UTF)[\p{sc=Cyrillic}\p{sc=Greek}\p{sc=Arabic}\p{sc=Hebrew}\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}\p{sc=Hangul}\p{sc=Devanagari}\p{sc=Bengali}\p{sc=Gurmukhi}\p{sc=Gujarati}\p{sc=Oriya}\p{sc=Tamil}\p{sc=Telugu}\p{sc=Kannada}\p{sc=Malayalam}\p{sc=Sinhala}\p{sc=Thai}\p{sc=Lao}\p{sc=Tibetan}\p{sc=Myanmar}\p{sc=Georgian}\p{sc=Armenian}\p{sc=Ethiopic}\p{sc=Khmer}\p{sc=Syriac}\p{sc=Thaana}]'
scan(){
  local root="$1" output="$2" file
  : > "$output"
  while IFS= read -r -d '' file; do
    if grep -nIP "$PATTERN" "$file" > "$output.part" 2>/dev/null; then
      while IFS= read -r hit; do printf '%s:%s\n' "${file#"$root"/}" "$hit" >> "$output"; done < "$output.part"
    fi
  done < <(find "$root" -type d \( -name .git -o -name .hg -o -name .svn -o -name node_modules -o -name vendor -o -name build -o -name dist -o -name .venv -o -name venv \) -prune -o -type f -print0)
  rm -f "$output.part"
}
if ((SELF_TEST)); then
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$tmp/positive" "$tmp/negative"
  accent="$(printf '\303\251')"
  middle_dot="$(printf '\302\267')"
  em_dash="$(printf '\342\200\224')"
  printf 'English prose with caf%s, middle dot %s and em dash %s valid.\n' "$accent" "$middle_dot" "$em_dash" > "$tmp/positive/valid.md"
  positive_text="$(cat "$tmp/positive/valid.md")"
  [[ "$positive_text" == *"$accent"* && "$positive_text" == *"$middle_dot"* && "$positive_text" == *"$em_dash"* ]] || fail 'Self-test fixture did not contain the intended Unicode characters'
  printf 'Non-English script: %b\n' '\xD0\x90' > "$tmp/negative/cyrillic.md"
  printf 'Non-English script: %b\n' '\xE4\xB8\xAD' > "$tmp/negative/han.md"
  printf 'Non-English script: %b\n' '\xCE\xA9' > "$tmp/negative/greek.md"
  scan "$tmp/positive" "$tmp/positive-hits"
  [[ ! -s "$tmp/positive-hits" ]] || fail 'Self-test rejected valid Latin-script text'
  scan "$tmp/negative" "$tmp/negative-hits"
  [[ "$(wc -l < "$tmp/negative-hits" | tr -d ' ')" == 3 ]] || fail 'Self-test failed to reject non-Latin scripts'
  printf 'English-only script gate self-test passed (Latin text accepted; Cyrillic, Greek and Han rejected).\n'
  exit 0
fi
ROOT="$(cd -- "$ROOT" && pwd -P)"
[[ -d "$ROOT" ]] || fail "Missing repository root: $ROOT"
tmp="$(mktemp)"; trap 'rm -f "$tmp"' EXIT
scan "$ROOT" "$tmp"
if [[ -s "$tmp" ]]; then
  cat "$tmp" >&2
  fail 'Non-Latin text remains; translate or transliterate prose and preserve source links/identifiers'
fi
printf 'Non-Latin script scan passed. English-language prose still requires editorial review.\n'
