---
name: research-report
description: Build an Obsidian vault (Home → topics → concepts → sources) and a short skim-first REPORT.md from research findings, so the user can jump to specific ideas instead of reading a long write-up. Use alongside or after deep research, when the user wants research captured as a navigable vault or knowledge graph.
---

# Research report

This skill turns research findings into three artifacts:

- **`vault/`** — an Obsidian vault shaped by what the sources found. The reader jumps to the exact idea or claim they want and follows it down to the evidence.
- **`REPORT.md`** — the skim-first answer: short, standalone, written last from the vault.
- **`references.bib`** — one BibTeX entry per source note.

The skill teaches how to record research so it is easy to traverse.

## The principle

**The report is question-shaped. The vault is findings-shaped.**

An agent's default is to build the vault from the research question: one topic per noun in the prompt, concepts named after the question's terms. That is a summary's structure, and the report already does that job. The vault's job is different: it should reflect how the *sources* carve up the subject, including ideas the question never mentioned, tensions between sources, and caveats about method. A reader who arrives with a different question than the original should still find their way in.

## Layout

```text
research/<project>/
├── REPORT.md
├── references.bib
└── vault/
    ├── Home.md
    ├── sources/<citekey>.md
    ├── concepts/<concept-slug>.md
    └── topics/<topic-slug>.md
```

The folder names are fixed; the note names follow the findings. The steps below point to the [`CONVENTIONS.md`](references/CONVENTIONS.md) section and template they need.

## The abstraction ladder

Source notes are the bottom rung, closest to the paper. Concept notes sit above them: an idea, mechanism or finding, with its evidence. Topic notes sit above concepts: a theme, with a short synthesis. `Home.md` is the portal. A source can inform several concepts; the concept and topic chain is a tree. The edges and link directions are in `CONVENTIONS.md` §Hierarchy.

## When this runs

- **During research (preferred).** Write each source note and its bib entry as soon as you read the source. Step 2 happens as you go; Steps 3–4 run at checkpoints (after each research session or every 3–5 sources) and at the end.
- **After research.** Rebuild the source notes from the research record (transcripts, saved pages, notes), then continue from Step 3. Take metadata only from the record, never from memory; mark what it does not contain.
- **With parallel research agents.** Have them return source notes and bib entries only. One agent builds concepts and topics, because structure needs the whole picture; independent agents produce duplicate and clashing concepts.

## Workflow

The templates carry comments with section targets. Delete those comments from every note and report you write.

### 1. Set up

Create the layout and an empty `references.bib`. Record the research question and cutoff for the report's question section; the vault's structure comes from the findings. `Home.md` waits until Step 5, when there is something to say.

**Done when** the layout and empty bibliography exist, and the question and cutoff are recorded.

### 2. Capture sources

One source note per source, written when you read it, using `assets/source-note-template.md`. Before the first note, read `CONVENTIONS.md` §Citation keys, §Frontmatter, and §BibTeX mapping. Add the BibTeX entry at the same time.

- Key = filename = `key` field = BibTeX key.
- Findings are stated in the source's terms, each with a locator.
- In the bib entry, mark missing metadata with `note = {Metadata incomplete: ...}`; in the note, mark the gap in the field. Never guess.
- While research is ongoing, list candidate concepts in the `Concepts` section as plain text. Turn them into wikilinks in Step 3.

**Done when** every source that informs a claim or concept has a note and a bib entry; every finding carries a locator; each note states the finding in the source's terms.

### 3. Build concepts from the findings

Work bottom-up. At each checkpoint and at the end:

1. List the findings across the source notes, one line each.
2. Cluster them by what they share: a mechanism, a result, a method, a condition, or a disagreement.
3. Name each cluster with the **sources' own vocabulary**, as a reader would search for it.
4. Write a concept note (`assets/concept-note-template.md`) for each, with its Evidence links. For the confidence scale, read `CONVENTIONS.md` §Confidence.

Rules:

- A concept is something a reader would want to look up on its own. If you cannot say what it explains in one sentence, merge it.
- Include what the question did not ask about: surprises, adjacent ideas, boundary conditions.
- Give disagreements and method limits their own concepts, or a clear place in a concept's `Limits` section, so tensions are findable.
- A question term that no source supports is a gap for the report, not a vault note.
- Typical concept: 2–6 sources. Single-source concepts are fine when the finding is pivotal or distinctive. Split a concept that makes two separate claims.

**Done when** every source note links to at least one concept; every concept links to at least one source and is named in the sources' vocabulary.

### 4. Group into topics

Group concepts by shared theme in the findings. Use `assets/topic-template.md`. Aim for 2–6 top-level topics with roughly 3–7 child concepts each; past about 8, split into subtopics (`CONVENTIONS.md` §Shape). Each topic gets a short synthesis, not just a list of links.

A concept that fits two topics gets one `parent`, the topic where a reader would look first; link the other in `Related`.

**Done when** every concept and topic has exactly one parent; every parent links to each child; each topic's synthesis is 2–4 sentences that make a claim.

### 5. Wire the graph

Add cross-links that carry a reason:

- `Related` on concepts: siblings, contrasts, and links across topics.
- `Connections` on sources: supports, contradicts, extends.

For link syntax and direction, read `CONVENTIONS.md` §Linking and §Hierarchy.

Write `Home.md` from `assets/home-template.md`: a short paragraph on the question and what the vault found (include the research cutoff), the top-level topics, at most three start-here concepts, and a relative Markdown link to `../REPORT.md` (not a wikilink).

**Done when** every `Related` and `Connections` link states a relation, and `Home.md` has its paragraph and cutoff, top-level topics, at most three start-here concepts, and the report link.

### 6. Test the structure

Before writing the report:

- **Blind-taxonomy test.** Look at the topic and concept names. Could someone have drafted this tree from the question alone, without reading any sources? If yes, it is question-shaped. Re-cluster from the findings.
- **Walk a branch.** Follow the links from `Home` to a topic, a concept, and a source. Each hop should explain why the next note exists. If a hop does not, cut the link or move the note to the branch that explains it.
- **Detail test.** Pick a specific finding from a source. Can you reach it from `Home` in three clicks (four when a topic has subtopics)? If not, flatten the chain or add a start-here link on `Home`.

**Done when** all three tests pass. Step 7 begins after this gate.

### 7. Write the report

Write `REPORT.md` from the vault with `assets/report-template.md`; its comments carry the section targets (delete them in the report). Keep the required sections: TL;DR, The question, What the evidence says, Where the evidence is thin, Reading path, Sources; `Implications` is optional. If the evidence is strong, keep `Where the evidence is thin` and state the weakest claim.

- Reading path: 3–8 concepts in the order a reader needs them, each a relative Markdown link with one line on why it matters; it may cut across topics. `CONVENTIONS.md` §Reading path has the rules.
- Cite every factual claim with `[@key]` or `[@key, p. 4]`; mark your own inference `[synthesis]`; label confidence with the scale in `CONVENTIONS.md` §Confidence.
- Normal Markdown, no wikilinks. Link `vault/Home.md`, every reading-path concept, and every cited source from `Sources`; `CONVENTIONS.md` §Citations in REPORT.md has the syntax. The text must still make sense if no link is followed.
- Never invent a citation or quote. A claim with no source in the vault is a research gap.
- Most reports land at 800–1,200 words. Push detail into the vault.

**Done when** every factual claim has a citation or `[synthesis]`; every evidence heading is a claim; the report reads as an answer without following links.

### 8. Check

Run from this skill's directory:

```bash
python3 scripts/check_report.py /absolute/path/to/research/<project>
```

Fix every `ERROR`. Treat each `WARN` as a question: fix it, or keep it and name it with the reason in the handoff.

Then:

- Read the headings and first sentences only; the argument should be clear.
- Spot-check load-bearing citations (every one in the TL;DR; every one in Implications when present; one per evidence section) against the source note. The checker proves structure, not truth.
- Recheck numbers, names, dates and quotes against the source note, and against `source_file` when it exists.
- Keep credentials, private URLs and personal data out of the report.

**Done when** the checker reports no `ERROR` lines, every warning is either fixed or named in the handoff as deliberate, and the checks above are done.

### 9. Hand off

Deliver `REPORT.md`, `vault/Home.md`, and `references.bib` in whatever way the environment supports. Say what each is for, name the reading path, and list any gaps or kept warnings. Deliver paths and a short handoff; keep the report in its file.

**Done when** all three artifacts are delivered, the reading path is named, and any gaps or kept warnings are listed.
