---
name: research-report
description: Turn an existing Obsidian research vault into a skim-first REPORT.md with a guided reading path into the notes. Use when the user wants a navigable report from research already captured.
---

# Research report

The vault is the research record. This skill turns it into a report the user can skim, then follow into the notes for depth.

- **`REPORT.md`** — the standalone skim: the answer, the argument, the uncertainty, and the reading path.
- **`vault/`** — the input: source notes, concept notes, and topic notes wired into an abstraction ladder.
- **`references.bib`** — the project bibliography.

The report is outside the vault. It stands alone, links down into the notes, and stays out of the graph. Link it from `Home.md` with a Markdown link, not a wikilink, so the ladder stays intact.

## Input contract

Expect an existing vault at the project root:

```text
research/<project>/
├── REPORT.md          # output
├── references.bib     # input
└── vault/             # input
    ├── Home.md
    ├── sources/<citekey>.md
    ├── concepts/<concept-slug>.md
    └── topics/<topic-slug>.md
```

The vault is **research-scoped**: it can hold more sources and concepts than the report uses. The report selects a subset. The vault is the research record, not the report's appendix.

The vault follows [`references/CONVENTIONS.md`](references/CONVENTIONS.md) and the vault format templates in `assets/` (`source-note-template.md`, `concept-note-template.md`, `topic-template.md`, `home-template.md`): keyed source notes, one BibTeX entry per source, a parent/child hierarchy, and resolvable links. If the vault is missing or thin, read what exists and report the gap; repair only the minimum needed for the report's links and citations. Do not research, write source notes from scratch, or invent metadata.

## The abstraction ladder

The vault is an **abstraction ladder**. Source notes are the bottom rung: the most detailed, closest to the paper. Concept notes sit above them: the mechanism and the evidence. Topic notes sit above concepts: the synthesis. `Home.md` is the top: a portal to the report and the top-level topics. Parent edges go up; child links go down; cross-links go in `Related`.

A source may inform several concepts, so the source level is many-to-many; the concept/topic parent chain is a tree. The checker verifies the parent chain and reachability.

The report is outside the ladder: a horizontal skim, generated after the research is written up. It is not a vault note.

## Workflow

### 1. Read the vault and build the report ledger

Read `Home.md`, the topics, the concepts, and the source notes. Build a **report ledger**: one row per source or note the report will use, with the claim it supports and its confidence. Keep the ledger as a working table in the conversation or a scratch file; it is not a deliverable.

Record the question, the intended reader, the scope, and the research cutoff. Select what the report needs; leave the rest in the vault.

**Done when** every claim the report will make has a source note or is marked as synthesis, and the selected sources are recorded.

### 2. Choose the reading path

Choose 3–8 **focus concepts**: the ideas the reader must understand to interpret the findings. Order them as a reading path: start with the idea that unlocks the rest, then the concepts that depend on it, then the detail that needs the most context.

If the user named concepts, those are the spine; add only what is needed to understand them. Link only concepts that have a note; a term without a note stays plain text.

Use the vault's existing concept notes. If a concept the report needs has no note, add the minimum note in the vault's format and link it into the ladder; do not invent evidence.

**Done when** every reading-path concept has a note, the order is justified, and the path links are ready.

### 3. Write the standalone report

Write `REPORT.md` from the synthesis, not by concatenating notes. Use [`assets/report-template.md`](assets/report-template.md). The template is a starting point, not a form: delete sections that do not apply, and keep every remaining line earning its place.

The shape:

1. Title and one-sentence answer.
2. **TL;DR**: 3–5 bullets, each a complete finding.
3. The question and scope: for whom, what this covers, what it does not, and the cutoff.
4. **What the evidence says**: 3–6 sections organized by idea, each heading a claim.
5. **Where the evidence is thin**: disagreements, single-source claims, gaps.
6. **Reading path**: 3–8 focus concepts in order, each linked to its vault note with one line on why it matters.
7. Implications or next actions, when the evidence supports them.
8. Sources: a compact list, each linked to its source note; full metadata lives in `references.bib`.

Use normal Markdown, not wikilinks. Cite with `[@key]` or `[@key, p. 4]`. Link the vault's `Home.md` and every reading-path concept with relative Markdown links; other vault links are optional. The prose must still make sense if the reader never follows them.

Ensure `Home.md` links back to the report with a relative Markdown link, not a wikilink.

Rules:

- Write to the reader's question, not as a survey: organize by idea and make the argument across sources.
- If the user stated a decision or question, answer it explicitly in the TL;DR and Implications.
- Give every factual claim a citation. Label your own inference with `[synthesis]`.
- Label confidence where it changes how much weight a claim should get, using the scale in [`references/CONVENTIONS.md`](references/CONVENTIONS.md).
- Make each heading a claim, so a heading-only skim reads as the argument.
- Define jargon on first use and link the focus concept.
- Prefer concrete numbers, conditions, and examples.
- Never invent a citation, quote, or metadata field. A claim that needs a source outside the vault is a research gap, not something to cite from memory.

Most reports land around 800–1,200 words. If the material needs more, keep the top decision-relevant and push detail into the notes.

**Done when** a reader who never opens the vault can answer the question, every citation resolves, every reading-path concept is linked, every cited source is linked from Sources, and the report links the vault's `Home.md`.

### 4. Validate the bibliography

`references.bib` is the project bibliography; the report cites a subset. Check every `[@key]` in the report against the bib. If an entry is missing, derive it from the source note's frontmatter using the entry type and fields in [`references/CONVENTIONS.md`](references/CONVENTIONS.md). If the note is missing too, flag the gap rather than inventing metadata.

**Done when** every cited key has a bib entry and every source note used by the report has a note the reader can open.

### 5. Audit

Run the checker from this skill's directory, passing an absolute path to the project root:

```bash
python3 scripts/check_report.py /absolute/path/to/research/<project>
```

It validates the input vault and the report: files exist, wikilinks resolve, the report is wikilink-free, citations resolve, source notes and BibTeX entries match, parent links form a ladder, `Home` stays a portal, the reading path is present, and the report links into the vault.

Fix every error. Keep a warning only when the input vault legitimately omits the field; say which warning you kept and why.

Then do the judgment pass:

- Read only the headings and the first sentence under each. If the argument is not clear, rewrite.
- Follow the reading path from the first concept to the last. If the order is not obvious, fix it.
- Open the graph and follow one branch from `Home` down to a source. If the chain is not obvious, report the vault issue or repair a small link.
- Spot-check the load-bearing citations: every citation in the TL;DR and Implications, plus one per evidence section. Open the source note and confirm the cited finding actually supports the sentence. The checker proves structure, not truth.
- Recheck every number, name, date, and quote against the source.
- Remove credentials, private URLs, and personal data that do not belong in the report.

**Done when** the checker exits clean, or every remaining warning is an input-vault gap you named in the handoff; a heading-only skim gives the answer; the reading path is legible; and the load-bearing citations have been spot-checked.

### 6. Hand off

Tell the user where the report, the vault entry point, and the bibliography are, and what each is for:

- `REPORT.md` — start here; the five-minute answer.
- `vault/Home.md` — the entry point to the abstraction ladder.
- `references.bib` — the citation base.

Name the reading path and any gaps or warnings. Give the paths and a short orientation; leave the full text in `REPORT.md`.

**Done when** the user has the three paths, the reading path, and any gaps or warnings, and no full report text was pasted into chat.
