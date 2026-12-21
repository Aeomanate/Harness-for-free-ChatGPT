#!/usr/bin/env bash
set -Eeuo pipefail
SCRIPT=${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/apply_patch_bundle.sh}

ROOT=$(mktemp -d)
cleanup(){ rm -rf -- "$ROOT"; }
trap cleanup EXIT
# Missing dependencies must fail during preflight, before the bundle path is resolved.
PREFLIGHT_BIN="$ROOT/preflight-bin"
mkdir -p "$PREFLIGHT_BIN"
for tool in git sha256sum awk sort uniq unzip zipinfo find sed dirname basename mktemp cp mkdir rm; do
  [[ "$tool" == zipinfo ]] && continue
  tool_path="$(command -v "$tool")"
  ln -s "$tool_path" "$PREFLIGHT_BIN/$tool"
done
BASH_BIN="$(command -v bash)"
if PATH="$PREFLIGHT_BIN" "$BASH_BIN" "$SCRIPT" "$ROOT/missing-bundle" >"$ROOT/preflight.log" 2>&1; then
  echo 'expected missing dependency preflight failure'
  exit 1
fi
grep -Fq 'Required tool missing: zipinfo' "$ROOT/preflight.log" || { cat "$ROOT/preflight.log" >&2; exit 1; }
if grep -Fq 'Patch bundle not found' "$ROOT/preflight.log"; then
  echo 'bundle path was resolved before dependency preflight'
  cat "$ROOT/preflight.log" >&2
  exit 1
fi
printf 'PASS: missing dependency rejected before bundle path resolution\n'
REMOTE="$ROOT/remote.git"
WORK="$ROOT/work"
BUNDLE="$ROOT/bundle"
mkdir -p "$WORK" "$BUNDLE/patches/pr1" "$BUNDLE/patches/pr2"
git init --bare -q "$REMOTE"
git -C "$WORK" init -q -b main
git -C "$WORK" config user.name Tester
git -C "$WORK" config user.email tester@example.invalid
printf 'base\n' > "$WORK/shared.txt"
git -C "$WORK" add . && git -C "$WORK" commit -qm 'initial'
git -C "$WORK" remote add origin "$REMOTE"
# A split fetch/push remote could publish prepared commits to a different repository.
git -C "$WORK" remote set-url --push origin https://example.invalid/other.git
if (cd "$WORK" && bash "$SCRIPT" "$ROOT/missing-bundle") >"$ROOT/remote-url.log" 2>&1; then
  echo 'expected mismatched fetch/push URL rejection'
  exit 1
fi
grep -Fq "Fetch and push URLs for 'origin' must match exactly" "$ROOT/remote-url.log" || { cat "$ROOT/remote-url.log" >&2; exit 1; }
git -C "$WORK" remote set-url --delete --push origin https://example.invalid/other.git
printf 'PASS: mismatched fetch/push remote URLs rejected before bundle handling\\n'
git -C "$WORK" push -q -u origin main
git -C "$WORK" switch -qc pr1
git -C "$WORK" push -q -u origin pr1
git -C "$WORK" switch -qc pr2
git -C "$WORK" push -q -u origin pr2
ORIGINAL=$(git -C "$WORK" rev-parse HEAD)
FETCH_HEAD_PATH=$(git -C "$WORK" rev-parse --git-path FETCH_HEAD); printf "sentinel-fetch-head\n" > "$WORK/$FETCH_HEAD_PATH"; FETCH_HEAD_BEFORE=$(cat "$WORK/$FETCH_HEAD_PATH")

cat > "$BUNDLE/patches.conf" <<'CFG'
branch	pr1	patches/pr1/series.tsv
branch	pr2	patches/pr2/series.tsv
depends	pr2	pr1
CFG
cat > "$BUNDLE/patches/pr1/series.tsv" <<'SERIES'
pr1/add.patch	Add shared file
SERIES
cat > "$BUNDLE/patches/pr2/series.tsv" <<'SERIES'
pr2/update.patch	Update shared file
SERIES
# Generate a valid patch from a temporary git worktree instead of hardcoding blob ids.
TMP_PATCH="$ROOT/gen"
git -C "$WORK" worktree add -q "$TMP_PATCH" pr1
git -C "$TMP_PATCH" config user.name Tester
git -C "$TMP_PATCH" config user.email tester@example.invalid
printf 'base\nfrom-pr1\n' > "$TMP_PATCH/shared.txt"
git -C "$TMP_PATCH" add shared.txt && git -C "$TMP_PATCH" commit -qm gen1
git -C "$TMP_PATCH" format-patch -1 --stdout > "$BUNDLE/patches/pr1/add.patch"
PR1_CANDIDATE=$(git -C "$TMP_PATCH" rev-parse HEAD)
git -C "$WORK" worktree remove -f "$TMP_PATCH"
# The PR2 patch expects the PR1-added line, proving dependency integration.
git -C "$WORK" worktree add -q --detach "$TMP_PATCH" "$PR1_CANDIDATE"
git -C "$TMP_PATCH" config user.name Tester
git -C "$TMP_PATCH" config user.email tester@example.invalid
printf 'base\nfrom-pr1\nfrom-pr2\n' > "$TMP_PATCH/shared.txt"
git -C "$TMP_PATCH" add shared.txt && git -C "$TMP_PATCH" commit -qm gen2
git -C "$TMP_PATCH" format-patch -1 --stdout > "$BUNDLE/patches/pr2/update.patch"
git -C "$WORK" worktree remove -f "$TMP_PATCH"

(cd "$BUNDLE" && sha256sum patches.conf patches/pr1/series.tsv patches/pr2/series.tsv patches/pr1/add.patch patches/pr2/update.patch > MANIFEST.sha256)
# Reject path separators that could be reinterpreted on another platform.
printf 'not a patch\\n' > "$BUNDLE/patches/pr1/bad\\\\path.patch"
if (cd "$WORK" && bash "$SCRIPT" "$BUNDLE") >"$ROOT/backslash.log" 2>&1; then echo 'expected backslash path rejection'; exit 1; fi
rm "$BUNDLE/patches/pr1/bad\\\\path.patch"
printf 'PASS: unsafe backslash paths rejected\n'
if command -v mkfifo >/dev/null 2>&1; then
  mkfifo "$BUNDLE/patches/pr1/special.pipe"
  if (cd "$WORK" && bash "$SCRIPT" "$BUNDLE") >"$ROOT/special.log" 2>&1; then echo 'expected special-file rejection'; exit 1; fi
  rm "$BUNDLE/patches/pr1/special.pipe"
  printf 'PASS: special bundle files rejected\n'
else
  printf 'SKIP: mkfifo unavailable; special-file fixture not run\n'
fi
# Omitted payload files must be rejected before any branch is prepared.
cp "$BUNDLE/MANIFEST.sha256" "$ROOT/full.manifest"
sed '/patches\/pr2\/update.patch/d' "$BUNDLE/MANIFEST.sha256" > "$ROOT/partial.manifest"
cp "$ROOT/partial.manifest" "$BUNDLE/MANIFEST.sha256"
if (cd "$WORK" && bash "$SCRIPT" "$BUNDLE") >"$ROOT/manifest.log" 2>&1; then echo 'expected manifest coverage failure'; exit 1; fi
mv "$ROOT/full.manifest" "$BUNDLE/MANIFEST.sha256"
# Failure on PR2 must leave both remote refs, local refs and checkout untouched.
cp "$BUNDLE/patches/pr2/update.patch" "$ROOT/good.patch"
printf 'not a patch\n' > "$BUNDLE/patches/pr2/update.patch"
(cd "$BUNDLE" && sha256sum patches.conf patches/pr1/series.tsv patches/pr2/series.tsv patches/pr1/add.patch patches/pr2/update.patch > MANIFEST.sha256)
LOCAL_REFS_BEFORE=$(git -C "$WORK" show-ref --heads)
BAD_OUT=$(git -C "$WORK" ls-remote origin refs/heads/pr1 refs/heads/pr2)
BAD_PR1=$(git -C "$WORK" rev-parse refs/heads/pr1)
BAD_PR2=$(git -C "$WORK" rev-parse refs/heads/pr2)
if (cd "$WORK" && bash "$SCRIPT" "$BUNDLE") >"$ROOT/fail.log" 2>&1; then echo 'expected injected failure'; exit 1; fi
[[ "$BAD_OUT" == "$(git -C "$WORK" ls-remote origin refs/heads/pr1 refs/heads/pr2)" ]]
[[ "$BAD_PR1" == "$(git -C "$WORK" rev-parse refs/heads/pr1)" ]]
[[ "$BAD_PR2" == "$(git -C "$WORK" rev-parse refs/heads/pr2)" ]]
[[ "$ORIGINAL" == "$(git -C "$WORK" rev-parse HEAD)" ]]
[[ "$LOCAL_REFS_BEFORE" == "$(git -C "$WORK" show-ref --heads)" ]]
[[ "$FETCH_HEAD_BEFORE" == "$(cat "$WORK/$FETCH_HEAD_PATH")" ]]
[[ -z "$(git -C "$WORK" worktree list --porcelain | grep '^worktree ' | grep -v "^worktree $WORK$" || true)" ]]
# Retry with a valid patch, using a ZIP that contains normal directory entries.
mv "$ROOT/good.patch" "$BUNDLE/patches/pr2/update.patch"
(cd "$BUNDLE" && sha256sum patches.conf patches/pr1/series.tsv patches/pr2/series.tsv patches/pr1/add.patch patches/pr2/update.patch > MANIFEST.sha256)
(cd "$BUNDLE" && zip -qr "$ROOT/bundle.zip" .)
(cd "$WORK" && bash "$SCRIPT" "$ROOT/bundle.zip") > "$ROOT/pass.log" 2>&1
[[ "$LOCAL_REFS_BEFORE" == "$(git -C "$WORK" show-ref --heads)" ]]
[[ "$FETCH_HEAD_BEFORE" == "$(cat "$WORK/$FETCH_HEAD_PATH")" ]]
PR1=$(git -C "$WORK" ls-remote origin refs/heads/pr1 | awk '{print $1}')
PR2=$(git -C "$WORK" ls-remote origin refs/heads/pr2 | awk '{print $1}')
[[ -n "$PR1" && -n "$PR2" ]]
git -C "$WORK" fetch -q origin pr2
[[ "$(git -C "$WORK" show origin/pr2:shared.txt)" == $'base\nfrom-pr1\nfrom-pr2' ]]
git -C "$WORK" merge-base --is-ancestor "$PR1" origin/pr2
[[ "$ORIGINAL" == "$(git -C "$WORK" rev-parse HEAD)" ]]
[[ "$LOCAL_REFS_BEFORE" == "$(git -C "$WORK" show-ref --heads)" ]]
printf 'PASS: incomplete manifests rejected\n'
printf 'PASS: failed second branch left remote/local refs and checkout unchanged\n'
printf 'PASS: ZIP directory entries accepted; retry published stacked branches atomically\n'
printf 'PASS: PR2 contains prepared PR1 candidate and its own patch\n'
printf 'PASS: original checkout preserved\n'
