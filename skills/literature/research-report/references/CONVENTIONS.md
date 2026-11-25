# Conventions

The stable bits the checker and the reader rely on. The project root can vary; these do not.

## Scope

The vault is the research record, built from the findings. It is research-scoped: it can hold more sources and concepts than any one report uses. The report is a view of the vault, written outside it; it is question-shaped, while the vault is findings-shaped. It may cite a subset of the bibliography and link a subset of the concepts.

## Citation keys

Use the same key for the source note filename, the `key` frontmatter field, and the BibTeX entry.

- Pattern: `firstauthorYYYYkeyword`, lowercase ASCII, no spaces or punctuation: `vaswani2017attention`.
- First author's surname, transliterated to ASCII; `et al.` does not change the key.
- Non-paper source: `publisherYYYYkeyword` or `siteYYYYkeyword`: `openai2024gpt4`, `nist2023airmf`.
- Disambiguate with a title keyword first (`smith2024attention` vs `smith2024efficiency`); use `a`/`b` only if the keyword still collides.
- Keep keys stable once notes exist. Renaming a key means renaming the note, the frontmatter field, and the BibTeX entry.

## Frontmatter

Every note starts with YAML frontmatter. Metadata fields are required when the source provides them; mark genuine gaps in the field. `parent` is always required on concept and topic notes.

| Note | Required |
|---|---|
| Source | `key`, `type: source`, `source_type`, `entry_type`, `title`, `authors`, `year`, `tags`, `confidence` |
| Concept | `title`, `type: concept`, `parent`, `tags`, `confidence`, `status` |
| Topic | `title`, `type: topic`, `parent`, `tags` |
| Home | `title`, `type: home`, `tags` |

Source fields:

```yaml
---
key: vaswani2017attention
type: source
source_type: paper        # paper | book | report | web | docs | talk | dataset
entry_type: inproceedings # article | inproceedings | book | misc
title: "Attention Is All You Need"
authors:
  - "Vaswani, Ashish"
  - "Shazeer, Noam"
year: 2017
venue: "Advances in Neural Information Processing Systems"
volume: "30"
pages: "5998--6008"
doi: "10.48550/arXiv.1706.03762"
url: "https://arxiv.org/abs/1706.03762"
accessed: 2026-10-27
source_file: ""           # optional: local PDF or document path
tags:
  - research/transformer-efficiency
  - source/paper
confidence: high
---
```

Concept fields:

```yaml
---
title: "Self-attention"
type: concept
parent: "[[transformer-efficiency|Transformer efficiency]]"
aliases:
  - "self attention"
tags:
  - research/transformer-efficiency
  - concept
confidence: high
status: solid            # seed | developing | solid
---
```

Topic fields:

```yaml
---
title: "Transformer efficiency"
type: topic
parent: "[[Home]]"
tags:
  - research/transformer-efficiency
  - topic
---
```

Home fields:

```yaml
---
title: "Transformer efficiency — Home"
type: home
tags:
  - research/transformer-efficiency
  - home
---
```

## Report frontmatter

`REPORT.md` is outside the vault. It carries `title`, `type: report`, and `date`; it has no `parent` and is not part of the ladder.

## Hierarchy

The hierarchy is the abstraction ladder of notes, not a single index. Each concept and topic has exactly one `parent`; parent notes link down to their children. The report is outside this graph.

```text
Home
└── transformer-efficiency (topic)
    ├── self-attention (concept)
    │   └── vaswani2017attention (source)
    └── sparse-attention (concept)
        └── child2019sparse (source)
```

- **Source → concept:** the source note's `Concepts` section links to the concepts it informs.
- **Concept → source:** the concept note's `Evidence` section links to the sources that support it.
- **Concept → parent:** `parent` points to a topic, or to a broader concept for a sub-concept. Repeat it as a visible `Parent:` line in the body.
- **Topic → parent:** `parent` points to a broader topic, or to `Home` when the topic is top-level. Repeat it as a visible `Parent:` line.
- **Concept → children:** a broader concept's `Sub-concepts` section links down to its child concepts.
- **Topic → children:** the topic note's `Core concepts` and `Subtopics` sections link down.
- **Topic → sources:** keep direct source links out of topics. Evidence attaches at the concept level, so the graph stays `source → concept → topic`.
- **Home → top-level topics:** `Home.md` is the portal: it links to the top-level topics and at most three start-here concepts, never to sources. Keep it under a dozen links; the checker warns when Home grows into an index.
- `parent` is the single hierarchical edge. Put sibling and cross-topic links in `Related`, not in `parent`.
- Parent notes link down; children link up. Both directions make the hierarchy visible in the graph and navigable in the files.
- A topic note is a real note: it needs a short synthesis, not just a list of links.

## Confidence

Confidence describes the claim, not the source's prestige:

- `high` — multiple independent primary sources, a direct measurement, or a result replicated across settings.
- `medium` — one solid primary source, or indirect evidence with a clear chain.
- `low` — a single anecdote, an unreviewed preprint, a claim the sources disagree on, or your inference.

On concept notes and in the report, the scale above applies to the claim. On a source note, `confidence` is how far its extracted findings can be trusted: the source's quality and how directly you read it. A high-confidence source can carry a low-confidence claim.

## Shape

The checker verifies structure; these targets keep the graph worth walking.

- 2-6 top-level topics. A single topic usually means the vault mirrors the question.
- About 3-7 child concepts per topic. Past about 8, split into subtopics.
- Concepts are named in the sources' vocabulary, not the question's. Include ideas the question never mentioned.
- Disagreements and method limits are findable: their own concept, or a clear `Limits` entry.
- Every `Related` and `Connections` link states a relation.

## Linking

- Link target = file basename, no extension: `[[self-attention|self-attention]]`, `[[vaswani2017attention|Vaswani et al. (2017)]]`.
- Link on the first meaningful mention, not every mention.
- A link in a list carries a reason: `[[self-attention]] — the mechanism that lets each token weigh every other token.` A bare link is a dead end.
- Source notes link up to the concepts they inform. Concept notes link to their evidence and their parent. Topic notes link to their children and their parent.
- Every note is reachable from `Home.md` through the hierarchy. No orphans.
- Within the vault, use wikilinks. Link to files outside the vault (the report, the bibliography) with relative Markdown links. Web links are URLs.
- Link the report from `Home.md` with a Markdown link, not a wikilink, so it stays out of the graph.
- A note that only lists links is a table of contents; give it a short synthesis and a clear place in the hierarchy.

## Reading path

The report's `## Reading path` section is the guided tour: 3–8 focus concepts in order, each a relative Markdown link to a concept note. The reading path is the report's selection from the vault; the checker does not require every vault concept to appear.

## Citations in REPORT.md

`REPORT.md` is outside the vault and must stand alone.

- Use `[@key]`, `[@key, p. 4]`, or `[@key1; @key2]`.
- Use a relative Markdown link for a vault note: `[Self-attention](vault/concepts/self-attention.md)`.
- No `[[wikilinks]]` in the report.
- Every cited key must exist in `references.bib`.
- Link every reading-path concept and the vault's `Home.md`; other vault links are optional.
- Link every cited source from the `Sources` section so the reader can reach the evidence.
- The prose must still make sense if the reader never follows the links.
- The report may cite only a subset of the bibliography; the vault can hold further reading.

## BibTeX mapping

The bibliography belongs to the research record, not the report.

| `entry_type` | Use for | Required fields |
|---|---|---|
| `article` | journal paper | author, title, journal, year |
| `inproceedings` | conference paper | author, title, booktitle, year |
| `book` | book or monograph | author/editor, title, publisher, year |
| `misc` | preprint, web page, docs, talk, dataset | title, year, url/howpublished |

- `venue` becomes `journal` or `booktitle`; `publisher` for books.
- Authors are joined with ` and `.
- Wrap titles in braces to preserve capitalization.
- Escape LaTeX specials (`&`, `%`, `$`, `#`, `_`, `{`, `}`, `~`, `^`, `\`) in text fields. Keep URLs raw inside `url = {...}`.
- For web sources, add `urldate = {YYYY-MM-DD}` from `accessed`.
- Missing metadata: keep the fields you have and add `note = {Metadata incomplete: missing ...}`.

Example entry:

```bibtex
@inproceedings{vaswani2017attention,
  author    = {Vaswani, Ashish and Shazeer, Noam and others},
  title     = {Attention Is All You Need},
  booktitle = {Advances in Neural Information Processing Systems},
  volume    = {30},
  pages     = {5998--6008},
  year      = {2017},
  doi       = {10.48550/arXiv.1706.03762},
  url       = {https://arxiv.org/abs/1706.03762}
}
```
