#!/usr/bin/env python3
"""Fast, metadata-only audit of every Git object available in a local clone."""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path
from typing import Iterator


GENERIC_RE = re.compile(
    r"(?<![A-Za-z0-9_])NDA(?![A-Za-z0-9_])|confidential|proprietary|trade[ -]secret",
    re.IGNORECASE,
)
SECRET_RE = re.compile(
    r"-----BEGIN ([A-Z0-9 ]+ )?PRIVATE KEY-----|AKIA[0-9A-Z]{16}|"
    r"gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|"
    r"xox[baprs]-[A-Za-z0-9-]{10,}",
    re.IGNORECASE,
)
LFS_POINTER_RE = re.compile(rb"(?m)^oid sha256:([0-9a-f]{64})$")


def fail(message: str, code: int = 2) -> "NoReturn":
    print(f"ERROR: {message}", file=sys.stderr)
    raise SystemExit(code)


def git(root: Path, *args: str, text: bool = True) -> str | bytes:
    result = subprocess.run(
        ["git", "-C", str(root), *args],
        check=False,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=text,
    )
    if result.returncode:
        fail(f"Git command failed: git {' '.join(args[:2])}")
    return result.stdout


def locate_root() -> Path:
    env_root = os.environ.get("HARNESS_WORKSPACE_ROOT")
    if env_root:
        return Path(env_root).resolve()
    script_dir = Path(__file__).resolve().parent
    return Path(str(git(script_dir, "rev-parse", "--show-toplevel")).strip()).resolve()


def detect_format(data: bytes) -> tuple[str, bool]:
    signatures = (
        (b"%PDF-", "application/pdf"),
        (b"PK\x03\x04", "application/zip"),
        (b"PK\x05\x06", "application/zip"),
        (b"\x89PNG\r\n\x1a\n", "image/png"),
        (b"\xff\xd8\xff", "image/jpeg"),
        (b"GIF87a", "image/gif"),
        (b"GIF89a", "image/gif"),
        (b"II*\x00", "image/tiff"),
        (b"MM\x00*", "image/tiff"),
        (b"\x1f\x8b", "application/gzip"),
        (b"7z\xbc\xaf\x27\x1c", "application/x-7z-compressed"),
        (b"Rar!\x1a\x07", "application/vnd.rar"),
        (b"SQLite format 3\x00", "application/vnd.sqlite3"),
        (b"\x7fELF", "application/x-elf"),
        (b"MZ", "application/x-dosexec"),
    )
    for signature, mime in signatures:
        if data.startswith(signature):
            return mime, True
    if b"\x00" in data:
        return "application/octet-stream", True
    try:
        decoded = data.decode("utf-8")
    except UnicodeDecodeError:
        return "application/octet-stream", True
    if any(ord(ch) < 32 and ch not in "\n\r\t\f\b" for ch in decoded):
        return "application/octet-stream", True
    return "text/plain", False


def load_patterns(args: argparse.Namespace) -> tuple[list[tuple[int, re.Pattern[str]]], str | None, int]:
    if args.denylist and args.denylist_env:
        fail("Use either --denylist or --denylist-env")
    raw = b""
    if args.denylist:
        path = Path(args.denylist).expanduser()
        if not path.is_file() or not os.access(path, os.R_OK):
            fail("Denylist is missing or unreadable")
        raw = path.read_bytes()
    elif args.denylist_env:
        if not re.fullmatch(r"[A-Z_][A-Z0-9_]*", args.denylist_env):
            fail("Invalid denylist environment variable name")
        raw = os.environ.get(args.denylist_env, "").encode("utf-8")
    entries: list[tuple[int, re.Pattern[str]]] = []
    for line in raw.decode("utf-8").splitlines():
        pattern = line.strip()
        if not pattern or pattern.startswith("#"):
            continue
        try:
            entries.append((len(entries) + 1, re.compile(pattern, re.IGNORECASE)))
        except re.error:
            fail(f"Invalid denylist regular expression at entry {len(entries) + 1}")
    if args.require_denylist and not entries:
        fail("NDA-specific audit requires a configured non-empty denylist")
    digest = hashlib.sha256(raw).hexdigest() if entries else None
    return entries, digest, len(entries)


def object_stream(root: Path) -> Iterator[tuple[str, str, int, bytes]]:
    proc = subprocess.Popen(
        ["git", "-C", str(root), "cat-file", "--batch-all-objects", "--batch"],
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
    )
    assert proc.stdout is not None
    try:
        while True:
            header = proc.stdout.readline()
            if not header:
                break
            fields = header.rstrip(b"\n").split()
            if len(fields) != 3:
                fail("Git object stream returned an invalid header")
            object_id = fields[0].decode("ascii")
            object_type = fields[1].decode("ascii")
            object_size = int(fields[2])
            data = proc.stdout.read(object_size)
            if len(data) != object_size:
                fail("Git object stream ended before the declared object size")
            if proc.stdout.read(1) != b"\n":
                fail("Git object stream is missing its object delimiter")
            yield object_id, object_type, object_size, data
    finally:
        proc.stdout.close()
    if proc.wait():
        fail("Git object batch reader failed")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", required=True)
    parser.add_argument("--denylist")
    parser.add_argument("--denylist-env")
    parser.add_argument("--require-denylist", action="store_true")
    parser.add_argument("--fetch-lfs", action="store_true")
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args()

    root = locate_root()
    if not git(root, "rev-parse", "--is-inside-work-tree").strip() == "true":
        fail("Workspace is not a Git repository")

    patterns, denylist_hash, denylist_count = load_patterns(args)
    if args.fetch_lfs:
        version = subprocess.run(
            ["git", "-C", str(root), "lfs", "version"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        if version.returncode:
            fail("Git LFS is unavailable; cannot fetch all historical LFS objects")
        fetched = subprocess.run(
            ["git", "-C", str(root), "lfs", "fetch", "--all", "origin"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            check=False,
        )
        if fetched.returncode:
            fail("Git LFS fetch failed; history audit cannot claim complete LFS coverage")

    output = Path(args.output)
    if output.is_absolute() or any(part in ("", ".", "..") for part in output.parts) or "\\" in args.output or "\n" in args.output or "\r" in args.output:
        fail("Report output must be a safe repository-relative path")
    output_path = root / output
    output_dir = output_path.parent
    output_dir.mkdir(parents=True, exist_ok=True)
    resolved_root = root.resolve()
    resolved_dir = output_dir.resolve()
    if resolved_dir != resolved_root and resolved_root not in resolved_dir.parents:
        fail("Report output escapes workspace")
    if output_path.is_symlink():
        fail("Report output must not be a symlink")

    refs = str(git(root, "for-each-ref", "--format=%(refname)")).splitlines()
    reachable = str(git(root, "rev-list", "--objects", "--all")).splitlines()
    commit_count = int(str(git(root, "rev-list", "--all", "--count")).strip() or "0")
    branch = str(git(root, "branch", "--show-current")).strip() or "(detached)"
    head = str(git(root, "rev-parse", "HEAD")).strip()

    lfs_dir_text = str(git(root, "rev-parse", "--git-path", "lfs/objects")).strip()
    lfs_dir = Path(lfs_dir_text)
    if not lfs_dir.is_absolute():
        lfs_dir = root / lfs_dir
    lfs_dir = lfs_dir.resolve()

    findings: list[dict[str, object]] = []
    generic_count = 0
    binary_count = 0
    secret_count = 0
    custom_count = 0
    scanned_count = 0
    lfs_pointer_count = 0
    lfs_scanned_count = 0
    lfs_missing_count = 0
    scanned_lfs_hashes: set[str] = set()

    def scan_payload(object_id: str, object_type: str, object_size: int, data: bytes) -> None:
        nonlocal generic_count, binary_count, secret_count, custom_count
        categories: list[str] = []
        mime_type: str | None = None
        if object_type in ("blob", "lfs", "lfs-orphan"):
            mime_type, is_binary = detect_format(data)
            if is_binary:
                categories.append("binary-review-required")
                binary_count += 1
        searchable = data.decode("utf-8", errors="ignore")
        if GENERIC_RE.search(searchable):
            categories.append("generic-confidentiality-marker")
            generic_count += 1
        if SECRET_RE.search(searchable):
            categories.append("credential-pattern")
            secret_count += 1
        for index, pattern in patterns:
            if pattern.search(searchable):
                categories.append(f"custom-pattern-{index}")
                custom_count += 1
        if categories:
            finding: dict[str, object] = {
                "object_id": object_id,
                "object_type": object_type,
                "object_size": object_size,
                "categories": categories,
            }
            if mime_type:
                finding["detected_format"] = mime_type
            findings.append(finding)

    for object_id, object_type, object_size, data in object_stream(root):
        scanned_count += 1
        scan_payload(object_id, object_type, object_size, data)
        if object_type == "blob" and data.startswith(b"version https://git-lfs.github.com/spec/v1"):
            lfs_pointer_count += 1
            match = LFS_POINTER_RE.search(data)
            if not match:
                lfs_missing_count += 1
                continue
            lfs_hash = match.group(1).decode("ascii")
            if lfs_hash in scanned_lfs_hashes:
                continue
            lfs_object = lfs_dir / lfs_hash[:2] / lfs_hash[2:4] / lfs_hash
            if not lfs_object.is_file():
                lfs_missing_count += 1
                continue
            lfs_data = lfs_object.read_bytes()
            scanned_lfs_hashes.add(lfs_hash)
            lfs_scanned_count += 1
            scan_payload(f"lfs:{lfs_hash}", "lfs", len(lfs_data), lfs_data)

    lfs_orphan_count = 0
    if lfs_dir.is_dir():
        for candidate in lfs_dir.rglob("*"):
            if not candidate.is_file() or not re.fullmatch(r"[0-9a-f]{64}", candidate.name):
                continue
            if candidate.name in scanned_lfs_hashes:
                continue
            data = candidate.read_bytes()
            scanned_lfs_hashes.add(candidate.name)
            lfs_orphan_count += 1
            scan_payload(f"lfs:{candidate.name}", "lfs-orphan", len(data), data)

    if lfs_pointer_count == 0 and lfs_orphan_count == 0:
        lfs_status = "no-pointers-or-local-objects"
    elif lfs_missing_count:
        lfs_status = "objects-missing"
    elif lfs_orphan_count:
        lfs_status = "all-pointer-objects-scanned-with-local-orphans"
    else:
        lfs_status = "all-pointer-objects-scanned"

    complete = scanned_count > 0 and lfs_missing_count == 0 and binary_count == 0
    nda_coverage = "custom-denylist-configured" if patterns else "generic-markers-only"
    report = {
        "schema_version": 1,
        "generated_at": datetime.now(timezone.utc).isoformat(timespec="seconds"),
        "repository": {"name": root.name, "branch": branch, "head": head},
        "coverage": {
            "object_database": "all objects present in this clone, including unreachable objects",
            "all_object_count": scanned_count,
            "scanned_object_count": scanned_count,
            "reachable_object_count": len(reachable),
            "commit_count": commit_count,
            "ref_count": len(refs),
            "refs": refs,
            "lfs": {
                "status": lfs_status,
                "pointer_count": lfs_pointer_count,
                "scanned_count": lfs_scanned_count,
                "missing_count": lfs_missing_count,
                "local_orphan_count": lfs_orphan_count,
            },
            "nda_specific_coverage": nda_coverage,
            "denylist_sha256": denylist_hash,
            "denylist_pattern_count": denylist_count,
        },
        "summary": {
            "complete": complete,
            "generic_marker_objects": generic_count,
            "binary_review_required_objects": binary_count,
            "credential_pattern_objects": secret_count,
            "custom_pattern_objects": custom_count,
        },
        "findings": findings,
    }

    fd, temp_name = tempfile.mkstemp(prefix=".history-audit-", suffix=".json", dir=resolved_dir)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as stream:
            json.dump(report, stream, ensure_ascii=False, indent=2)
            stream.write("\n")
        os.replace(temp_name, output_path)
    finally:
        if os.path.exists(temp_name):
            os.unlink(temp_name)

    print(
        "[history-audit] "
        f"report={args.output} objects={scanned_count} refs={len(refs)} commits={commit_count} "
        f"generic-markers={generic_count} binary-review={binary_count} "
        f"credential-patterns={secret_count} custom-patterns={custom_count} "
        f"lfs={lfs_status} nda-coverage={nda_coverage} complete={str(complete).lower()}"
    )
    if args.strict and (secret_count or custom_count or not complete):
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
