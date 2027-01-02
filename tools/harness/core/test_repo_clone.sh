#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "$0")/../../.." && pwd -P)"
command -v git >/dev/null 2>&1 || { echo "ERROR: git is required" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "ERROR: jq is required" >&2; exit 1; }
command -v tar >/dev/null 2>&1 || { echo "ERROR: tar is required" >&2; exit 1; }
command -v sha256sum >/dev/null 2>&1 || { echo "ERROR: sha256sum is required" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf -- "$TMP"' EXIT
SOURCE="$TMP/source"
mkdir -p "$SOURCE/tools/harness/core"
cp "$ROOT/tools/harness/core/build_snapshot.sh" "$SOURCE/tools/harness/core/build_snapshot.sh"
chmod +x "$SOURCE/tools/harness/core/build_snapshot.sh"
git -C "$SOURCE" init -q -b main
git -C "$SOURCE" config user.name "Repo clone fixture"
git -C "$SOURCE" config user.email "repo-clone@example.invalid"
git -C "$SOURCE" remote add origin https://github.com/fixture/repo.git
printf 'base\n' > "$SOURCE/README.md"
git -C "$SOURCE" add .
git -C "$SOURCE" commit -q -m "base history"
git -C "$SOURCE" tag v1
git -C "$SOURCE" switch -q -c history
printf 'history branch\n' > "$SOURCE/history.txt"
git -C "$SOURCE" add history.txt
git -C "$SOURCE" commit -q -m "history branch commit"
git -C "$SOURCE" switch -q main
printf 'main branch\n' > "$SOURCE/main.txt"
git -C "$SOURCE" add main.txt
git -C "$SOURCE" commit -q -m "main branch commit"

HEAD="$(git -C "$SOURCE" rev-parse HEAD)"
TREE="$(git -C "$SOURCE" rev-parse 'HEAD^{tree}')"
export GITHUB_REPOSITORY="fixture/repo"
export GITHUB_REF_NAME="main"
export HARNESS_WORKSPACE_ROOT="$SOURCE"

mkdir "$SOURCE/snapshot"
ln -s "$TMP/unused" "$SOURCE/snapshot/repo-clone.tar.gz"
bash "$SOURCE/tools/harness/core/build_snapshot.sh"
[[ -L "$SOURCE/snapshot/repo-clone.tar.gz" ]] || { echo "ERROR: default snapshot unexpectedly touched the repo-clone output" >&2; exit 1; }
rm "$SOURCE/snapshot/repo-clone.tar.gz"
[[ -f "$SOURCE/snapshot/source.tar.gz" && -f "$SOURCE/snapshot/snapshot.json" ]] || { echo "ERROR: default source snapshot missing" >&2; exit 1; }
[[ ! -e "$SOURCE/snapshot/repo-clone.tar.gz" ]] || { echo "ERROR: default request unexpectedly built a full clone" >&2; exit 1; }
SNAPSHOT_ARCHIVE_SHA="$(sha256sum "$SOURCE/snapshot/source.tar.gz" | awk '{print $1}')"
SNAPSHOT_MANIFEST_SHA="$(sha256sum "$SOURCE/snapshot/snapshot.json" | awk '{print $1}')"

bash "$SOURCE/tools/harness/core/build_snapshot.sh" --repo-clone
[[ "$(sha256sum "$SOURCE/snapshot/source.tar.gz" | awk '{print $1}')" == "$SNAPSHOT_ARCHIVE_SHA" ]] || { echo "ERROR: source snapshot archive changed" >&2; exit 1; }
[[ "$(sha256sum "$SOURCE/snapshot/snapshot.json" | awk '{print $1}')" == "$SNAPSHOT_MANIFEST_SHA" ]] || { echo "ERROR: source snapshot manifest changed" >&2; exit 1; }
ARCHIVE_SHA="$(sha256sum "$SOURCE/snapshot/repo-clone.tar.gz" | awk '{print $1}')"
ARCHIVE_BYTES="$(wc -c < "$SOURCE/snapshot/repo-clone.tar.gz" | tr -d ' ')"
jq -e --arg head "$HEAD" --arg tree "$TREE" --arg archive_sha "$ARCHIVE_SHA" --argjson archive_bytes "$ARCHIVE_BYTES" '.commit == $head and .tree == $tree and .archive == "repo-clone.tar.gz" and .archive_sha256 == $archive_sha and .archive_bytes == $archive_bytes and (.refs | length >= 3)' "$SOURCE/snapshot/repo-clone.json" >/dev/null
mkdir "$TMP/extracted"
tar -xzf "$SOURCE/snapshot/repo-clone.tar.gz" -C "$TMP/extracted"
CLONE="$TMP/extracted/repository"
[[ -d "$CLONE/.git" ]] || { echo "ERROR: extracted archive has no .git directory" >&2; exit 1; }
[[ "$(git -C "$CLONE" rev-parse HEAD)" == "$HEAD" ]] || { echo "ERROR: extracted clone HEAD mismatch" >&2; exit 1; }
[[ "$(git -C "$CLONE" rev-parse 'HEAD^{tree}')" == "$TREE" ]] || { echo "ERROR: extracted clone tree mismatch" >&2; exit 1; }
git -C "$CLONE" show-ref --verify --quiet refs/heads/main
git -C "$CLONE" show-ref --verify --quiet refs/heads/history
git -C "$CLONE" show-ref --verify --quiet refs/tags/v1
[[ "$(git -C "$CLONE" rev-list --all --count)" == 3 ]] || { echo "ERROR: full commit history was not preserved" >&2; exit 1; }
git -C "$CLONE" fsck --full --no-reflogs --connectivity-only >/dev/null
[[ -z "$(git -C "$CLONE" config --local --no-includes --get-regexp '^(http\..*extraheader|credential\.|includeIf\.)' || true)" ]] || { echo "ERROR: archive contains credential configuration" >&2; exit 1; }
if tar -tzf "$SOURCE/snapshot/source.tar.gz" | grep -Eq '(^|/)\.git(/|$)'; then
  echo "ERROR: source snapshot unexpectedly contains Git metadata" >&2
  exit 1
fi
printf 'PASS: source snapshot remains lightweight; explicit repo-clone archive preserves working tree, history and refs\n'

git -C "$SOURCE" config --local http.https://github.com/.extraheader "AUTHORIZATION: basic fixture"
if output="$(bash "$SOURCE/tools/harness/core/build_snapshot.sh" --repo-clone 2>&1)"; then
  echo "ERROR: credential-bearing checkout was accepted" >&2
  exit 1
fi
grep -Fq 'credential-bearing Git configuration' <<< "$output" || { printf '%s\n' "$output" >&2; echo "ERROR: credential rejection was not actionable" >&2; exit 1; }
git -C "$SOURCE" config --local --unset-all http.https://github.com/.extraheader
printf 'PASS: credential-bearing checkout is rejected before archive creation\n'
