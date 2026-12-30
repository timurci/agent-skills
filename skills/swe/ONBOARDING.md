# Personal Software Factory — Onboarding

The `swe/` skills coordinate through a gitignored **`.work/`** folder so every phase boundary crosses `/new` (fresh context)—including `execute → verify` and `verify → execute`. All `.work/` contents are transient run state or backlog evidence, never permanent repository truth.

## Workflow map

```mermaid
flowchart TD
  U[User intent] --> P[plan]
  P <-.->|revisit| MP[(memory/plan.md)]
  P -.->|approved prose| PP[AGENTS.md / GLOSSARY / ADRs]
  P -->|spec| E[execute]
  E -->|READY_FOR_VERIFY| V[verify]
  E -->|NO_OP| N[Stop]
  E -->|PLAN_REQUIRED| P
  V -->|CHANGES_REQUIRED: impl miss| E
  V -->|CHANGES_REQUIRED: spec gap| P
  V -->|APPROVED| D[User: squash & commit or keep passes]
  V -.->|patterns| L[(ledger/patterns.md)]
  L <-.-> H[harden]
  H -->|approved prose| PP
  H -.->|else: spec| E
  A[audit] -->|approved prose| PP
  A -.->|else: spec| E
```

## The 5 skills

| Skill | Role | When | Subagent profiles (`agents/`) |
| :--- | :--- | :--- | :--- |
| **`/skill:plan`** | Upstream Planner | New feature, fuzzy change, or explicit revisit/continuation | `option-researcher` (parallel trade-off research, optional) |
| **`/skill:execute`** | Execution Orchestrator | After `plan` (or `verify` `CHANGES_REQUIRED`) | `test-writer`, `implementer` (sequential, strict separation) |
| **`/skill:verify`** | Verification Orchestrator | Before committing or merging | `spec-breaker`, `arch-proof-auditor` (parallel, read-only) |
| **`/skill:harden`** | Guardrail & Prose Designer | Periodically when ledger has patterns, friction is quoted, or no single full gate exists | None (orchestrator-only) |
| **`/skill:audit`** | Repository Auditor | Periodically outside feature work | `arch-weeds-auditor`, `prose-guardrails-auditor` (parallel, read-only) |

## `.work/` artifact ownership

| Path | Writer(s) | Reader(s) | Lifetime | Schema |
| :--- | :--- | :--- | :--- | :--- |
| `.work/handoff/spec.md` | `plan`, `audit`, `harden` | `execute`, `verify`, `plan` (revisit) | Current iteration | `shared/contracts/spec-template.md` |
| `.work/handoff/evidence.md` | `execute` | `verify`, `execute` (rework), `plan` (revisit on `PLAN_REQUIRED`) | Current iteration | `shared/contracts/evidence-template.md` |
| `.work/handoff/verdict.md` | `verify` | Human, `execute` (rework), `verify` (rework), `plan` (revisit from `verify`) | Current iteration | `shared/contracts/verdict-template.md` |
| `.work/memory/plan.md` | `plan` | `plan` (explicit revisit only) | Current iteration | `shared/contracts/memory-template.md` |
| `.work/ledger/patterns.md` | `verify` (append/merge), `harden` (consume/prune) | `harden` | Cross-iteration transient backlog | `shared/contracts/patterns-template.md` |
| `.work/run/passes.jsonl` | `work.sh` only | `work.sh` only | Current iteration | Managed via `work.sh help` / `work.sh status` |
| `.work/scripts/` | `execute` | `execute`, `verify` | Current iteration | Task-specific self-asserting proof scripts |
| `.work/tmp/` | Active skill | Active skill | Single turn (cleaned on exit) | Ephemeral scratch |

For operational rules (`init` timing, preflight gates, rework/revisit mechanics), see each skill's `SKILL.md` and `shared/modes/`. For philosophy and authoring rules, see [`PRINCIPLES.md`](PRINCIPLES.md) and [`WRITING.md`](WRITING.md).

## Symlinking into `~/.agents/skills/`

Each skill directory contains committed relative symlinks under `references/`, `modes/`, and `scripts/` pointing only to the files it uses under `shared/`. Link each skill directory individually into `~/.agents/skills/` (e.g., `~/.agents/skills/execute → skills/swe/execute`); every `$SKILL/...` path resolves inside that skill without linking `shared/`.

Run the interactive installer to link the five skills (`plan`, `execute`, `verify`, `harden`, `audit`) into `~/.agents/skills/`:

```bash
./skills/swe/setup-symlinks.sh
```

The installer previews the links, allows a custom target path (default `~/.agents/skills/`), asks for confirmation, and aborts without creating anything if the target exists but is not a directory or any of the five skill link paths already exists.

After moving, adding, or deleting suite files, validate with:

```bash
./skills/swe/test/run.sh   # structure checks (symlinks, refs, isolation) and script checks (syntax, work.sh)
```
