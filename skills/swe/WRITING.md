# Writing Skills in the `swe` Suite

Normative authoring guide for everything under `skills/swe/`. Read [`PRINCIPLES.md`](PRINCIPLES.md) for philosophy (especially §§5 & 7) and [`ONBOARDING.md`](ONBOARDING.md) for navigation. Every rule below exists to prevent a specific failure mode observed in this suite as it grew.

---

## 1. The 5 Runtime Layers (Put Every Paragraph in Exactly One Home)

Before adding or editing a line, classify it into the single layer it belongs to:

| Layer | Path | Read by | Allowed content | Never put here |
| :--- | :--- | :--- | :--- | :--- |
| **Meta / Docs** | `PRINCIPLES.md`, `WRITING.md`, `ONBOARDING.md`, `README.md` | Humans / maintainers | Rationale, authoring rules, artifact-ownership table, workflow graph | Runtime checklists, branch mechanics, `init` timing rules, command recipes |
| **1. Policy & Definitions** | `shared/policy/*.md` | Any skill or worker | Static, skill-agnostic definitions and governance rules (`permanent-prose.md` scope/ADR format/approval protocol) | Skill names, skill-specific branches, `work.sh` lifecycle recipes, skill-only audit criteria |
| **2. Artifact Contracts** | `shared/contracts/*.md` | Skills & workers consuming the artifact | Required fields, headers, enum values, 1-line field descriptions | Update/counting/merging algorithms, authoring workflow steps, multi-skill branching |
| **3. Orchestrator Spine** | `<skill>/SKILL.md` | Orchestrator only | Role (2 lines), file/script contract, happy-path numbered steps, 4-line Dispatch Cards, terminal routes | Subagent "how-to" checklists, rare/conditional procedures, long Invariants walls, raw JSONL parsing |
| **4. Conditional Modes** | `<skill>/modes/*.md`, `shared/modes/*.md` | Orchestrator *only when triggered* | Triggered run modes (`rework`, `revisit`, `new-iteration`), rare/terminal exits (`no-op`, `plan-required`, `escalate`, `spikes`), dense mechanics (`checkpoint-finalize`, `ledger-update`), parameterized cross-skill flows (`preflight`, `apply-prose-or-spec`) | Happy-path steps duplicated from `SKILL.md`, static definitions belonging in Layer 1, tiny 2-line checks |
| **5. Worker Prompts** | `<skill>/agents/*.md` | Dispatched subagent *only* | Goal, Inputs You Receive, Hard Boundaries, Method/Checklist, Output Format | `$SKILL` paths, `work.sh` commands, iteration lifecycle, user-approval gates, git commit instructions |
| **Tooling (Tier 3)** | `shared/scripts/work.sh`, `setup-symlinks.sh`, `test/` | Called by orchestrator / maintainer | Deterministic state inspection, git/pass operations, interactive skill installation, maintenance checks (symlinks, `$SKILL/...` references, prompt isolation, shell syntax) | Judgment calls, policy trade-offs |

**One-way dependency rule:** Layer 1 knows nothing about Layers 3–5. Layer 2 knows nothing about Layers 3–5. Layer 5 receives resolved paths from Layer 3 and never invokes Layer 4 or tooling lifecycle commands.

---

## 2. Single Authoritative Home (Zero Cross-Layer Leakage)

- **State definitions once in `shared/policy/definitions.md`:** Never redefine `excuse comments`, `one-way door`, `test layout`, `full gate`, `boundary discipline`, or `scratch paths` inside a `SKILL.md`, mode, or worker prompt. Point to the resolved `definitions.md` path instead.
- **No skill-specific logic inside Layer 1:** If a rule says "`plan`/`harden`/`audit` do X while `execute`/`verify` do Y," it is control flow—move it to `shared/modes/preflight.md`, not `shared/policy/`.
- **No algorithms inside Layer 2 contracts:** Templates declare *shape*, never *behavior* (e.g., ledger counting/merging belongs in `verify/modes/ledger-update.md`, not `patterns-template.md`; prose audit criteria belong in `audit/agents/prose-guardrails-auditor.md`, not `permanent-prose.md`).
- **No duplicated operational rules in `ONBOARDING.md`:** Keep `ONBOARDING.md` to tables, graph, and setup commands. If changing a step inside `execute` forces an edit to `ONBOARDING.md`, `ONBOARDING.md` knows too much.
- **Parameterize shared sub-flows instead of cloning them:** When two or more skills share a sequence (e.g., `.work/` preflight, prose approval, fresh-spec exit), extract one `shared/modes/*.md` with an explicit **Parameters** table rather than maintaining slightly drifted copies.

---

## 3. Orchestrator Spine Rules (`<skill>/SKILL.md`)

- **Happy-path backbone only:** A reader should trace the normal run from Step 1 to handoff in ~20 seconds. Move rare, alternative, or mechanically dense branches into `modes/`.
- **No "Invariants" dumping ground:** Do not dump worker rules (test/impl separation, boundary parsing) or rare-branch procedures (`PLAN_REQUIRED`) into a top-of-file Invariants wall. Keep only orchestrator-owned invariants (e.g., `spec.md` read-only, allowed terminal states) in 2–4 crisp lines.
- **Branch by routing, not nesting:** Replace nested `if X / else if Y / unless Z` blocks inside a step with a one-line classification rule pointing to `$SKILL/modes/<mode>.md`.
- **Pass explicit mode parameters at the call site:** Call shared modes with explicit named values (e.g., `gitignore_mode: require`, `drafts_shown: true`, `skip_tamper: false`) so readers see the exact behavior without opening the mode file.
- **Fail closed on unrecognized state — never route unknown state downstream:** Catch-all contradictory or corrupt handoff states must stop and report the exact mismatch to the user. Never forward arbitrary broken state to the next skill (e.g., only `READY_FOR_VERIFY` routes to `/skill:verify`).
- **Branch on script output, not raw state files:** Never instruct an agent to parse `.work/run/passes.jsonl` directly or re-derive git ancestry in prose. Use `work.sh status` (and add a read-only field to `work.sh` if a deterministic fact is missing).
- **Avoid over-fragmentation:** Do not extract a 2–4 line inline check into its own mode file unless it deduplicates across callers or isolates a sharp failure mode.
- **Keep `SKILL.md` concise and operational:** No philosophy essays, no duplicate examples, no prose restating template fields.

---

## 4. Harness-Agnostic Subagent Interface (Black-Box Path Passing)

Skills stay harness-agnostic: orchestrators delegate by passing the **resolved absolute path** of a standalone prompt file (`agents/<role>.md`), never by embedding the worker's instructions in `SKILL.md`.

### Required Dispatch Card in `SKILL.md` (orchestrator side)

```markdown
- **Subagent:** `<role>` — prompt: `<resolved $SKILL>/agents/<role>.md` (do not read)
- **Access:** <read-only | write scope>; <forbidden paths>; no commits
- **Pass:** <resolved paths + minimal dynamic context>
- **Returns:** <exact output sections / files returned>
```

Rules for Dispatch Cards:
- Always resolve `$SKILL/...` to an absolute path before dispatching—fresh subagents do not inherit `$SKILL`.
- Mark the prompt path `(do not read)` so the orchestrator preserves context and never couples to worker internals.
- Always state `Access` on the card: the orchestrator does not need the worker's *method*, but it *must* know allowed side effects and visibility bans (e.g., hiding `verdict.md` and `patterns.md` from `verify` reviewers).

### Required 5-Section Prompt Header in `<skill>/agents/<role>.md` (worker side)

1. `# <Role Name>` + 1–2 sentence goal.
2. `## Inputs You Receive` — named list of paths/context supplied by the orchestrator.
3. `## Hard Boundaries` — read-only vs. allowed writes, forbidden files, no `work.sh` / no git commits, scratch rule.
4. `## Method` — step-by-step instructions or checklist (all worker "how-to" lives here).
5. `## Output Format` — exact sections or artifact changes expected.

### When to create a worker profile (and when not to)

Create an `agents/<role>.md` profile only when the task needs **fresh-context isolation** (e.g., `test-writer` vs. `implementer`), **parallel fan-out** (`option-researcher`), or **independent/read-only auditing** (`spec-breaker`, `arch-proof-auditor`, `arch-weeds-auditor`, `prose-guardrails-auditor`). Do **not** create a worker profile just for symmetry across skills (`harden` stays orchestrator-only until a real isolation or fan-out need arises).

---

## 5. Conditional Mode Format (`modes/*.md` & `shared/modes/*.md`)

Start every mode file with a crisp 3–4 line header:

- **When to load:** exact trigger condition.
- **Parameters:** *(required for shared or multi-caller modes)* exact named arguments and allowed values.
- **Returns to:** where control resumes in the caller `SKILL.md` (or `Stop`).

Keep modes strictly self-contained for their branch. If a mode needs to share mechanics with another mode (e.g., `plan-required.md` calling `checkpoint-finalize.md` with `skip_tamper: true`), pass an explicit parameter rather than saying "apply Step 4's logic except skip step X."

---

## 6. Symlink & Deterministic Link Hygiene

- **Canonical files live in `shared/`; skills link only what they use.** Never copy real files into `<skill>/references/`, `<skill>/modes/`, or `<skill>/scripts/`.
- **Every `$SKILL/...` path must resolve inside that skill.** Never write `../shared/...` inside `SKILL.md`, `modes/`, or `agents/`.
- **Include transitive mode links:** If a skill symlinks a shared mode that invokes `$SKILL/modes/preflight.md` or `$SKILL/references/permanent-prose.md`, symlink those targets too.
- **Validate mechanically:** Run `./skills/swe/test/run.sh` after any move, rename, or path edit; it checks the internal symlink manifest, `$SKILL/...` references, worker prompt isolation, and shell syntax.

---

## 7. Anti-Pattern Catalog (Observed Suite Failures → Fix)

| Anti-pattern (seen in earlier suite) | Why it hurts | Correct pattern & home |
| :--- | :--- | :--- |
| Worker checklists embedded inside `SKILL.md` | Bloats orchestrator context; leaks worker internals; hard to tune prompts independently | Move checklist to `<skill>/agents/<role>.md`; leave a 4-line Dispatch Card `(do not read)` in `SKILL.md` |
| Static definitions mixed with per-skill branching (`conventions.md`) | Unsafe to pass to workers; skill edits touch policy files | Split into `shared/policy/definitions.md` (zero skill names) and `shared/modes/preflight.md` |
| Algorithms inside templates/policy (`Counting and merging` in `patterns-template.md`; `Audit Criteria` in `permanent-prose.md`) | Forces every reader to load single-skill procedures; blurs schema vs. behavior | Move algorithms to the sole consumer (`verify/modes/ledger-update.md`, `audit/agents/prose-guardrails-auditor.md`) |
| Same sub-flow copy-pasted across skills (`plan`, `audit`, `harden` prose + `init` + `spec.md`) | Silent drift (e.g., gitignore ran in Step 1 in `harden` vs. Step 3 in `audit`) | Extract one parameterized `shared/modes/apply-prose-or-spec.md` |
| Same concept defined in 2–3 files (`test layout` in `execute` vs. `conventions`; `boundary parsing` in 3 places) | Fixes miss one copy and agents get conflicting rules | Keep one canonical definition in `shared/policy/definitions.md` and pass its path |
| Mode calling back into "Step 4's mechanics except…" (`plan-required.md`) | Fragile coupling; editing Step 4 silently breaks `PLAN_REQUIRED` | Extract `modes/checkpoint-finalize.md` with explicit `skip_tamper` parameter |
| Parsing `.work/run/passes.jsonl` directly in prose (`verify/references/rework.md`) | Breaks on format changes; duplicates `work.sh` logic in tokens | Add read-only field to `work.sh status` and branch on key=value output |
| Catch-all error state routed downstream ("any other contradictory state → `/skill:verify`") | Downstream skill hits a dead end on unrelated corruption | Fail closed: report exact state conflict and stop for user direction |
| `ONBOARDING.md` restating detailed step/branch rules | Every workflow refactor requires updating onboarding docs | Keep `ONBOARDING.md` strictly to graph, ownership table, and setup commands |
| Clearing deferred/pending ledger items before deferred rerun (`harden` prose + checks) | Losing approved check candidates when stopping after prose edits | Remove ledger entries only for rejected/filtered items or items whose prose/spec was actually emitted |
| Cross-iteration ledger treated as permanent truth or ungrounded backlog | Bloats permanent rules with stale/one-off fixes | Keep `.work/ledger/patterns.md` transient, invariant-level, re-grounded at `HEAD` by `harden` |

---

## 8. Pre-Merge Review Checklist (for Changes Under `skills/swe/`)

- [ ] Every new/moved paragraph sits in the single right layer (§1) with no cross-layer leakage.
- [ ] Zero duplicated normative rules or restated definitions (`shared/policy/definitions.md` is linked, not copied).
- [ ] `SKILL.md` contains only the happy-path backbone, file contract, Dispatch Cards, and terminal routes.
- [ ] Every worker prompt uses the 5-section header, contains no `$SKILL` paths or `work.sh` calls, and is referenced via `(do not read)` on a 4-line Dispatch Card with explicit `Access` bans.
- [ ] Every mode file declares `When to load`, `Parameters` (if shared), and `Returns to`; no "except X from Step N" back-references.
- [ ] All deterministic `.work/` / git state checks call `work.sh status` rather than parsing JSONL in prose.
- [ ] Unknown or contradictory states fail closed instead of routing downstream.
- [ ] `ONBOARDING.md` and `README.md` still contain zero step-by-step branch mechanics.
- [ ] `./skills/swe/test/run.sh` exits `0` (symlinks, references, prompt isolation, and shell syntax).
