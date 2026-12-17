# Agent Skills

This repository is a collection of custom agent skills.

Skills live under `skills/` and are grouped into domain directories. Each skill
follows the standard layout:

```text
skills/
├── comprehension/
│   └── skill-name/
│       └── SKILL.md
├── literature/
│   └── skill-name/
│       ├── SKILL.md
│       └── references/
├── swe/
│   ├── PRINCIPLES.md
│   ├── ONBOARDING.md
│   ├── swe-references/
│   └── skill-name/
│       └── SKILL.md
└── stale/
```

## Comprehension

- `skills/comprehension/onboard` - concise, evidence-backed repository orientation followed by user-led, targeted answers; read-only and independent of any implementation workflow.

## Literature

- `skills/literature/research-report` - build an Obsidian vault (Home → topics → concepts → sources) and a short skim-first `REPORT.md` from research findings, so the reader can jump to specific ideas instead of reading a long write-up.

## Software engineering

A five-skill software factory that flows work through a gitignored `.work/` folder: per-task
handoff artifacts in `.work/handoff/` (`spec.md` / `intent.md` → `evidence.md` → `verdict.md`),
compact phase memory in `.work/memory/`, and a cross-task ledger in
`.work/ledger/harden-candidates.md` that persists across resets. Mechanical state, snapshot,
diff, lint, and ledger helpers live as POSIX `sh` scripts under `skills/swe/swe-references/bin/`.
Read
[`skills/swe/PRINCIPLES.md`](skills/swe/PRINCIPLES.md) for the underlying philosophy,
[`skills/swe/WRITING.md`](skills/swe/WRITING.md) for non-obvious writing guidelines, and
[`skills/swe/ONBOARDING.md`](skills/swe/ONBOARDING.md) for the end-to-end workflow.

- `skills/swe/spec` - interview to resolve ambiguity, align on project calibration and module seams, and write an execution blueprint to `.work/handoff/spec.md`.
- `skills/swe/execute` - autonomously implement `.work/handoff/spec.md` (or a direct bug task, writing `intent.md` for spec-less work) slice-by-slice with Red-Green proof, writing `.work/handoff/evidence.md`.
- `skills/swe/verify` - spawn fresh-context subagents to review the diff against `.work/handoff/spec.md` (or `intent.md`) and architecture standards, prove bugs, produce the **Verification Verdict** in `.work/handoff/verdict.md`, and record recurring mistake patterns in the cross-task ledger `.work/ledger/harden-candidates.md`.
- `skills/swe/harden` - revalidate the ledger against `HEAD` and implement user-approved prevention through executable guardrails, or route larger work to `intent.md` → `execute` → `verify`.
- `skills/swe/audit` - standalone periodic repository health audit covering architecture, patterns, permanent prose, and guardrails; re-verifies findings against `HEAD` and routes architectural refactors to a spec and guardrail-only patterns to the ledger.

## Stale

Skills under `skills/stale/` are retired but kept for reference. They are not part of
the active set. Revive one by moving it into the matching domain directory.

- `agents-md-writer` - guidance for creating, reviewing, and improving `AGENTS.md` files for AI coding agents.
- `ai-architecture` - domain-driven design and clean/hexagonal architecture for LLM-based Python systems: layering, ports, adapters, use-case boundaries, and the `RAGService` monolith smell.
- `brainstorm` - a process for open-ended or uncertain problems.
- `change-intent` - a short note stating the intent behind a session's changes, so a reviewer can judge the diff against the request.
- `commit-staged` - commit the currently staged files with a conventional commit message.
- `eval-driven-design` - specify success before building: criteria, metrics, suites, pass rules, and reporting for non-deterministic systems.
- `python-tdd` - test-driven development for Python changes: writing the test first, reproducing a bug with a test, and deciding whether a change needs tests.
- `review-additions` - review a diff for net-new material that isn't needed, and say what to delete, reuse, inline, or shrink.
- `visual-explainer` - a topic, dataset, or paper turned into a designed visual page: an infographic, one-pager, or multi-section explainer.

## Navigation

Open a skill's `SKILL.md` for its main instructions. Supporting material that should only be loaded when relevant lives in that skill's `references/`, `scripts/`, or `assets/` directories.
