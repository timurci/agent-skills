# Personal Software Factory — Onboarding & Workflow Guide

This guide explains how to use the **5 single-responsibility skills** in this `swe/` folder to ship production software without **YOLO vibe-coding** (unverified code) and without **babysitting every step or reading diffs line-by-line**.

---

## 1. The Core Idea in 30 Seconds

Instead of one long, messy chat session where the agent tries to plan, code, review, and invent rules all at once (which causes context blindness and sloppy shortcuts), each skill does **one focused job**.

The skills pass work to each other through a temporary, gitignored folder in your repository called **`.work/`**:
- **`.work/spec.md`** — The blueprint for the current task (written by `spec` or `arch-audit`, or drafted by `execute` for a direct bug/refactor task; read by `execute` and `verify`).
- **`.work/evidence.md`** — The receipts proving the change works (written by `execute`, graded by `verify`).
- **`.work/review-findings.md`** — Current blocking issues and cleanup for the next implementation pass (written by `verify`, consumed by `execute`).
- **`.work/harden-candidates.md`** — Accumulated patterns that might deserve permanent prevention (written by `verify`, evaluated by `harden`).

Because everything is saved in `.work/`, you can run **`/new`** (clear context window) between steps so every agent starts with a sharp, fresh brain.

---

## 2. Quick Comparison of the 5 Skills

| Skill | Role / Analogy | When do you run it? | What does it read? | What does it produce? | Writes app code? |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`/skill:spec`** | **The Architect & Blueprint Writer** | At the **start** of any new feature or fuzzy change. | Your prompt + existing codebase (`GLOSSARY.md`, `docs/adr/`). | Interviews you 1 question at a time → updates `GLOSSARY.md` / `docs/adr/` → writes **`.work/spec.md`**. | **No** (Zero app code) |
| **`/skill:execute`** | **The Autonomous Builder** | Once `.work/spec.md` is ready, after `verify` flags `CHANGES_REQUIRED`, or directly for an obvious small bug. | **`.work/spec.md`** + **`.work/review-findings.md`** (if present). | Working code + tests + runtime proof receipts in **`.work/evidence.md`**, ending in `READY_FOR_VERIFY`, `NO_OP`, or `ESCALATE`. | **Yes** (Autonomous Red → Green slices) |
| **`/skill:verify`** | **The QA Inspector** *(Grades today's change)* | After `execute` finishes, **before** you commit or merge. | `git diff` + **`.work/spec.md`** + **`.work/evidence.md`**. | Runs the full check gate + spawns 2 fresh-context subagents → writes a **60-Second Approval Verdict** into `.work/evidence.md`, current fixes into **`.work/review-findings.md`**, and future-prevention signals into **`.work/harden-candidates.md`**. | **No** (Inspects & tries to break the diff) |
| **`/skill:harden`** | **The Prevention & Linting Engineer** *(Upgrades tomorrow's line)* | **Only when needed**—after `verify` records Harden Candidates or the agent struggled. | **`.work/harden-candidates.md`** + recent session friction + repo check scripts (`Makefile`, `package.json`). | Ranks the candidates, then implements only the guardrails you select (API/type constraint, linter/check script, or verification helper) and wires checks into your check command. | **Guardrails only** (checks or API/type constraints + related cleanup) |
| **`/skill:arch-audit`** | **The Codebase Gardener** *(Periodic health check)* | **Occasionally** (e.g., weekly or when a repo feels messy), outside daily feature work. | The whole repository structure, imports, and `docs/adr/`. | Ranks the top 3–4 tangled/shallow modules with ASCII diagrams → writes your chosen cleanup target to **`.work/spec.md`**. | **No** (Hands off to `execute`) |

---

## 3. Typical Day-to-Day Workflows

### Workflow A: Building a Feature (The Standard Loop)

1. **Plan & Align (`spec`)**
   ```text
   /skill:spec Add webhook signature verification and retry logic for Stripe events
   ```
   - The agent silently reads your repo first, then asks you **one question at a time** (with its recommended answer in plain English) until the design and module boundaries are clear.
   - It updates `GLOSSARY.md` if you introduced new domain terms, adds a 1-page ADR in `docs/adr/` *only* for a hard-to-reverse, surprising decision involving a genuine trade-off, and saves the step-by-step blueprint to **`.work/spec.md`**.

2. **Build Autonomously (`execute`)**
   - *(Optional but recommended)* Run `/new` to give the coder a clean context window.
   ```text
   /skill:execute
   ```
   - The agent reads `.work/spec.md` and works through each slice autonomously: writing the failing seam test first (**Red**), writing the implementation (**Green**), running the real app/CLI, and saving the before/after logs into **`.work/evidence.md`**.
   - It finishes at `READY_FOR_VERIFY`, returns `NO_OP` when no change is justified, or returns `ESCALATE` when a stopping rule requires your decision.

3. **Inspect Without Reading Every Line (`verify`)**
   ```text
   /skill:verify
   ```
   - Launches two isolated reviewer subagents in parallel:
     - **Subagent 1 (Behavior Breaker):** Verifies every requirement in `.work/spec.md`, checks that the coder didn't cheat on tests, and tries to break edge cases.
     - **Subagent 2 (Architecture & Harness Auditor):** Checks module boundaries, ADRs, glossary naming, excuse comments (`// hack for timing`), and whether the evidence scripts genuinely assert their results.
   - The orchestrator also runs the full typecheck/lint/test gate; a red gate blocks approval.
   - You read **Section 5 of `.work/evidence.md`** (takes ~60 seconds):
     - If **`APPROVED`**, the change is ready to commit/merge. If Harden Candidates remain, you can run step 4 before final cleanup.
     - If **`CHANGES_REQUIRED`**, run `/skill:execute` to fix the blocking findings and strip flagged excuse comments/dead code in `.work/review-findings.md`, then re-run `/skill:verify`.
   - Keep `.work/` until any desired hardening has consumed its candidates; once the task and hardening are finished, delete it.

4. **Lock In Lessons (`harden` — Optional)**
   - If `verify` recorded Harden Candidates in `.work/harden-candidates.md` (including missing or weak verification gates), or the agent struggled (e.g., *"The coder imported `src/db/` inside `src/ui/`"*), run:
   ```text
   /skill:harden
   ```
   - The agent grounds and ranks the accumulated candidates, drops checks that would make the repo overly rigid, and presents the surviving proposals. **You choose which proposals, if any, to implement.**
   - For each approved proposal, it adds the highest applicable tier of guardrail: an API/type constraint, a deterministic linter/check with a self-remediating error message, or a verification helper. Checks are wired into your main check command; Markdown rules are a last resort.

---

### Workflow B: Fixing a Bug (Fast Path)

If a bug is already clear, you don't need `/skill:spec`:
1. Run `/skill:execute Fix the crash when parsing empty CSV files in the importer`
   - The agent drafts a concise `.work/spec.md` itself, then **must** reproduce the crash ("Before — Red"). If it cannot trigger the bug, it stops and reports **`NO_OP`** instead of inventing fake code.
   - Once reproduced, it fixes the root cause, captures the passing run ("After — Green"), and writes `.work/evidence.md`.
2. Run `/skill:verify` to confirm the fix and check blast radius.

---

### Workflow C: Periodic Cleanup ("Gardening")

When you've shipped several features and want to make sure the architecture hasn't drifted into spaghetti:
1. Run `/skill:arch-audit`
   - The agent scans for shallow wrapper files, leaky imports and unparsed boundary data, duplicated helpers, unfinished migrations, excuse comments, and missing mechanical guardrails.
   - It shows you 3–4 high-impact cleanup candidates in plain English with ASCII before/after boundary diagrams.
2. Pick the candidate you like → `arch-audit` writes the refactoring plan to `.work/spec.md`.
3. Run `/new` → `/skill:execute` → `/skill:verify`, then optionally `/skill:harden` if you want to select any proposed guardrails.

---

## 4. What Permanent Files Live in Your Git Repo?

Permanent documentation stays deliberately lightweight to avoid context rot and conflicting instructions. Approved hardening can also add permanent executable guardrails and their configuration instead of encoding the same rules in more prose.

1. **`AGENTS.md` (<100 lines):** Strictly a short map/table of contents (how to run your check command, where top-level folders live). Never a giant wall of rules.
2. **`GLOSSARY.md`:** A concise dictionary of your project's domain nouns and verbs so you and the agent always name files, types, and functions consistently.
3. **`docs/adr/`:** Short 1-page Architecture Decision Records *only* for hard-to-reverse, surprising structural choices involving genuine trade-offs.
4. **`CODING_STANDARDS.md` *(Optional — Tier 4 last resort)*:** Only for genuine semantic judgment calls that no type constraint, linter rule, or check script can enforce mechanically.
5. **Deterministic guardrails:** User-approved hardening may add or update API/type constraints, linter/check configuration, focused check scripts, or verification helpers, wired into the repository's main check command.

The temporary artifacts (`.work/spec.md`, `.work/evidence.md`, `.work/review-findings.md`, `.work/harden-candidates.md`, and any task-specific proof scripts) stay in `.work/` (gitignored). Delete them only when the task and any desired hardening are complete.
