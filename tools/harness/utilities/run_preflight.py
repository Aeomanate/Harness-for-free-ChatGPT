#!/usr/bin/env python3
"""Emit current-turn repository instructions and task inputs, then create fresh receipts."""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import tempfile
import uuid
from pathlib import Path

LINK = re.compile(r"\]\(([^)]+)\)")
REQUIRED_ROOT_FILES = {"README.md", "AGENTS.md"}
AGENT_NAMES = {
    "AGENTS.md", "CLAUDE.md", "GEMINI.md", "copilot-instructions.md",
    ".cursorrules", ".windsurfrules", ".aider.conf.yml",
}
SKIP_DIRS = {".git", ".harness", "node_modules", ".venv", "venv", "build", "dist", "snapshot"}


def fail(message: str) -> "NoReturn":
    print(f"[preflight] ERROR: {message}", file=sys.stderr)
    raise SystemExit(2)


def git(root: Path, *args: str) -> str:
    result = subprocess.run(
        ["git", "-C", str(root), *args], text=True, capture_output=True
    )
    if result.returncode == 0:
        return result.stdout.strip()

    manifest_path = root / "_snapshot_manifest.json"
    if not manifest_path.is_file() or manifest_path.is_symlink():
        fail(
            f"Git command failed in {root}: git {' '.join(args)}; "
            "no installed snapshot manifest is available"
        )
    try:
        snapshot = json.loads(manifest_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError):
        fail(f"installed snapshot manifest is unreadable: {manifest_path}")
    commit = snapshot.get("commit")
    tree = snapshot.get("tree")
    repository = snapshot.get("repository")
    ref = snapshot.get("ref") or snapshot.get("requested_ref") or "(snapshot)"
    if not isinstance(repository, str) or "/" not in repository:
        fail(f"installed snapshot manifest has no valid repository: {manifest_path}")
    if not isinstance(commit, str) or not re.fullmatch(r"[0-9a-f]{40}", commit):
        fail(f"installed snapshot manifest has no valid commit: {manifest_path}")
    if not isinstance(tree, str) or not re.fullmatch(r"[0-9a-f]{40}", tree):
        fail(f"installed snapshot manifest has no valid tree: {manifest_path}")
    if not isinstance(ref, str) or not ref:
        fail(f"installed snapshot manifest has no valid ref: {manifest_path}")
    if args == ("rev-parse", "--show-toplevel"):
        return str(root)
    if args == ("rev-parse", "HEAD"):
        return commit
    if args == ("branch", "--show-current"):
        return ref
    fail(f"Git metadata is unavailable in snapshot mode for: git {' '.join(args)}")


def safe_file(root: Path, relative: str) -> Path:
    parts = Path(relative).parts
    if (
        not relative
        or Path(relative).is_absolute()
        or "\\" in relative
        or any(part in ("", ".", "..") for part in parts)
    ):
        fail(f"unsafe repository source path: {relative}")
    candidate = root / relative
    if candidate.is_symlink() or not candidate.exists():
        fail(f"required source missing or symlinked: {root.name}/{relative}")
    resolved = candidate.resolve()
    if root not in resolved.parents or not resolved.is_file():
        fail(f"source escapes repository or is not a file: {root.name}/{relative}")
    return resolved


def linked_sources(index: Path, root: Path) -> list[str]:
    result = []
    for raw in LINK.findall(index.read_text(encoding="utf-8")):
        target = raw.strip().split("#", 1)[0]
        if not target or target.startswith(("https://", "http://", "mailto:")):
            continue
        if Path(target).is_absolute() or "\\" in target:
            fail(f"unsafe mandatory-index link in {index}: {target}")
        resolved = (index.parent / target).resolve()
        if root not in resolved.parents:
            fail(f"mandatory-index link escapes repository: {index} -> {target}")
        result.append(resolved.relative_to(root).as_posix())
    return result


def mandatory_section(index: Path) -> list[str]:
    lines = index.read_text(encoding="utf-8").splitlines()
    start = next(
        (
            i for i, line in enumerate(lines)
            if line.startswith("## ")
            and "mandatory" in line.lower()
            and ("read" in line.lower() or "load" in line.lower())
        ),
        None,
    )
    if start is None:
        fail(f"mandatory reading section missing: {index}")
    end = next(
        (i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")),
        len(lines),
    )
    return linked_sources_from_text("\n".join(lines[start:end]), index, index.parent)


def linked_sources_from_text(text: str, index: Path, root: Path) -> list[str]:
    result = []
    for raw in LINK.findall(text):
        target = raw.strip().split("#", 1)[0]
        if not target or target.startswith(("https://", "http://", "mailto:")):
            continue
        if Path(target).is_absolute() or "\\" in target:
            fail(f"unsafe mandatory-index link in {index}: {target}")
        resolved = (index.parent / target).resolve()
        if root not in resolved.parents:
            fail(f"mandatory-index link escapes repository: {index} -> {target}")
        result.append(resolved.relative_to(root).as_posix())
    return result


def nested_agent_files(root: Path) -> list[str]:
    found = []
    for directory, subdirs, filenames in os.walk(root):
        current = Path(directory)
        subdirs[:] = sorted(name for name in subdirs if name not in SKIP_DIRS)
        for filename in filenames:
            path = current / filename
            relative = path.relative_to(root).as_posix()
            if filename in AGENT_NAMES or filename.endswith(".instructions.md"):
                if relative != "AGENTS.md":
                    found.append(relative)
            elif relative.startswith(".cursor/rules/") or relative.startswith(".github/instructions/"):
                found.append(relative)
    return sorted(set(found))


def directory_sources(root: Path, directory: str) -> list[str]:
    base = root / directory
    if not base.exists():
        return []
    if base.is_symlink() or not base.is_dir():
        fail(f"instruction directory is not a regular directory: {directory}")
    return sorted(
        path.relative_to(root).as_posix()
        for path in base.rglob("*")
        if path.is_file() and not path.is_symlink()
    )


def discover_root(root: Path, allow_missing_index: bool, paired_root: Path | None = None) -> list[tuple[str, str, Path]]:
    root = root.resolve()
    if git(root, "rev-parse", "--show-toplevel") != str(root):
        fail(f"root is not a top-level Git worktree: {root}")
    for relative in REQUIRED_ROOT_FILES:
        safe_file(root, relative)

    ordered: list[str] = []
    index = root / "INDEX.md"
    if index.exists():
        safe_file(root, "INDEX.md")
        ordered.append("INDEX.md")
        ordered.extend(mandatory_section(index))
    elif allow_missing_index:
        ordered.extend(["README.md", "AGENTS.md"])
    else:
        fail(f"repository INDEX.md is missing: {root}")

    if not set(REQUIRED_ROOT_FILES).issubset(set(ordered)):
        missing = sorted(REQUIRED_ROOT_FILES - set(ordered))
        if index.exists():
            fail(f"root index omits mandatory root entrypoints: {', '.join(missing)}")
        ordered.extend(missing)

    optional_entrypoints = [".ai/README.md"]
    for relative in optional_entrypoints:
        if (root / relative).exists():
            ordered.append(relative)

    for directory, index_path in (
        (".ai/standards", ".ai/standards/README.md"),
        (".ai/workflows", ".ai/workflows/README.md"),
    ):
        if allow_missing_index:
            ordered.extend(directory_sources(root, directory))
        elif (root / index_path).exists():
            if index_path not in ordered:
                ordered.append(index_path)
            ordered.extend(linked_sources(root / index_path, root))
        else:
            ordered.extend(directory_sources(root, directory))

    ordered.extend(nested_agent_files(root))
    unique = list(dict.fromkeys(ordered))
    sources = []
    for relative in unique:
        if relative == ".harness" or relative.startswith(".harness/"):
            if paired_root is None:
                fail(f"target index link {relative!r} requires a paired Harness root")
            if relative == ".harness":
                fail("target index must link a file under .harness/, not the directory itself")
            path = safe_file(paired_root, relative[len(".harness/"):])
        else:
            path = safe_file(root, relative)
        source_id = re.sub(r"[^A-Za-z0-9._:-]", "-", f"{root.name}-{relative}")
        sources.append((source_id, relative, path))
    return sources


def parse_repo_extra(root: Path, task_record: str | None, extras: list[str]):
    records = []
    if task_record:
        records.append((f"{root.name}-active-task", task_record, safe_file(root, task_record)))
    for item in extras:
        if "=" not in item:
            fail(f"--source requires ID=repository-relative-path: {item}")
        source_id, relative = item.split("=", 1)
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:-]{0,127}", source_id):
            fail(f"invalid --source identifier: {source_id}")
        records.append((source_id, relative, safe_file(root, relative)))
    ids = [record[0] for record in records]
    if len(ids) != len(set(ids)):
        fail("duplicate task or additional repository source identifier")
    return records


def external_sources(items: list[tuple[str, str, Path]]) -> list[tuple[str, str, Path]]:
    ids = [item[0] for item in items]
    if len(ids) != len(set(ids)):
        fail("duplicate external source identifier")
    for source_id, label, path in items:
        if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._:-]{0,127}", source_id):
            fail(f"invalid external source identifier: {source_id}")
        if path.is_symlink() or not path.is_file():
            fail(f"external source missing, unreadable or symlinked: {label}")
    return items


def package_sources(package_root: str | None) -> list[tuple[str, str, Path]]:
    if not package_root:
        return []
    root = Path(package_root)
    if not root.is_absolute() or root.is_symlink() or not root.is_dir():
        fail("--package-root must be an existing absolute directory")
    result = []
    for source_id, label in (
        ("work-context-index", "work-context/INDEX.md"),
        ("work-context-manifest", "work-context/manifest.json"),
    ):
        path = root / Path(label).name
        if path.is_symlink() or not path.is_file():
            fail(f"generated work-context source missing or symlinked: {label}")
        result.append((source_id, label, path.resolve()))
    return result


def emit(root_label: str, label: str, path: Path) -> tuple[str, int]:
    data = path.read_bytes()
    try:
        content = data.decode("utf-8")
    except UnicodeDecodeError:
        fail(f"source is not UTF-8 text; use a format-aware reader: {root_label}/{label}")
    print(f"\n===== PREFLIGHT SOURCE: {root_label}/{label} =====")
    sys.stdout.write(content)
    if content and not content.endswith("\n"):
        sys.stdout.write("\n")
    sys.stdout.flush()
    return hashlib.sha256(data).hexdigest(), len(data)


def source_record(source_id: str, label: str, path: Path, root: Path, digest: str):
    common = {
        "id": source_id,
        "required": True,
        "read_status": "opened",
        "expected_sha256": digest,
        "label": label,
    }
    if path.is_relative_to(root):
        common["path"] = path.relative_to(root).as_posix()
    else:
        common["external_path"] = str(path)
    return common


def create_receipt(root: Path, receipt_tool: Path, receipt_path: Path, invocation: str, records):
    manifest = {
        "schema_version": 1,
        "revision": git(root, "rev-parse", "HEAD"),
        "invocation_id": invocation,
        "sources": records,
    }
    with tempfile.NamedTemporaryFile("w", encoding="utf-8", suffix=".json", delete=False) as handle:
        json.dump(manifest, handle, ensure_ascii=False, indent=2)
        handle.write("\n")
        manifest_path = Path(handle.name)
    env = os.environ.copy()
    env["HARNESS_WORKSPACE_ROOT"] = str(root)
    result = subprocess.run(
        ["bash", str(receipt_tool), "--manifest", str(manifest_path),
         "--output", receipt_path.relative_to(root).as_posix()],
        cwd=root, env=env, text=True, capture_output=True,
    )
    manifest_path.unlink(missing_ok=True)
    if result.stdout:
        sys.stdout.write(result.stdout)
    if result.stderr:
        sys.stderr.write(result.stderr)
    if result.returncode:
        fail(f"receipt generation failed for {root.name}; preflight incomplete")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", default=".", help="primary repository root")
    parser.add_argument("--paired-root", action="append", default=[], help="additional repository root")
    parser.add_argument("--package-root", help="absolute extracted work-context package root; required with --paired-root")
    parser.add_argument("--task-record", help="active task record relative to --root")
    parser.add_argument("--source", action="append", default=[], help="additional source as ID=repository-relative-path")
    parser.add_argument("--external-source", action="append", default=[], help="attachment as ID=LABEL=absolute-path")
    parser.add_argument("--receipt-dir", default="snapshot", help="ignored repository-relative receipt directory")
    args = parser.parse_args()

    roots = [Path(args.root).resolve(), *(Path(value).resolve() for value in args.paired_root)]
    if len(set(roots)) != len(roots):
        fail("repository roots must be unique")
    receipt_dir = Path(args.receipt_dir)
    if (
        receipt_dir.is_absolute()
        or "\\" in args.receipt_dir
        or any(part in ("", ".", "..") for part in receipt_dir.parts)
    ):
        fail(f"unsafe receipt directory: {args.receipt_dir}")

    receipt_paths = []
    for root in roots:
        current = root
        for part in receipt_dir.parts:
            current = current / part
            if current.is_symlink():
                fail(f"refusing to use symlinked receipt directory: {current}")
            if current.exists() and root not in current.resolve().parents:
                fail(f"receipt directory escapes repository: {current}")
        receipt = root / receipt_dir / "preflight-receipt.json"
        if receipt.is_symlink():
            fail(f"refusing to replace receipt symlink: {receipt}")
        receipt.unlink(missing_ok=True)
        receipt_paths.append(receipt)

    if args.paired_root and not args.package_root:
        fail("--package-root is required when reading paired consumer and Harness repositories")

    package = package_sources(args.package_root)
    root_sets = []
    for index, root in enumerate(roots):
        root_sets.append((
            root,
            discover_root(
                root,
                allow_missing_index=(index == 0 and bool(args.package_root)),
                paired_root=(roots[1] if index == 0 and len(roots) > 1 else None),
            ),
        ))
    task_sources = parse_repo_extra(roots[0], args.task_record, args.source)
    attachment_items = []
    for item in args.external_source:
        parts = item.split("=", 2)
        if len(parts) != 3:
            fail(f"--external-source requires ID=LABEL=absolute-path: {item}")
        source_id, label, raw_path = parts
        path = Path(raw_path)
        if not path.is_absolute():
            fail(f"external source path must be absolute: {label}")
        attachment_items.append((source_id, label, path))
    attachments = external_sources(attachment_items)

    receipt_tool = Path(__file__).resolve().with_name("record_preflight_receipt.sh")
    if not receipt_tool.is_file():
        fail("record_preflight_receipt.sh is missing beside this runner")

    receipt_records = [[] for _ in roots]
    invocation = uuid.uuid4().hex
    print(f"[preflight] invocation={invocation} repositories={len(roots)}")

    for source_id, label, path in package:
        digest, _ = emit("work-context", label, path)
        receipt_records[0].append(source_record(source_id, label, path, roots[0], digest))

    for index, (root, sources) in enumerate(root_sets):
        for source_id, label, path in sources:
            digest, _ = emit(root.name, label, path)
            receipt_records[index].append(source_record(source_id, label, path, root, digest))

    for source_id, label, path in task_sources:
        digest, _ = emit(roots[0].name, label, path)
        receipt_records[0].append(source_record(source_id, label, path, roots[0], digest))

    for source_id, label, path in attachments:
        digest, _ = emit("external", label, path)
        receipt_records[0].append(source_record(source_id, label, path, roots[0], digest))

    for index, root in enumerate(roots):
        create_receipt(root, receipt_tool, receipt_paths[index], invocation, receipt_records[index])
        print(
            f"[preflight] complete repository={root.name} "
            f"receipt={receipt_paths[index].relative_to(root)} invocation={invocation}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
