#!/usr/bin/env python3
"""Audit NDA-sensitive terms only in historical cover-letter Git blobs."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import zipfile
import io
from datetime import datetime, timezone
from pathlib import Path

COVER_LETTER_PATH = re.compile(r"(?:^|/)(?:cover[ _-]?letters?|coverletters?)(?:/|$)|cover[ _-]?letters?\\.(?:md|txt|docx?|pdf)$", re.I)
DEFAULT_PATTERNS = [
    re.compile(r"\\bLogi(?:tech)?\\b", re.I),
    re.compile(r"Options\\+", re.I),
    re.compile(r"github(?:\\.com)?", re.I),
]
LFS_POINTER = re.compile(rb"(?m)^oid sha256:([0-9a-f]{64})$")


def git(root: Path, *args: str, raw: bool = False):
    result = subprocess.run(["git", "-C", str(root), *args], stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, check=False)
    if result.returncode:
        raise RuntimeError("Git history query failed: " + " ".join(args[:2]))
    return result.stdout if raw else result.stdout.decode("utf-8", "replace")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True)
    parser.add_argument("--patterns-env", default="COVER_LETTER_NDA_PATTERNS")
    args = parser.parse_args()
    root = Path(os.environ.get("HARNESS_WORKSPACE_ROOT") or git(Path(__file__).resolve().parent, "rev-parse", "--show-toplevel").strip()).resolve()
    output = Path(args.output)
    if output.is_absolute() or any(p in ("", ".", "..") for p in output.parts):
        raise RuntimeError("Unsafe report path")
    destination = root / output
    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.is_symlink():
        raise RuntimeError("Report path cannot be a symlink")

    historical_paths = git(root, "log", "--all", "--format=", "--name-only", "-z", raw=True).decode("utf-8", "surrogateescape").split("\0")
    candidates = sorted({p for p in historical_paths if p and COVER_LETTER_PATH.search(p)})
    blob_paths: dict[str, set[str]] = {}
    for path in candidates:
        for line in git(root, "rev-list", "--objects", "--all", "--", path).splitlines():
            fields = line.split(" ", 1)
            if fields:
                blob_paths.setdefault(fields[0], set()).add(path)

    raw_patterns = os.environ.get(args.patterns_env, "")
    patterns = list(DEFAULT_PATTERNS)
    try:
        patterns.extend(re.compile(line.strip(), re.I) for line in raw_patterns.splitlines()
                        if line.strip() and not line.lstrip().startswith("#"))
    except re.error as error:
        raise RuntimeError("Invalid additional cover-letter NDA pattern") from error
    pattern_digest = hashlib.sha256(("built-in-logi-options-github-v1\\n" + raw_patterns).encode()).hexdigest()

    lfs_root = Path(git(root, "rev-parse", "--git-path", "lfs/objects").strip())
    if not lfs_root.is_absolute():
        lfs_root = root / lfs_root
    findings = []
    scanned = []
    missing_lfs = []
    for blob_id, paths in sorted(blob_paths.items()):
        kind = git(root, "cat-file", "-t", blob_id).strip()
        if kind != "blob":
            continue
        payload = git(root, "cat-file", "blob", blob_id, raw=True)
        if payload.startswith(b"version https://git-lfs.github.com/spec/v1"):
            match = LFS_POINTER.search(payload)
            if not match:
                missing_lfs.append({"blob": blob_id, "paths": sorted(paths), "reason": "invalid-lfs-pointer"})
                continue
            digest = match.group(1).decode()
            lfs_file = lfs_root / digest[:2] / digest[2:4] / digest
            if not lfs_file.is_file():
                missing_lfs.append({"blob": blob_id, "paths": sorted(paths), "lfs_sha256": digest, "reason": "lfs-content-unavailable"})
                continue
            payload = lfs_file.read_bytes()
        scanned.append({"blob": blob_id, "paths": sorted(paths), "size": len(payload)})
        text = ""
        if payload.startswith(b"%PDF-"):
            extractor = subprocess.run(["pdftotext", "-", "-"], input=payload, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=False)
            if extractor.returncode:
                missing_lfs.append({"blob": blob_id, "paths": sorted(paths), "reason": "pdf-text-extraction-unavailable"})
                continue
            text = extractor.stdout.decode("utf-8", "ignore")
        elif payload.startswith(b"PK\\x03\\x04"):
            try:
                with zipfile.ZipFile(io.BytesIO(payload)) as archive:
                    xml_parts = [archive.read(name).decode("utf-8", "ignore") for name in archive.namelist()
                                 if name.startswith("word/") and name.endswith(".xml")]
                text = " ".join(re.sub(r"<[^>]+>", " ", part) for part in xml_parts)
            except (zipfile.BadZipFile, KeyError, OSError):
                missing_lfs.append({"blob": blob_id, "paths": sorted(paths), "reason": "docx-text-extraction-failed"})
                continue
        else:
            try:
                text = payload.decode("utf-8")
                if "\\x00" in text:
                    raise UnicodeDecodeError("utf-8", payload, 0, 1, "binary")
            except UnicodeDecodeError:
                missing_lfs.append({"blob": blob_id, "paths": sorted(paths), "reason": "unsupported-binary-cover-letter"})
                continue
        hits = [i + 1 for i, pattern in enumerate(patterns) if pattern.search(text)]
        if hits:
            findings.append({"blob": blob_id, "paths": sorted(paths), "pattern_ids": hits, "size": len(payload)})

    report = {
        "schema_version": 1,
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "repository": {"name": root.name, "head": git(root, "rev-parse", "HEAD").strip()},
        "scope": "historical cover-letter file blobs only",
        "pattern_set": {"sha256": pattern_digest, "count": len(patterns), "source": "configured environment" if raw_patterns else "built-in terms"},
        "coverage": {"candidate_paths": candidates, "scanned_blob_count": len(scanned), "unavailable_lfs": missing_lfs},
        "summary": {"complete": not missing_lfs, "candidate_path_count": len(candidates), "finding_count": len(findings)},
        "scanned": scanned,
        "findings": findings,
    }
    destination.write_text(json.dumps(report, indent=2) + "\n", encoding="utf-8")
    print(f"[cover-letter-audit] candidates={len(candidates)} blobs={len(scanned)} findings={len(findings)} unavailable-lfs={len(missing_lfs)}")
    return 1 if findings or missing_lfs else 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except RuntimeError as error:
        print(f"ERROR: {error}", file=sys.stderr)
        raise SystemExit(2)
