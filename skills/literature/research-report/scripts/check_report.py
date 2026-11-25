#!/usr/bin/env python3
"""Check the input research vault and the generated report.

Usage:
    python3 scripts/check_report.py path/to/research/<project> [--strict]

The project root contains REPORT.md (output), references.bib (input), and
vault/ (input). The checker validates the vault's structure and the report's
navigation, citations, and links.

Exit codes:
    0  no errors (warnings allowed unless --strict)
    1  errors found, or warnings found with --strict
"""

from __future__ import annotations

import argparse
import re
import sys
from collections import deque
from dataclasses import dataclass
from pathlib import Path
from urllib.parse import unquote


WIKILINK_RE = re.compile(r"!?\[\[([^\]]+)\]\]")
MD_LINK_RE = re.compile(r"(?<!!)\[[^\]]*\]\(([^)]+)\)")
CITATION_RE = re.compile(r"\[([^\]]*@[^\]]*)\]")
CITEKEY_RE = re.compile(r"@([A-Za-z0-9:._-]+)")
FIELD_RE = re.compile(r"(?m)^\s*([A-Za-z][A-Za-z0-9_-]*)\s*=")
PARENT_LINE_RE = re.compile(
    r"(?im)^\s*(?:\*\*)?Parent(?:\s+topic)?(?:\*\*)?\s*:\s*(.+?)\s*$"
)


@dataclass
class BibEntry:
    entry_type: str
    key: str
    raw: str
    line: int


class Report:
    def __init__(self, root: Path) -> None:
        self.root = root
        self.errors: list[str] = []
        self.warnings: list[str] = []
        self.notes: dict[str, Path] = {}
        self.note_text: dict[str, str] = {}
        self.frontmatter: dict[str, dict[str, str]] = {}
        self.bib: dict[str, BibEntry] = {}

    def error(self, message: str) -> None:
        self.errors.append(message)

    def warn(self, message: str) -> None:
        self.warnings.append(message)

    def rel(self, path: Path) -> str:
        try:
            return str(path.relative_to(self.root))
        except ValueError:
            return str(path)


def line_of(text: str, pos: int) -> int:
    return text.count("\n", 0, pos) + 1


def plural(count: int, singular: str, plural_form: str | None = None) -> str:
    if count == 1:
        return f"{count} {singular}"
    return f"{count} {plural_form or singular + 's'}"


def strip_fenced(text: str) -> str:
    """Blank out fenced code blocks while preserving line numbers."""
    out: list[str] = []
    fence: str | None = None
    for line in text.splitlines():
        stripped = line.lstrip()
        if fence is not None:
            if stripped.startswith(fence):
                fence = None
            out.append("")
            continue
        if stripped.startswith("```") or stripped.startswith("~~~"):
            fence = stripped[:3]
            out.append("")
            continue
        out.append(line)
    return "\n".join(out)


def section_text(text: str, heading: str) -> str | None:
    """Return the body of a level-2 section, or None if it is absent."""
    match = re.search(
        rf"^##\s+{re.escape(heading)}\b.*?$",
        text,
        re.IGNORECASE | re.MULTILINE,
    )
    if not match:
        return None
    start = match.end()
    next_heading = re.search(r"^##\s+", text[start:], re.MULTILINE)
    end = start + next_heading.start() if next_heading else len(text)
    return text[start:end]


def parse_frontmatter(text: str) -> tuple[dict[str, str], str]:
    lines = text.splitlines()
    if not lines or lines[0].strip() != "---":
        return {}, text

    for i in range(1, len(lines)):
        if lines[i].strip() != "---":
            continue
        data: dict[str, str] = {}
        for line in lines[1:i]:
            if not line.strip() or line.lstrip().startswith("#"):
                continue
            match = re.match(r"^([A-Za-z0-9_-]+):\s*(.*)$", line)
            if not match:
                continue
            key = match.group(1)
            value = match.group(2).strip()
            if len(value) >= 2 and value[0] == value[-1] and value[0] in {'"', "'"}:
                value = value[1:-1]
            data[key] = value
        return data, "\n".join(lines[i + 1:])

    return {}, text


def extract_wikilinks(text: str) -> list[tuple[str, int]]:
    links: list[tuple[str, int]] = []
    for match in WIKILINK_RE.finditer(text):
        raw = match.group(1).replace("\\|", "|")
        target = raw.split("|", 1)[0].strip()
        target = target.split("#", 1)[0].strip()
        target = target.split("^", 1)[0].strip()
        if not target:
            continue
        if target.startswith(("http://", "https://")):
            continue
        if target.endswith(".md"):
            target = target[:-3]
        target = Path(target).name
        links.append((target, match.start()))
    return links


def extract_citations(text: str) -> list[tuple[str, int]]:
    citations: list[tuple[str, int]] = []
    for match in CITATION_RE.finditer(text):
        inner = match.group(1)
        for key_match in CITEKEY_RE.finditer(inner):
            citations.append((key_match.group(1), match.start() + key_match.start()))
    return citations


def extract_md_links(text: str) -> list[tuple[str, int]]:
    links: list[tuple[str, int]] = []
    for match in MD_LINK_RE.finditer(text):
        dest = match.group(1).strip()
        if not dest:
            continue
        if dest.startswith("<"):
            end = dest.find(">")
            if end != -1:
                dest = dest[1:end]
        else:
            dest = dest.split()[0]
        if dest.startswith(("http://", "https://", "mailto:", "tel:", "data:", "file:", "#")):
            continue
        dest = dest.split("#", 1)[0]
        if not dest:
            continue
        links.append((unquote(dest), match.start()))
    return links


def parse_bib(text: str) -> tuple[dict[str, BibEntry], list[str]]:
    entries: dict[str, BibEntry] = {}
    errors: list[str] = []
    i = 0
    while True:
        at = text.find("@", i)
        if at == -1:
            break
        match = re.match(r"@([A-Za-z]+)\s*([{(])", text[at:])
        if not match:
            i = at + 1
            continue

        entry_type = match.group(1).lower()
        open_char = match.group(2)
        close_char = "}" if open_char == "{" else ")"
        after_open = at + match.end()

        if entry_type in {"comment", "preamble", "string"}:
            depth = 1
            in_quote = False
            pos = after_open
            while pos < len(text) and depth > 0:
                char = text[pos]
                if char == '"' and (pos == 0 or text[pos - 1] != "\\"):
                    in_quote = not in_quote
                elif not in_quote:
                    if char == open_char:
                        depth += 1
                    elif char == close_char:
                        depth -= 1
                pos += 1
            i = pos
            continue

        pos = after_open
        while pos < len(text) and text[pos].isspace():
            pos += 1
        key_start = pos
        while pos < len(text) and text[pos] not in ",}" and text[pos] != close_char:
            pos += 1
        key = text[key_start:pos].strip()

        depth = 1
        in_quote = False
        pos = after_open
        while pos < len(text) and depth > 0:
            char = text[pos]
            if char == '"' and (pos == 0 or text[pos - 1] != "\\"):
                in_quote = not in_quote
            elif not in_quote:
                if char == open_char:
                    depth += 1
                elif char == close_char:
                    depth -= 1
            pos += 1

        if depth != 0:
            errors.append(f"references.bib:{line_of(text, at)}: unbalanced BibTeX entry")
        if not key:
            errors.append(f"references.bib:{line_of(text, at)}: entry has no key")
        elif key in entries:
            errors.append(f"references.bib:{line_of(text, at)}: duplicate key '{key}'")
        else:
            entries[key] = BibEntry(entry_type, key, text[at:pos], line_of(text, at))

        i = pos

    return entries, errors


def bib_fields(raw: str) -> set[str]:
    return {match.group(1).lower() for match in FIELD_RE.finditer(raw)}


def check_required_bib_fields(entry: BibEntry, report: Report) -> None:
    required = {
        "article": ["author", "title", "journal", "year"],
        "inproceedings": ["author", "title", "booktitle", "year"],
        "book": ["title", "publisher", "year"],
        "misc": ["title", "year"],
    }
    fields = bib_fields(entry.raw)
    missing = [field for field in required.get(entry.entry_type, []) if field not in fields]
    if entry.entry_type == "book" and "author" not in fields and "editor" not in fields:
        missing.append("author/editor")
    if entry.entry_type == "misc" and "url" not in fields and "howpublished" not in fields:
        missing.append("url/howpublished")
    if missing:
        report.warn(
            f"references.bib:{entry.line}: '{entry.key}' is missing {', '.join(missing)}"
        )


def collect_notes(report: Report) -> None:
    vault = report.root / "vault"
    for path in sorted(vault.rglob("*.md")):
        stem = path.stem
        if stem in report.notes:
            report.error(
                f"{report.rel(path)}: duplicate note basename '{stem}' "
                f"(also {report.rel(report.notes[stem])}); wikilinks would be ambiguous"
            )
            continue
        try:
            text = path.read_text(encoding="utf-8")
        except (OSError, UnicodeError) as exc:
            report.error(f"{report.rel(path)}: cannot read ({exc})")
            continue
        report.notes[stem] = path
        report.note_text[stem] = text
        frontmatter, _ = parse_frontmatter(text)
        report.frontmatter[stem] = frontmatter

def check_note_frontmatter(report: Report) -> None:
    vault = report.root / "vault"
    sources_dir = vault / "sources"
    concepts_dir = vault / "concepts"
    topics_dir = vault / "topics"

    for stem, path in report.notes.items():
        frontmatter = report.frontmatter[stem]
        rel = report.rel(path)
        if not frontmatter:
            report.error(f"{rel}: missing YAML frontmatter")
            continue
        if "title" not in frontmatter:
            report.warn(f"{rel}: frontmatter is missing 'title'")
        if "tags" not in frontmatter:
            report.warn(f"{rel}: frontmatter is missing 'tags'")

        note_type = frontmatter.get("type")
        if path == vault / "Home.md":
            if note_type != "home":
                report.error(f"{rel}: vault root Home note must have 'type: home'")
            if "parent" in frontmatter:
                report.warn(f"{rel}: Home is the root; remove its 'parent' field")
        elif sources_dir in path.parents:
            if note_type != "source":
                report.error(f"{rel}: source note must have 'type: source'")
            if frontmatter.get("key") != stem:
                report.error(f"{rel}: frontmatter 'key' must equal filename '{stem}'")
            for field in ("source_type", "title", "authors", "year", "confidence"):
                if field not in frontmatter:
                    report.warn(f"{rel}: frontmatter is missing '{field}'")
            if "entry_type" not in frontmatter:
                report.warn(f"{rel}: frontmatter is missing 'entry_type'")
        elif concepts_dir in path.parents:
            if note_type != "concept":
                report.error(f"{rel}: concept note must have 'type: concept'")
            if "parent" not in frontmatter:
                report.error(f"{rel}: concept note needs a 'parent' topic or concept")
            for field in ("title", "confidence", "status"):
                if field not in frontmatter:
                    report.warn(f"{rel}: frontmatter is missing '{field}'")
        elif topics_dir in path.parents:
            if note_type != "topic":
                report.error(f"{rel}: topic note must have 'type: topic'")
            if "parent" not in frontmatter:
                report.error(f"{rel}: topic note needs a 'parent' topic or Home")
        else:
            report.error(
                f"{rel}: note is outside sources/, concepts/, or topics/; "
                "move it into one of those folders"
            )


def parent_target(value: str) -> str | None:
    links = extract_wikilinks(value)
    if links:
        return links[0][0]
    value = value.strip().strip("\"'")
    if not value or value.lower() in {"none", "null", "~"}:
        return None
    if value.endswith(".md"):
        value = value[:-3]
    return Path(value).stem


def check_parent_links(report: Report) -> None:
    vault = report.root / "vault"
    sources_dir = vault / "sources"
    concepts_dir = vault / "concepts"
    topics_dir = vault / "topics"
    parent_map: dict[str, str] = {}

    for stem, path in report.notes.items():
        if stem == "Home":
            continue
        frontmatter = report.frontmatter[stem]
        rel = report.rel(path)

        if sources_dir in path.parents:
            if "parent" in frontmatter:
                report.warn(
                    f"{rel}: source notes do not need a 'parent'; link to concepts instead"
                )
            continue

        if concepts_dir in path.parents or topics_dir in path.parents:
            if "parent" not in frontmatter:
                continue
            raw = frontmatter.get("parent", "")
            target = parent_target(raw)
            if not target:
                report.error(f"{rel}: parent field is empty")
                continue
            parent_map[stem] = target
            if target not in report.notes:
                report.error(f"{rel}: parent '{target}' has no note")
                continue

            target_path = report.notes[target]
            if concepts_dir in path.parents:
                if not (
                    topics_dir in target_path.parents
                    or concepts_dir in target_path.parents
                ):
                    report.error(
                        f"{rel}: concept parent '{target}' must be a topic or a broader concept"
                    )
            else:
                if target != "Home" and topics_dir not in target_path.parents:
                    report.error(
                        f"{rel}: topic parent '{target}' must be Home or a broader topic"
                    )

            _, body = parse_frontmatter(report.note_text[stem])
            match = PARENT_LINE_RE.search(strip_fenced(body))
            if not match:
                report.warn(
                    f"{rel}: add a visible 'Parent:' line so the hierarchy appears in the graph"
                )
            else:
                if not extract_wikilinks(match.group(1)):
                    report.warn(
                        f"{rel}: visible Parent line should use a wikilink "
                        "so the edge appears in the graph"
                    )
                visible = parent_target(match.group(1))
                if visible != target:
                    report.warn(
                        f"{rel}: visible Parent line points to '{visible}', "
                        f"but frontmatter says '{target}'"
                    )

    for stem, target in parent_map.items():
        if target not in report.notes:
            continue
        parent_links = {
            child
            for child, _ in extract_wikilinks(
                strip_fenced(report.note_text[target])
            )
        }
        if stem not in parent_links:
            report.error(
                f"{report.rel(report.notes[stem])}: parent '{target}' "
                f"does not link back to '{stem}'"
            )

    for stem, target in parent_map.items():
        seen: set[str] = set()
        current = stem
        while True:
            if current in seen:
                report.error(
                    f"{report.rel(report.notes[stem])}: parent chain forms a cycle at '{current}'"
                )
                break
            seen.add(current)
            if current == "Home":
                break
            if current not in parent_map:
                report.error(
                    f"{report.rel(report.notes[stem])}: parent chain ends at "
                    f"'{current}', not Home"
                )
                break
            current = parent_map[current]


def check_wikilinks(report: Report) -> None:
    vault = report.root / "vault"
    for stem, path in report.notes.items():
        text = strip_fenced(report.note_text[stem])
        for target, pos in extract_wikilinks(text):
            if target in report.notes:
                continue
            candidate = vault / target
            if candidate.exists() or any(vault.rglob(target)):
                continue
            report.error(
                f"{report.rel(path)}:{line_of(text, pos)}: broken wikilink '{target}'"
            )


def check_markdown_links(report: Report) -> None:
    for stem, path in report.notes.items():
        text = strip_fenced(report.note_text[stem])
        for dest, pos in extract_md_links(text):
            resolved = (path.parent / dest).resolve()
            if not resolved.exists():
                report.error(
                    f"{report.rel(path)}:{line_of(text, pos)}: broken link '{dest}'"
                )


def check_report(report: Report) -> None:
    path = report.root / "REPORT.md"
    try:
        text = path.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as exc:
        report.error(f"REPORT.md: cannot read ({exc})")
        return
    frontmatter, _ = parse_frontmatter(text)
    if frontmatter.get("type") != "report":
        report.warn("REPORT.md: frontmatter should have 'type: report'")
    if "title" not in frontmatter:
        report.warn("REPORT.md: frontmatter is missing 'title'")
    if "date" not in frontmatter:
        report.warn("REPORT.md: frontmatter is missing 'date'")

    stripped = strip_fenced(text)
    concepts_dir = report.root / "vault" / "concepts"
    sources_dir = report.root / "vault" / "sources"
    home_note = report.root / "vault" / "Home.md"

    for match in WIKILINK_RE.finditer(stripped):
        report.error(
            f"REPORT.md:{line_of(stripped, match.start())}: "
            "the report must stand alone; use a Markdown link or a citation, not a wikilink"
        )

    citations = extract_citations(stripped)
    if not citations:
        report.warn("REPORT.md: no [@key] citations found")
    for key, pos in citations:
        if key not in report.bib:
            report.error(
                f"REPORT.md:{line_of(stripped, pos)}: citation '@{key}' has no BibTeX entry"
            )

    for dest, pos in extract_md_links(stripped):
        resolved = (path.parent / dest).resolve()
        if not resolved.exists():
            report.error(
                f"REPORT.md:{line_of(stripped, pos)}: broken link '{dest}'"
            )

    for heading in (
        "TL;DR",
        "The question",
        "What the evidence says",
        "Where the evidence is thin",
        "Sources",
    ):
        if section_text(stripped, heading) is None:
            report.warn(f"REPORT.md: no '## {heading}' section")

    reading_path = section_text(stripped, "Reading path")
    if reading_path is None:
        report.warn("REPORT.md: no '## Reading path' section")
    else:
        concept_links: list[str] = []
        for dest, _ in extract_md_links(reading_path):
            if Path(dest).suffix not in {"", ".md"}:
                continue
            stem = Path(dest).stem
            note_path = report.notes.get(stem)
            if note_path is None or stem == "Home":
                continue
            if concepts_dir not in note_path.parents:
                report.warn(
                    f"REPORT.md: reading-path link '{dest}' is not a concept note"
                )
                continue
            concept_links.append(stem)
        unique = list(dict.fromkeys(concept_links))
        if not unique:
            report.warn("REPORT.md: reading path has no concept links")
        elif not 3 <= len(unique) <= 8:
            report.warn(
                f"REPORT.md: reading path links {len(unique)} concept(s); "
                "the target is 3-8"
            )

    if not any(
        (path.parent / dest).resolve() == home_note.resolve()
        for dest, _ in extract_md_links(stripped)
    ):
        report.warn(
            "REPORT.md: link the vault's Home note "
            "(e.g. [vault/Home.md](vault/Home.md))"
        )

    home_text = report.note_text.get("Home")
    if home_text:
        home_path = report.notes["Home"]
        if not any(
            (home_path.parent / dest).resolve() == path.resolve()
            for dest, _ in extract_md_links(strip_fenced(home_text))
        ):
            report.warn(
                "vault/Home.md: link the report with a relative Markdown link "
                "so the portal points to the output"
            )

    sources_section = section_text(stripped, "Sources")
    if sources_section is not None:
        source_links: list[str] = []
        for dest, _ in extract_md_links(sources_section):
            if "sources" not in Path(dest).parts:
                continue
            note_path = report.notes.get(Path(dest).stem)
            if note_path is not None and sources_dir in note_path.parents:
                source_links.append(dest)
        if not source_links:
            report.warn(
                "REPORT.md: link at least one source note from the Sources section"
            )
        linked_source_keys = {Path(dest).stem for dest in source_links}
        cited_keys = {key for key, _ in citations}
        missing_source_links = sorted(cited_keys - linked_source_keys)
        if missing_source_links:
            report.warn(
                "REPORT.md: cited source(s) not linked from Sources: "
                + ", ".join(missing_source_links)
            )


def check_bib_bijection(report: Report) -> None:
    sources_dir = report.root / "vault" / "sources"
    source_notes = {
        stem: path for stem, path in report.notes.items() if sources_dir in path.parents
    }

    for stem, path in source_notes.items():
        if stem not in report.bib:
            report.error(f"{report.rel(path)}: no BibTeX entry for key '{stem}'")
    for key, entry in report.bib.items():
        if key not in source_notes:
            report.error(
                f"references.bib:{entry.line}: entry '{key}' has no source note "
                f"at vault/sources/{key}.md"
            )
        check_required_bib_fields(entry, report)


def check_reachability(report: Report) -> None:
    home = "Home"
    if home not in report.notes:
        report.error("vault/Home.md: missing")
        return

    sources_dir = report.root / "vault" / "sources"
    concepts_dir = report.root / "vault" / "concepts"
    topics_dir = report.root / "vault" / "topics"

    graph: dict[str, set[str]] = {stem: set() for stem in report.notes}
    for stem, text in report.note_text.items():
        for target, _ in extract_wikilinks(strip_fenced(text)):
            if target in report.notes:
                graph[stem].add(target)

    seen = {home}
    queue = deque([home])
    while queue:
        current = queue.popleft()
        for target in graph[current]:
            if target not in seen:
                seen.add(target)
                queue.append(target)

    for stem, path in report.notes.items():
        if stem not in seen:
            report.warn(f"{report.rel(path)}: not reachable from vault/Home.md")

    home_targets = {
        target for target, _ in extract_wikilinks(strip_fenced(report.note_text[home]))
    }
    home_topic_targets = [
        target
        for target in home_targets
        if target in report.notes
        and topics_dir in report.notes[target].parents
        and parent_target(report.frontmatter[target].get("parent", "")) == "Home"
    ]
    home_source_targets = [
        target
        for target in home_targets
        if target in report.notes and sources_dir in report.notes[target].parents
    ]
    home_concept_targets = [
        target
        for target in home_targets
        if target in report.notes and concepts_dir in report.notes[target].parents
    ]
    if not home_topic_targets:
        report.warn("vault/Home.md: links to no top-level topic")
    elif len(home_topic_targets) == 1:
        report.warn(
            "vault/Home.md: only one top-level topic; check the vault is shaped "
            "by the findings, not by the question"
        )
    if home_source_targets:
        report.warn(
            "vault/Home.md: links directly to source notes; "
            "link through concepts and topics instead"
        )
    if len(home_concept_targets) > 3:
        report.warn(
            f"vault/Home.md: links to {len(home_concept_targets)} concepts; "
            "keep only a short start-here path"
        )
    if len(home_targets) > 12:
        report.warn(
            f"vault/Home.md: links to {len(home_targets)} notes; "
            "keep Home a portal, not an index"
        )

    for stem, path in report.notes.items():
        targets = {
            target
            for target, _ in extract_wikilinks(strip_fenced(report.note_text[stem]))
        }
        if sources_dir in path.parents:
            if not any(
                report.notes.get(target, Path()).parent == concepts_dir
                for target in targets
            ):
                report.warn(f"{report.rel(path)}: source note links to no concept note")
        elif concepts_dir in path.parents:
            if not any(
                report.notes.get(target, Path()).parent == sources_dir
                for target in targets
            ):
                report.warn(f"{report.rel(path)}: concept note links to no source note")
        elif topics_dir in path.parents:
            source_targets = [
                target
                for target in targets
                if target in report.notes and sources_dir in report.notes[target].parents
            ]
            if source_targets:
                report.warn(
                    f"{report.rel(path)}: topic note links directly to source notes; "
                    "link through concepts instead"
                )
            child_concepts = any(
                target in report.notes
                and concepts_dir in report.notes[target].parents
                and parent_target(report.frontmatter[target].get("parent", "")) == stem
                for target in targets
            )
            child_topics = any(
                target in report.notes
                and topics_dir in report.notes[target].parents
                and parent_target(report.frontmatter[target].get("parent", "")) == stem
                for target in targets
            )
            child_count = sum(
                1
                for other, other_path in report.notes.items()
                if concepts_dir in other_path.parents
                and parent_target(report.frontmatter[other].get("parent", "")) == stem
            )
            if child_count > 8:
                report.warn(
                    f"{report.rel(path)}: topic has {child_count} child concepts; "
                    "consider splitting into subtopics"
                )
            if not targets:
                report.warn(f"{report.rel(path)}: topic note has no wikilinks")
            elif not (child_concepts or child_topics):
                report.warn(
                    f"{report.rel(path)}: topic note links to no child concept or topic"
                )


def main() -> int:
    parser = argparse.ArgumentParser(description="Check a research report package.")
    parser.add_argument("root", nargs="?", default=".", help="report root")
    parser.add_argument(
        "--strict", action="store_true", help="treat warnings as errors"
    )
    args = parser.parse_args()

    root = Path(args.root).expanduser().resolve()
    report = Report(root)

    required = [
        root / "REPORT.md",
        root / "references.bib",
        root / "vault" / "Home.md",
    ]
    missing = [report.rel(path) for path in required if not path.exists()]
    if missing:
        for path in missing:
            report.error(f"{path}: missing")
        print(f"Checked {root}: missing required files")
        for error in report.errors:
            print(f"ERROR  {error}")
        return 1

    try:
        bib_text = (root / "references.bib").read_text(encoding="utf-8")
    except (OSError, UnicodeError) as exc:
        report.error(f"references.bib: cannot read ({exc})")
        bib_text = ""

    report.bib, bib_errors = parse_bib(bib_text)
    for error in bib_errors:
        report.error(error)
    if not report.bib:
        report.warn("references.bib: no BibTeX entries found")

    collect_notes(report)
    check_note_frontmatter(report)
    check_parent_links(report)
    check_wikilinks(report)
    check_markdown_links(report)
    check_report(report)
    check_bib_bijection(report)
    check_reachability(report)

    source_count = sum(
        1
        for path in report.notes.values()
        if (root / "vault" / "sources") in path.parents
    )
    concept_count = sum(
        1
        for path in report.notes.values()
        if (root / "vault" / "concepts") in path.parents
    )
    topic_count = sum(
        1
        for path in report.notes.values()
        if (root / "vault" / "topics") in path.parents
    )
    if source_count == 0:
        report.warn("vault/sources: no source notes")
    if concept_count == 0:
        report.warn("vault/concepts: no concept notes")
    if topic_count == 0:
        report.warn("vault/topics: no topic notes")
    print(
        f"Checked {plural(len(report.notes), 'note')} "
        f"({plural(source_count, 'source')}, "
        f"{plural(concept_count, 'concept')}, "
        f"{plural(topic_count, 'topic')}), "
        f"{plural(len(report.bib), 'BibTeX entry', 'BibTeX entries')}."
    )

    for error in report.errors:
        print(f"ERROR  {error}")
    for warning in report.warnings:
        print(f"WARN   {warning}")

    if report.errors:
        print(f"\n{len(report.errors)} error(s), {len(report.warnings)} warning(s).")
        return 1
    if args.strict and report.warnings:
        print(f"\n{len(report.warnings)} warning(s) treated as errors (--strict).")
        return 1
    if report.warnings:
        print(f"\nOK with {len(report.warnings)} warning(s).")
    else:
        print("\nOK.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
