# Personal Software Factory — Onboarding & Workflow Guide

This guide explains how to use the **5 single-responsibility skills** in this `swe/` folder to ship production software without **YOLO vibe-coding** (unverified code) and without **babysitting every step or reading diffs line-by-line**.

---

## 1. The Core Idea in 30 Seconds

Instead of one long, messy chat session where the agent tries to plan, code, review, and invent rules all at once (which causes context blindness and sloppy shortcuts), each skill does **one focused job**.

The skills pass work to each other through a temporary, gitignored folder in your repository called **`.work/`**:
- **`.work/spec.md`** — The blueprint for the current task (written by `spec`, read by `execute` and `verify`).
- **`.work/evidence.md`** — The receipts proving the change works (written by `execute`, graded by `verify`).
- **`.work/review-findings.md`** — Any bugs, architectural violations, or bad habits caught during review (written by `verify`, used by `harden` to build permanent guardrails).

Because everything is saved in `.work/`, you can run **`/new`** (clear context window) between steps so every agent starts with a sharp, fresh brain.

---

## 2. Quick Comparison of the 5 Skills

| Skill | Role / Analogy | When do you run it? | What does it read? | What does it produce? | Writes app code? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`/skill:spec`** | **The Architect & Blueprint Writer** | At the **start** of any new feature or fuzzy change. | Your prompt + existing codebase (`GLOSSARY.md`, `docs/adr/`). | Interviews you 1 question at a time → updates `GLOSSARY.md` / `docs/adr/` → writes **`.work/spec.md`**. | **No** (Zero app code) |
| **`/skill:execute`** | **The Autonomous Builder** | Once `.work/spec.md` is ready, after `verify` flags `CHANGES_REQUIRED`, or directly for an obvious small bug. | **`.work/spec.md`** + **`.work/review-findings.md`** (if present). | Working code + tests + runtime proof receipts in **`.work/evidence.md`** (or `NO_OP` if a bug can't be reproduced). | **Yes** (Autonomous Red → Green slices) |
| **`/skill:verify`** | **The QA Inspector** *(Grades today's change)* | After `execute` finishes, **before** you commit or merge. | `git diff` + **`.work/spec.md`** + **`.work/evidence.md`**. | Spawns 2 fresh-context subagents → appends a **60-Second Approval Verdict** to `.work/evidence.md` + writes **`.work/review-findings.md`**. | **No** (Inspects & tries to break the diff) |
| **`/skill:harden`** | **The Factory Tooling Engineer** *(Upgrades tomorrow's line)* | **Only when needed**—after `verify` caught a bad habit or the agent struggled. | **`.work/review-findings.md`** + repo check scripts (`Makefile`, `package.json`). | Adds a deterministic check (type constraint, linter rule, or 20-line check script with a self-fixing error message) wired into your check command. | **Tooling / checks only** (+ cleans old violations) |
| **`/skill:arch-audit`** | **The Codebase Gardener** *(Periodic health check)* | **Occasionally** (e.g., weekly or when a repo feels messy), outside daily feature work. | The whole repository structure, imports, and `docs/adr/`. | Ranks the top 3–4 tangled/shallow modules with ASCII diagrams → writes your chosen cleanup target to **`.work/spec.md`**. | **No** (Hands off to `execute`) |

---

## 3. Typical Day-to-Day Workflows

### Workflow A: Building a Feature (The Standard Loop)

1. **Plan & Align (`spec`)**
   ```text
   /skill:spec Add webhook signature verification and retry logic for Stripe events
   ```
   - The agent silently reads your repo first, then asks you **one question at a time** (with its recommended answer in plain English) until the design and module boundaries are clear.
   - It updates `GLOSSARY.md` if you introduced new domain terms, adds a 1-page ADR in `docs/adr/` *only* if you made a hard-to-reverse decision, and saves the step-by-step blueprint to **`.work/spec.md`**.

2. **Build Autonomously (`execute`)**
   - *(Optional but recommended)* Run `/new` to give the coder a clean context window.
   ```text
   /skill:execute
   ```
   - The agent reads `.work/spec.md` and works through each slice without interrupting you: writing the failing seam test first (**Red**), writing the implementation (**Green**), running the real app/CLI, and saving the before/after logs into **`.work/evidence.md`**.

3. **Inspect Without Reading Every Line (`verify`)**
   ```text
   /skill:verify
   ```
   - Launches two isolated reviewer subagents in parallel:
     - **Subagent 1 (Behavior Breaker):** Verifies every requirement in `.work/spec.md`, checks that the coder didn't cheat on tests, and tries to break edge cases.
     - **Subagent 2 (Architecture Auditor):** Checks module boundaries, ADRs, glossary naming, and flags any excuse comments (`// hack for timing`).
   - You read **Section 5 of `.work/evidence.md`** (takes ~60 seconds):
     - If **`APPROVED`**, commit/merge and delete `.work/`.
     - If **`CHANGES_REQUIRED`**, run `/skill:execute` to fix the blocking findings in `.work/review-findings.md`, then re-run `/skill:verify`.

4. **Lock In Lessons (`harden` — Optional)**
   - If `verify` flagged a mechanical mistake (e.g., *"The coder imported `src/db/` inside `src/ui/`"*), run:
   ```text
   /skill:harden
   ```
   - The agent proposes a small check script or linter rule (whose error message tells future agents how to fix it) and wires it into your test/check command so no agent ever repeats that mistake.

---

### Workflow B: Fixing a Bug (Fast Path)

If a bug is already clear, you don't need `/skill:spec`:
1. Run `/skill:execute Fix the crash when parsing empty CSV files in the importer`
   - The agent **must** first reproduce the crash ("Before — Red"). If it cannot trigger the bug, it stops and reports **`NO_OP`** instead of inventing fake code.
   - Once reproduced, it fixes the root cause, captures the passing run ("After — Green"), and writes `.work/evidence.md`.
2. Run `/skill:verify` to confirm the fix and check blast radius.

---

### Workflow C: Periodic Cleanup ("Gardening")

When you've shipped several features and want to make sure the architecture hasn't drifted into spaghetti:
1. Run `/skill:arch-audit`
   - The agent scans for shallow wrapper files, leaky imports across layers, duplicated helpers, and excuse comments.
   - It shows you 3–4 high-impact cleanup candidates in plain English with ASCII before/after boundary diagrams.
2. Pick the candidate you like → `arch-audit` writes the refactoring plan to `.work/spec.md`.
3. Run `/new` → `/skill:execute` → `/skill:verify` → `/skill:harden`.

---

## 4. What Permanent Files Live in Your Git Repo?

Your Git history stays clean. Only lightweight documentation structures are ever committed to Git:

1. **`AGENTS.md` (<100 lines):** Strictly a short map/table of contents (how to run your check command, where top-level folders live). Never a giant wall of rules.
2. **`GLOSSARY.md`:** A concise dictionary of your project's domain nouns and verbs so you and the agent always name files, types, and functions consistently.
3. **`docs/adr/`:** Short 1-page Architecture Decision Records *only* for hard-to-reverse structural choices.
4. **`CODING_STANDARDS.md` *(Optional — Tier 4 last resort)*:** Only for genuine semantic judgment calls that no type constraint, linter rule, or check script can enforce mechanically.

Everything else (`.work/spec.md`, `.work/evidence.md`, `.work/review-findings.md`) stays in `.work/` (gitignored) and disappears when the task is done.
