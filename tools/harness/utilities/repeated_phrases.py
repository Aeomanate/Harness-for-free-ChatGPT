#!/usr/bin/env python3
"""Profile repeated prose and table-cell phrases in a Markdown repository."""
from __future__ import annotations
import argparse
import contextlib
import io
from concurrent.futures import ProcessPoolExecutor
import html
import multiprocessing
import hashlib
import os
import re
import subprocess
import sys
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path
from tempfile import TemporaryDirectory

RIGHT_SINGLE_QUOTE = chr(0x2019)
LEFT_DOUBLE_QUOTE = chr(0x201C)
LEFT_SINGLE_QUOTE = chr(0x2018)
EM_DASH = chr(0x2014)
EN_DASH = chr(0x2013)
ELLIPSIS = chr(0x2026)
WORD_RE = re.compile(r"[^\W_]+(?:['" + RIGHT_SINGLE_QUOTE + r"][^\W_]+)*", re.UNICODE)
SENTENCE_RE = re.compile(r"(?<=[.!?])\s+(?=[\"'" + LEFT_DOUBLE_QUOTE + LEFT_SINGLE_QUOTE + r"(\[]?[A-Z0-9])")
LINK_RE = re.compile(r"!?\[([^\]]*)\]\((?:<[^>]*>|[^)]*)\)")
REFERENCE_LINK_RE = re.compile(r"!?\[([^\]]+)\](?:\[[^\]]*\])")
URL_RE = re.compile(r"https?://\S+|www\.\S+", re.I)
TAG_RE = re.compile(r"<[^>]+>")
INLINE_CODE_RE = re.compile(r"(?<!\x60)\x60+.*?\x60+(?!\x60)")
FENCE_RE = re.compile(r"^\s{0,3}(\x60{3,}|~{3,})")
DEFAULT_EXCLUDES = {".git", ".hg", ".svn", "_local", "node_modules",
                    "vendor", "build", "dist", "__pycache__", ".venv", "venv"}


@dataclass
class Counts:
    occurrences: Counter = field(default_factory=Counter)
    segments: Counter = field(default_factory=Counter)
    files: Counter = field(default_factory=Counter)
    samples: dict[str, list[str]] = field(default_factory=dict)
    spans: dict[str, set[tuple[str, int, int]]] = field(default_factory=dict)


def clean_markdown(text: str) -> str:
    text = LINK_RE.sub(lambda m: m.group(1), text)
    text = REFERENCE_LINK_RE.sub(lambda m: m.group(1), text)
    text = URL_RE.sub(" ", text)
    text = INLINE_CODE_RE.sub(" ", text)
    text = TAG_RE.sub(" ", text)
    text = re.sub(r"!\[([^\]]*)\]", r"\1", text)
    text = re.sub(r"(?<!\\)[*~]{1,3}", "", text)
    text = re.sub(r"^\s{0,3}(?:#{1,6}\s+|>\s?|[-+*]\s+|\d+[.)]\s+)", "", text, flags=re.M)
    return html.unescape(text)


def table_cells(line: str) -> list[str]:
    line = line.strip().strip("|")
    return [cell.replace(r"\|", "|").strip() for cell in re.split(r"(?<!\\)\|", line)]


def is_separator(line: str) -> bool:
    cells = table_cells(line)
    return bool(cells) and all(re.fullmatch(r":?-{3,}:?", c.replace(" ", "")) for c in cells)


def extract_segments(path: Path) -> list[tuple[int, str]]:
    result, paragraph = [], []
    paragraph_line, fence_char, fence_len, frontmatter = 0, "", 0, False
    def flush():
        nonlocal paragraph
        if paragraph:
            value = clean_markdown(" ".join(paragraph)).strip()
            if value:
                result.append((paragraph_line, value))
            paragraph = []
    for number, line in enumerate(path.read_text(encoding="utf-8", errors="replace").splitlines(), 1):
        if number == 1 and line.strip() == "---":
            frontmatter = True
            continue
        if frontmatter:
            if line.strip() == "---":
                frontmatter = False
            continue
        marker = FENCE_RE.match(line)
        if marker:
            flush()
            token = marker.group(1)
            if not fence_char:
                fence_char, fence_len = token[0], len(token)
            elif token[0] == fence_char and len(token) >= fence_len:
                fence_char, fence_len = "", 0
            continue
        if fence_char:
            continue
        if not line.strip():
            flush()
            continue
        if re.match(r"^\s{0,3}\[[^\]]+\]:\s*\S+", line):
            flush()
            continue
        stripped = line.strip()
        if "|" in stripped and stripped.count("|") >= 2:
            flush()
            if not is_separator(stripped):
                for cell in table_cells(stripped):
                    value = clean_markdown(cell).strip()
                    if value and value != "---":
                        result.append((number, value))
            continue
        if re.match(r"^\s{0,3}#{1,6}\s+", line):
            flush()
            continue
        if re.match(r"^\s{0,3}(?:[-+*]\s+|\d+[.)]\s+)", line):
            flush()
            value = clean_markdown(stripped).strip()
            if value:
                result.append((number, value))
            continue
        if not paragraph:
            paragraph_line = number
        paragraph.append(stripped)
    flush()
    return result


def tokenize(text: str) -> list[str]:
    return [match.group(0).casefold() for match in WORD_RE.finditer(text)]


def sample(counts: Counts, phrase: str, location: str):
    values = counts.samples.setdefault(phrase, [])
    if len(values) < 3 and location not in values:
        values.append(location)


def count_segment(text: str, location: str, segment_id: str,
                  phrases: Counts, sentences: Counts, min_words: int,
                  max_words: int, min_sentence_words: int,
                  collect_spans: bool = True):
    found = set()
    token_offset = 0
    for sentence_part in SENTENCE_RE.split(text):
        tokens = tokenize(sentence_part)
        for size in range(min_words, min(max_words, len(tokens)) + 1):
            for start in range(len(tokens) - size + 1):
                phrase = " ".join(tokens[start:start + size])
                phrases.occurrences[phrase] += 1
                found.add(phrase)
                if collect_spans:
                    phrases.spans.setdefault(phrase, set()).add(
                        (segment_id, token_offset + start, token_offset + start + size))
                sample(phrases, phrase, location)
        token_offset += len(tokens) + 1
    for phrase in found:
        phrases.segments[phrase] += 1

    found_sentences = set()
    for part in SENTENCE_RE.split(text):
        sentence = " ".join(tokenize(part))
        if len(sentence.split()) >= min_sentence_words:
            sentences.occurrences[sentence] += 1
            found_sentences.add(sentence)
            sample(sentences, sentence, location)
    for sentence in found_sentences:
        sentences.segments[sentence] += 1
    return found, found_sentences


def md(value: str) -> str:
    return value.replace("|", r"\|").replace("\n", " ")


def render(title: str, counts: Counts, minimum: int, top: int, longest: bool) -> list[str]:
    keys = [key for key, n in counts.segments.items() if n >= minimum]
    if longest:
        keys.sort(key=lambda k: (-len(k.split()), -counts.segments[k], -counts.occurrences[k], k))
    else:
        keys.sort(key=lambda k: (-counts.segments[k], -len(k.split()), -counts.occurrences[k], k))
    if top:
        keys = keys[:top]
    lines = [f"## {title}", "", "| Segments | Occurrences | Files | Words | Text | Examples |",
             "|---:|---:|---:|---:|---|---|"]
    for key in keys:
        examples = "; ".join(counts.samples.get(key, []))
        lines.append(f"| {counts.segments[key]} | {counts.occurrences[key]} | {counts.files[key]} | "
                     f"{len(key.split())} | {md(key)} | {md(examples)} |")
    if not keys:
        lines.append(f"| {EM_DASH} | {EM_DASH} | {EM_DASH} | {EM_DASH} | No repeated entries found | {EM_DASH} |")
    return lines + [""]


@dataclass(frozen=True)
class PhraseCluster:
    representative: str
    members: tuple[str, ...]
    support_segments: int
    support_files: int


def cluster_phrases(counts: Counts, minimum: int, overlap_words: int) -> list[PhraseCluster]:
    """Cluster repeated n-grams sharing the same source span in >=2 segments."""
    keys = sorted(phrase for phrase, count in counts.segments.items() if count >= minimum)
    if not keys:
        return []

    anchors: dict[tuple[str, int, str], set[str]] = {}
    for phrase in keys:
        words = phrase.split()
        if len(words) < overlap_words:
            continue
        for segment_id, start, _end in counts.spans.get(phrase, set()):
            for offset in range(len(words) - overlap_words + 1):
                anchor = " ".join(words[offset:offset + overlap_words])
                key = (segment_id, start + offset, anchor)
                anchors.setdefault(key, set()).add(phrase)

    # Integer bitsets avoid allocating one Python set per phrase pair. A bit is
    # one independent source segment; bit_count() preserves the old >=2 rule.
    pair_segments: dict[tuple[str, str], int] = {}
    segment_indexes: dict[str, int] = {}
    for (segment_id, _start, _anchor), members in anchors.items():
        ordered = sorted(members)
        segment_index = segment_indexes.setdefault(segment_id, len(segment_indexes))
        segment_bit = 1 << segment_index
        for index, left in enumerate(ordered):
            for right in ordered[index + 1:]:
                pair = (left, right)
                pair_segments[pair] = pair_segments.get(pair, 0) | segment_bit

    parent = {phrase: phrase for phrase in keys}

    def find(phrase: str) -> str:
        while parent[phrase] != phrase:
            parent[phrase] = parent[parent[phrase]]
            phrase = parent[phrase]
        return phrase

    def union(left: str, right: str):
        root_left, root_right = find(left), find(right)
        if root_left != root_right:
            first, second = sorted((root_left, root_right))
            parent[second] = first

    for (left, right), supporting_segments in pair_segments.items():
        if supporting_segments.bit_count() >= 2:
            union(left, right)

    groups: dict[str, list[str]] = {}
    for phrase in keys:
        groups.setdefault(find(phrase), []).append(phrase)

    clusters = []
    for members in groups.values():
        members.sort(key=lambda phrase: (
            -len(phrase.split()), -counts.segments[phrase],
            -counts.occurrences[phrase], phrase))
        representative = members[0]
        segment_ids = {segment_id for phrase in members
                       for segment_id, _start, _end in counts.spans.get(phrase, set())}
        file_paths = {segment_id.split("#", 1)[0] for segment_id in segment_ids}
        clusters.append(PhraseCluster(
            representative=representative,
            members=tuple(members),
            support_segments=len(segment_ids),
            support_files=len(file_paths)))
    clusters.sort(key=lambda cluster: (
        -len(cluster.representative.split()), -cluster.support_segments,
        -len(cluster.members), cluster.representative))
    return clusters


def render_clusters(title: str, clusters: list[PhraseCluster], counts: Counts,
                    top: int) -> list[str]:
    selected = clusters[:top] if top else clusters
    lines = [
        f"## {title}", "",
        "| Support segments | Files | Phrases | Representative segments | Occurrences | Words | Representative | Other members | Examples |",
        "|---:|---:|---:|---:|---:|---:|---|---|---|"
    ]
    for cluster in selected:
        phrase = cluster.representative
        others = list(cluster.members[1:5])
        if len(cluster.members) > 5:
            others.append(f"{ELLIPSIS} +{len(cluster.members) - 5} more")
        lines.append(
            f"| {cluster.support_segments} | {cluster.support_files} | {len(cluster.members)} | "
            f"{counts.segments[phrase]} | {counts.occurrences[phrase]} | {len(phrase.split())} | "
            f"{md(phrase)} | {md('; '.join(others) if others else EM_DASH)} | "
            f"{md('; '.join(counts.samples.get(phrase, [])))} |")
    if not selected:
        lines.append(f"| {EM_DASH} | {EM_DASH} | {EM_DASH} | {EM_DASH} | {EM_DASH} | {EM_DASH} | No repeated clusters found | {EM_DASH} | {EM_DASH} |")
    return lines + [""]


def discover_paths(root: Path, excludes: list[str], candidates=None) -> list[Path]:
    excluded = DEFAULT_EXCLUDES | set(excludes)
    if candidates is None:
        try:
            result = subprocess.run(
                ["git", "ls-files", "-z"], cwd=root, check=True,
                stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            paths = [root / Path(os.fsdecode(value))
                     for value in result.stdout.split(b"\0") if value]
        except FileNotFoundError as error:
            print(f"WARNING: Git is unavailable ({error}); falling back to a filesystem scan.", file=sys.stderr)
            paths = root.rglob("*")
        except subprocess.CalledProcessError as error:
            detail = error.stderr.decode("utf-8", "replace").strip().splitlines()
            suffix = f": {detail[0]}" if detail else ""
            print(f"WARNING: git ls-files failed with exit {error.returncode}{suffix}; falling back to a filesystem scan.", file=sys.stderr)
            paths = root.rglob("*")
        except OSError as error:
            print(f"WARNING: Git file enumeration failed ({error}); falling back to a filesystem scan.", file=sys.stderr)
            paths = root.rglob("*")
    else:
        paths = candidates
    return sorted(p for p in paths if p.is_file() and not p.is_symlink()
                  and p.resolve().is_relative_to(root)
                  and p.relative_to(root).as_posix() not in excluded
                  and not any(part in excluded for part in p.relative_to(root).parts))


def discover(root: Path, excludes: list[str], candidates=None) -> list[Path]:
    return [path for path in discover_paths(root, excludes, candidates)
            if path.suffix.casefold() == ".md"]


def changed_paths(root: Path, base: str, head: str = "HEAD") -> list[Path]:
    if not re.fullmatch(r"[0-9a-fA-F]{40}", base):
        raise ValueError("--changed-from requires a full commit SHA")
    if head != "HEAD" and not re.fullmatch(r"[0-9a-fA-F]{40}", head):
        raise ValueError("--head requires a full commit SHA")
    for commit in (base, head):
        subprocess.run(["git", "cat-file", "-e", f"{commit}^{{commit}}"],
                       cwd=root, check=True, stdout=subprocess.DEVNULL,
                       stderr=subprocess.PIPE)
    result = subprocess.run(
        ["git", "diff", "--name-only", "--diff-filter=ACMR", "-z", f"{base}..{head}"],
        cwd=root, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    paths = []
    for raw_path in result.stdout.split(b"\0"):
        if not raw_path:
            continue
        path = root / Path(os.fsdecode(raw_path))
        if path.is_file() and not path.is_symlink():
            paths.append(path)
    return sorted(set(paths))


def identical_file_groups(root: Path, paths: list[Path]) -> list[tuple[str, int, tuple[str, ...]]]:
    by_digest: dict[str, list[tuple[str, int]]] = {}
    for path in paths:
        digest = hashlib.sha256()
        size = 0
        with path.open("rb") as stream:
            for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                size += len(chunk)
                digest.update(chunk)
        by_digest.setdefault(digest.hexdigest(), []).append(
            (path.relative_to(root).as_posix(), size))
    groups = []
    for digest, entries in by_digest.items():
        if len(entries) < 2:
            continue
        groups.append((digest, entries[0][1],
                       tuple(sorted(path for path, _ in entries))))
    return sorted(groups, key=lambda group: (-len(group[2]), -group[1], group[0]))


def render_identical_files(groups: list[tuple[str, int, tuple[str, ...]]],
                           top: int) -> list[str]:
    selected = groups[:top] if top else groups
    lines = ["## Identical file contents", "",
             "| Files | Bytes | SHA-256 | Paths |",
             "|---:|---:|---|---|"]
    for digest, size, paths in selected:
        lines.append(f"| {len(paths)} | {size} | {digest} | {md('; '.join(paths))} |")
    if not selected:
        lines.append(f"| {EM_DASH} | {EM_DASH} | No identical files found | {EM_DASH} |")
    return lines + [""]


def _analyze_files(payload):
    """Analyze a deterministic file chunk in one isolated worker process."""
    (root_text, path_texts, min_words, max_words,
     min_sentence_words, collect_spans) = payload
    root = Path(root_text)
    phrases, sentences = Counts(), Counts()
    segment_count = 0
    for path_text in path_texts:
        path = Path(path_text)
        relative_path = path.relative_to(root).as_posix()
        file_phrases, file_sentences = set(), set()
        for segment_index, (line, text) in enumerate(extract_segments(path), 1):
            segment_count += 1
            location = f"{relative_path}:{line}"
            segment_id = f"{relative_path}#{segment_index}"
            found_phrases, found_sentences = count_segment(
                text, location, segment_id, phrases, sentences,
                min_words, max_words, min_sentence_words, collect_spans)
            file_phrases.update(found_phrases)
            file_sentences.update(found_sentences)
        for phrase in file_phrases:
            phrases.files[phrase] += 1
        for sentence in file_sentences:
            sentences.files[sentence] += 1
    return phrases, sentences, segment_count


def merge_counts(target: Counts, source: Counts):
    target.occurrences.update(source.occurrences)
    target.segments.update(source.segments)
    target.files.update(source.files)
    for phrase, values in source.spans.items():
        target.spans.setdefault(phrase, set()).update(values)
    for phrase, values in source.samples.items():
        destination = target.samples.setdefault(phrase, [])
        for value in values:
            if len(destination) >= 3:
                break
            if value not in destination:
                destination.append(value)


def _limit_value(paths: tuple[str, ...]) -> int | None:
    for path in paths:
        try:
            value = Path(path).read_text(encoding="ascii").strip()
            if value and value != "max":
                parsed = int(value)
                if parsed > 0:
                    return parsed
        except (OSError, ValueError):
            continue
    return None


def automatic_jobs(corpus_bytes: int = 0,
                   memory_per_worker: int = 1024 ** 3) -> int:
    """Respect process CPU availability/quota and cgroup/host memory limits."""
    cpu_count = getattr(os, "process_cpu_count", os.cpu_count)() or 1
    quota = None
    try:
        quota_text = Path("/sys/fs/cgroup/cpu.max").read_text(encoding="ascii").split()
        if len(quota_text) == 2 and quota_text[0] != "max":
            quota = max(1, int(int(quota_text[0]) / int(quota_text[1])))
    except (OSError, ValueError, ZeroDivisionError):
        quota = None
    if quota is None:
        quota_us = _limit_value(("/sys/fs/cgroup/cpu/cpu.cfs_quota_us",))
        period_us = _limit_value(("/sys/fs/cgroup/cpu/cpu.cfs_period_us",))
        if quota_us and period_us:
            quota = max(1, quota_us // period_us)
    if quota:
        cpu_count = min(cpu_count, quota)

    memory_limit = _limit_value((
        "/sys/fs/cgroup/memory.max",
        "/sys/fs/cgroup/memory/memory.limit_in_bytes"))
    if memory_limit is None:
        try:
            memory_limit = os.sysconf("SC_PAGE_SIZE") * os.sysconf("SC_AVPHYS_PAGES")
        except (OSError, ValueError):
            memory_limit = memory_per_worker
    memory_jobs = max(1, memory_limit // memory_per_worker)
    estimated_counts = corpus_bytes * 500
    estimated_parallel_peak = estimated_counts * 2 + 256 * 1024 ** 2
    if estimated_parallel_peak > memory_limit * 0.70:
        return 1
    # Small documentation trees lose to process startup and IPC; benchmarked
    # local runs were faster in-process below this size / on <=2 CPU quotas.
    if corpus_bytes < 8 * 1024 ** 2 or cpu_count <= 2:
        return 1
    return max(1, min(cpu_count, memory_jobs, 8))


def analyze(root: Path, min_words=4, max_words=18, minimum=2,
            min_sentence_words=5, top=200, excludes=None,
            view="clusters", cluster_overlap_words=None, jobs=1,
            selected_files=None) -> str:
    phrases, sentences = Counts(), Counts()
    files, segment_count = discover(root, excludes or [], selected_files), 0
    collect_spans = view in ("clusters", "both")
    if jobs <= 1 or len(files) < 2:
        for path in files:
            relative_path = path.relative_to(root).as_posix()
            file_phrases, file_sentences = set(), set()
            for segment_index, (line, text) in enumerate(extract_segments(path), 1):
                segment_count += 1
                location = f"{relative_path}:{line}"
                segment_id = f"{relative_path}#{segment_index}"
                found_phrases, found_sentences = count_segment(
                    text, location, segment_id, phrases, sentences,
                    min_words, max_words, min_sentence_words, collect_spans)
                file_phrases.update(found_phrases)
                file_sentences.update(found_sentences)
            for phrase in file_phrases:
                phrases.files[phrase] += 1
            for sentence in file_sentences:
                sentences.files[sentence] += 1
    else:
        methods = multiprocessing.get_all_start_methods()
        start_method = "forkserver" if "forkserver" in methods else "spawn"
        # Each process aggregates a contiguous, sorted file chunk. This avoids
        # hundreds of large IPC merges and keeps examples deterministic.
        chunk_size = (len(files) + jobs - 1) // jobs
        chunks = [files[index:index + chunk_size]
                  for index in range(0, len(files), chunk_size)]
        with ProcessPoolExecutor(
                max_workers=min(jobs, len(chunks)),
                mp_context=multiprocessing.get_context(start_method)) as executor:
            futures = [executor.submit(
                _analyze_files,
                (str(root), tuple(str(path) for path in chunk),
                 min_words, max_words, min_sentence_words, collect_spans))
                for chunk in chunks]
            for future in futures:
                file_phrases, file_sentences, count = future.result()
                merge_counts(phrases, file_phrases)
                merge_counts(sentences, file_sentences)
                segment_count += count

    overlap_words = cluster_overlap_words or min(max_words, max(6, min_words))
    lines = ["# Repeated Phrase Inventory", "", f"- Markdown files: {len(files)}",
             f"- Paragraphs/table cells: {segment_count}", f"- Minimum independent segments: {minimum}",
             f"- Phrase window: {min_words}{EN_DASH}{max_words} words",
             f"- Cluster anchor: {overlap_words} contiguous normalized words shared in at least two independent segments.",
             "- Support segments/files count the union across a cluster; representative metrics describe its longest repeated phrase.",
             "- Lowercase word normalization; visible link labels retained; code blocks and headings excluded.", ""]
    lines += render("Repeated sentences", sentences, minimum, top, False)
    if view in ("clusters", "both"):
        clusters = cluster_phrases(phrases, minimum, overlap_words)
        lines += render_clusters("Maximal repeated phrase clusters", clusters, phrases, top)
    if view in ("raw", "both"):
        lines += render("Raw repeated phrase windows", phrases, minimum, top, True)
    return "\n".join(lines)


def self_test():
    with TemporaryDirectory() as temp:
        root, fence = Path(temp), chr(96) * 3
        (root / "one.md").write_text(
            "# Heading\n\nThe same useful sentence appears across several documents. "
            "The same useful sentence appears across several documents.\n\n"
            "| Field | Description |\n|---|---|\n"
            "| The same useful sentence appears across several documents. | Keep this field |\n\n"
            + fence + "text\nThe same useful sentence appears across several documents.\n" + fence + "\n",
            encoding="utf-8")
        (root / "two.md").write_text(
            "The same useful sentence appears across several documents.\n\n"
            "| Name | Note |\n|---|---|\n"
            "| The same useful sentence appears across several documents. | Other |\n",
            encoding="utf-8")
        fallback_log = io.StringIO()
        with contextlib.redirect_stderr(fallback_log):
            report = analyze(root, 4, 12, 2, 5, 100)
        assert "git ls-files failed" in fallback_log.getvalue()
        parallel_report = analyze(root, 4, 12, 2, 5, 100, jobs=2)
        raw_report = analyze(root, 4, 12, 2, 5, 100, view="raw")
        assert "Repeated sentences" in report
        assert "Maximal repeated phrase clusters" in report
        assert "the same useful sentence appears across several documents" in report
        assert "Raw repeated phrase windows" in raw_report
        assert "| 4 | 5 | 2 | 8 |" in raw_report
        assert parallel_report == report
        assert "Heading" not in report and "Keep this field" not in report

        phrase_counts, sentence_counts = Counts(), Counts()
        count_segment("First sentence has enough words. Second sentence also has enough words.",
                      ('boundary.md' + ':' + '1'), 'boundary.md#1', phrase_counts, sentence_counts, 6, 6, 5)
        assert "words second sentence also has enough" not in phrase_counts.occurrences

        def add_hit(counts: Counts, phrase: str, segment_id: str, start: int, file_path: str):
            counts.occurrences[phrase] += 1
            counts.spans.setdefault(phrase, set()).add((segment_id, start, start + len(phrase.split())))
            counts.segments[phrase] = len({segment for segment, _, _ in counts.spans[phrase]})
            counts.files[phrase] = len({segment.split("#", 1)[0]
                                        for segment, _, _ in counts.spans[phrase]})

        shared = Counts()
        long_phrase = "shared workflow keeps the source of truth"
        variant = "shared workflow keeps the source of truth before review"
        for segment in ("doc-a#1", "doc-b#1"):
            add_hit(shared, "the " + long_phrase, segment, 0, segment.split("#")[0])
            add_hit(shared, variant, segment, 1, segment.split("#")[0])
        clusters = cluster_phrases(shared, 2, 6)
        assert len(clusters) == 1 and len(clusters[0].members) == 2
        assert clusters[0].representative == variant

        isolated = Counts()
        first = "alpha beta gamma delta epsilon zeta eta"
        second = "gamma delta epsilon zeta eta theta iota"
        add_hit(isolated, first, "one#1", 0, "one.md")
        add_hit(isolated, first, "two#1", 0, "two.md")
        add_hit(isolated, second, "one#1", 2, "one.md")
        add_hit(isolated, second, "three#1", 0, "three.md")
        separate = cluster_phrases(isolated, 2, 5)
        assert len(separate) == 2
        (root / "lists.md").write_text(
            "- repeated list item contains enough words\n- repeated list item contains enough words\n",
            encoding="utf-8")
        assert len(extract_segments(root / "lists.md")) == 2
        (root / "placeholder-a").write_bytes(b"identical placeholder content\\n")
        (root / "placeholder-b").write_bytes(b"identical placeholder content\\n")
        groups = identical_file_groups(root, [root / "placeholder-a", root / "placeholder-b"])
        assert len(groups) == 1 and len(groups[0][2]) == 2
        assert "Identical file contents" in "\\n".join(render_identical_files(groups, 10))

        scope = root / "git-scope"
        scope.mkdir()
        subprocess.run(["git", "init", "-q", str(scope)], check=True)
        subprocess.run(["git", "-C", str(scope), "config", "user.name", "Phrase Test"], check=True)
        subprocess.run(["git", "-C", str(scope), "config", "user.email", "phrase-test@example.invalid"], check=True)
        (scope / "baseline.md").write_text("Baseline content.\n", encoding="utf-8")
        subprocess.run(["git", "-C", str(scope), "add", "baseline.md"], check=True)
        subprocess.run(["git", "-C", str(scope), "commit", "-q", "-m", "baseline"], check=True)
        base = subprocess.check_output(["git", "-C", str(scope), "rev-parse", "HEAD"], text=True).strip()
        (scope / "changed.md").write_text("Changed commit content.\n", encoding="utf-8")
        subprocess.run(["git", "-C", str(scope), "add", "changed.md"], check=True)
        subprocess.run(["git", "-C", str(scope), "commit", "-q", "-m", "changed"], check=True)
        head = subprocess.check_output(["git", "-C", str(scope), "rev-parse", "HEAD"], text=True).strip()
        (scope / "later.md").write_text("Later commit content.\n", encoding="utf-8")
        subprocess.run(["git", "-C", str(scope), "add", "later.md"], check=True)
        subprocess.run(["git", "-C", str(scope), "commit", "-q", "-m", "later"], check=True)
        selected = changed_paths(scope, base, head)
        assert [path.relative_to(scope).as_posix() for path in selected] == ["changed.md"]
        print("[phrase-inventory] self-test passed")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", type=Path, default=Path.cwd())
    parser.add_argument("--min-words", type=int, default=4)
    parser.add_argument("--max-words", type=int, default=18)
    parser.add_argument("--min-segments", type=int, default=2)
    parser.add_argument("--min-sentence-words", type=int, default=5)
    parser.add_argument("--top", type=int, default=200, help="rows per section; 0 = unlimited")
    parser.add_argument("--view", choices=("clusters", "raw", "both"), default="clusters", help="clustered default, exhaustive raw windows, or both")
    parser.add_argument("--cluster-overlap-words", type=int, help="minimum shared contiguous words; default max(6, --min-words), capped by --max-words")
    parser.add_argument("--exclude", action="append", default=[], help="directory or relative path")
    parser.add_argument("--changed-from", metavar="BASE_SHA",
                        help="limit report to files changed between BASE_SHA and --head (commit scope)")
    parser.add_argument("--head", metavar="COMMIT_SHA",
                        help="commit to compare with --changed-from; default HEAD")
    parser.add_argument("--jobs", type=int, default=0,
                        help="worker processes (0 = auto from corpus size, CPU quota and memory limit)")
    parser.add_argument("--output", type=Path)
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if args.head and not args.changed_from:
        parser.error("--head requires --changed-from")
    if args.min_words < 1 or args.max_words < args.min_words or args.min_segments < 2 \
            or args.min_sentence_words < 1 or args.top < 0 or args.jobs < 0 \
            or (args.cluster_overlap_words is not None and not args.min_words <= args.cluster_overlap_words <= args.max_words):
        parser.error("invalid limits: require 1 <= min-words <= max-words, min-segments >= 2, and cluster overlap within the phrase window")
    root = args.root.resolve()
    if not root.is_dir():
        parser.error(f"not a directory: {root}")
    output = args.output.resolve() if args.output else None
    if output:
        try:
            args.exclude.append(output.relative_to(root).as_posix())
        except ValueError:
            pass
    try:
        scope_files = changed_paths(root, args.changed_from, args.head or "HEAD") if args.changed_from else None
    except (OSError, subprocess.CalledProcessError, ValueError) as error:
        parser.error(f"cannot resolve changed-file scope: {error}")
    all_files = discover_paths(root, args.exclude, scope_files)
    markdown_files = [path for path in all_files if path.suffix.casefold() == ".md"]
    corpus_bytes = sum(path.stat().st_size for path in markdown_files)
    jobs = min(args.jobs, automatic_jobs(corpus_bytes)) if args.jobs else automatic_jobs(corpus_bytes)
    scope = f"commit diff {args.changed_from}..{args.head or 'HEAD'}" if args.changed_from else "full repository"
    print(f"[phrase-inventory] scope={scope}; files={len(all_files)}; Markdown={len(markdown_files)}; bytes={corpus_bytes}; workers={jobs}", file=sys.stderr)
    report = analyze(root, args.min_words, args.max_words, args.min_segments,
                     args.min_sentence_words, args.top, args.exclude,
                     args.view, args.cluster_overlap_words, jobs, markdown_files)
    report = ("# Repository Repetition Inventory\n\n"
              f"- Scope: {scope}\n"
              f"- Files scanned for identical content: {len(all_files)}\n"
              f"- Markdown files scanned for repeated prose: {len(markdown_files)}\n\n"
              + "\n".join(render_identical_files(
                  identical_file_groups(root, all_files), args.top))
              + report)
    if output:
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(report, encoding="utf-8")
        print(f"[phrase-inventory] wrote {output}", file=sys.stderr)
    else:
        sys.stdout.write(report)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
