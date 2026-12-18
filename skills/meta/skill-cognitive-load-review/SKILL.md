---
name: skill-cognitive-load-review
description: Manual audit rubric to score a skill file for LLM cognitive load, context accumulation fragility, and whether to prune, stage, offload, or split responsibilities.
disable-model-invocation: true
---
# Skill Cognitive Load Judge

Evaluate a target skill file from the perspective of an LLM executing it under realistic context pressure. Produce an evidence-backed score, pinpoint what creates load or fragility, and prescribe whether to keep, prune, defer, stage, offload, or split.

## Core Principles

- **Active rules matter more than raw length.** Passive lookup material (tables, schemas, templates consulted one piece at a time) creates far less cognitive load than simultaneously active rules competing at every generated token.
- **Separate skill fragility from workload size.** Dimension 3 scores how vulnerable the skill instructions themselves are to growing context. The Runtime Context Burden modifier scores the environment the skill actually runs in. Do not double-count the two.
- **Treat intrinsic and extraneous load differently.** Extraneous load (redundancy, vague prose, inconsistent names, body-level trigger prose) should be pruned. Intrinsic load (orthogonal tasks, state tracking, fragile branching) cannot be worded away; it must be split, staged, or offloaded.

## Evaluation Steps

1. **Inventory the skill and boundaries.** List the skill's stated jobs, output formats, tool calls, and any referenced files. Note whether referenced files are loaded lazily on demand (low active load) or always read inline (counts toward active load). If multiple skills are provided together, note overlapping rules or triggers.
2. **Assess Runtime Context Burden.** Classify the typical execution environment as `+0`, `+2`, or `+4` using the modifier table below, citing why.
3. **Quote evidence before scoring.** For each of the 6 dimensions, quote specific lines, counts, or patterns from the target skill FIRST, then assign a `0` to `3` score. For Dimension 3, explicitly mark which of the 5 observable signals are triggered.
4. **Compute Effective Load and check override gates.** Sum the 6 dimension scores (`0-18`), add the Runtime Context Burden (`+0`, `+2`, or `+4`), and map the total (`0-22`) to a verdict band. Apply the override gates so a single fatal flaw cannot be hidden by a low average.
5. **Prescribe concrete fixes.** For every dimension scored `2` or `3`, assign an explicit remediation action (`Prune`, `Collapse to default`, `Defer to reference`, `Offload to script`, `Stage with checkpoint`, or `Split skill`) and show the exact cut, split boundary, or rewrite direction.

## Scoring Rubric (0 to 3 per Dimension)

### 1. Scope Cohesion and Orthogonality

- **0 (Cohesive):** Single clear job, one persona, one primary deliverable.
- **1 (Tightly coupled):** Two closely related sub-tasks sharing the same mental model and context.
- **2 (Stretched):** Three or more tasks or formats where instructions only partially overlap; callers often need only a slice.
- **3 (Orthogonal bundle):** Distinct, loosely related workflows or conflicting personas/schemas sharing one file.

### 2. Simultaneous Rule Density

- **0 (Light):** Fewer than ~5 always-active constraints; clear defaults; no conflicts.
- **1 (Manageable):** ~5-10 active constraints with minor formatting or tone rules.
- **2 (Crowded):** Many active `MUST`/`NEVER` rules, nested exceptions (`if A, unless B, except C`), or menus of choices without a default.
- **3 (Interfering):** Contradictory instructions or dense rule stacks competing at every generated token.

### 3. Context Accumulation Pressure

Check how many of these **5 observable signals** appear in the skill's own instructions (ignore workload size here; that belongs in Runtime Context Burden):

1. **Unexternalized mutable state:** Requires mentally tracking running counts, checklists, seen/processed items, diffs, or multi-step progress without writing them to a file, artifact, or explicit state block.
2. **Global retroactive constraints:** Requires checking every new step or output against *all* prior inputs, turns, or generated sections (for example, "never repeat anything mentioned above" or "cross-reference every claim across all loaded files") instead of local step-scoped rules.
3. **No pass separation:** Mixes open-ended ingestion/exploration/reasoning with strict output formatting, compliance, or filtering rules in the same generation pass.
4. **No re-anchoring checkpoints:** Has multiple heavy phases with no intermediate artifact, verification step, or brief restatement of critical invariants between them.
5. **Compaction fragility:** Depends on exact verbatim recall of earlier turns, raw tool payloads, or implicit back-references rather than a resumable state artifact or summary schema that survives context compaction or session handoffs.

Map triggered signals to the score:

- **0 (Accumulation-safe):** 0 signals triggered. Steps are local, stateless, and safe to resume after compaction.
- **1 (Light tracking):** 1 minor signal (for example, holding a short static list or one end-of-task consistency check) with easy recovery.
- **2 (Accumulation-sensitive):** 2-3 signals triggered, creating realistic state loss, missed global checks, or dropped format rules as history grows.
- **3 (Compaction- and drift-fragile):** 4-5 signals triggered, or an explicit requirement for verbatim whole-run recall with no externalized state or checkpointing.

### 4. Branching and Procedural Fragility

- **0 (Linear):** Straight path or free-form guidance; no fragile step ordering.
- **1 (Simple forks):** 1-2 clean branches or short sequential steps.
- **2 (Multi-branch):** Multiple conditional paths, retry loops, or rare edge cases mixed into the main happy path.
- **3 (Tangled graph):** Deeply nested decision tree or multi-phase state machine inside one inline prompt with no phase gates or externalized references.

### 5. Signal-to-Noise and Extraneous Bloat

- **0 (Crisp):** Every section earns its tokens; consistent terminology; concise examples.
- **1 (Slightly wordy):** Minor repetition or explanations the model could do without.
- **2 (Bloated):** Heavy generic advice, synonym drift for core terms, redundant body-level `When to Use` trigger text that duplicates frontmatter, or walls of prose replaceable by a table or one example.
- **3 (Noisy):** Essential rules are buried inside verbose filler, duplicated warnings, or outdated/irrelevant notes.

### 6. Verifiability and Ambiguity Load

- **0 (Testable):** Clear acceptance criteria, concrete format, and explicit tie-breakers when goals compete.
- **1 (Mostly clear):** Minor subjective phrasing that rarely causes divergent outputs.
- **2 (Vague):** Several unmeasurable instructions ("be thorough yet concise", "adapt nicely") with no priority order.
- **3 (Contradictory vibes):** Relies on implicit taste or competing qualitative ideals with no concrete checks or fallback rules.

### Runtime Context Burden Modifier

Score the target execution environment, not the skill wording:

- **`+0` (Small and Bounded):** Single-turn or short exchange with small inputs, minimal or no tool output, and a clear finish well inside context limits.
- **`+2` (Large-Context or Bounded Multi-Step):** Finite, single-session scope with a clear completion point, but heavy active context (large documents, codebase reads, multi-hop synthesis, or a finite chain of tool outputs accumulating in the active window).
- **`+4` (Long-Horizon / Open-Ended):** Unbounded or extended duration (hours, days, or multiple sessions), open-ended iterative loops with no fixed step cap, or runs that can grow toward window limits (hundreds of thousands to 1M+ tokens), trigger context compaction or summarization, or compound early state errors across dozens of dependent mutations.

## Verdicts and Override Gates

- **`0-5` - Just Right (Lean):** Ship as is. Note at most 1-2 minor polish ideas.
- **`6-10` - Manageable (Targeted Trim):** Reliable in normal runs. Recommend low-effort pruning or deferring edge cases.
- **`11-15` - Heavy (Refactor Required):** Elevated risk of dropped instructions, missed global rules, or drift. Prioritize cutting, collapsing defaults, staging, externalizing state, or script offloading.
- **`16-22` - Overloaded (Split Responsibilities):** Exceeds reliable single-context execution. Propose concrete split boundaries.

**Non-compensatory override gates (always check):**

- If any single dimension scores **`3`**, the verdict cannot be "Just Right"; escalate to at least **Heavy (Refactor Required)**.
- If **Scope Cohesion** scores **`3`**, always recommend **Split Responsibilities**, even if the total score is low.
- If **Context Accumulation Pressure** scores **`3`** AND **Runtime Context Burden** is **`+4`**, escalate to **Overloaded (Split Responsibilities)** regardless of total score. Long-horizon execution without compaction-safe state guarantees failure.
- If multiple skills are reviewed together, flag duplicate instructions or overlapping triggers across skills as external load.

## Output Format

Follow this structure for every review:

1. **Verdict Summary:** Effective Load score (`X/22` = `Raw X/18` + `Runtime +Y`), verdict band, any triggered override gate, and a 1-2 sentence bottom line.
2. **Evidence and Scores Table:** One row per dimension with `Score (0-3)`, `Load Type` (`Intrinsic`, `Extraneous`, or `Balanced`), `Cited Evidence` (short quote, line reference, or triggered Dimension 3 signal numbers), and `Primary Risk`.
3. **Runtime Context Assessment:** Explain why `+0`, `+2`, or `+4` applies (horizon, compaction risk, and error-compounding risk) and name the exact rules most likely to break first as context grows or compacts.
4. **Prioritized Refactor Plan:** Numbered actions ordered by load reduction per effort. Tag each action with one label: `Prune`, `Collapse to default`, `Defer to reference`, `Offload to script`, `Stage with checkpoint`, or `Split skill`. When splitting, name the proposed child skills and their single responsibility.
5. **What to Keep:** Briefly list 1-3 well-engineered elements so the user does not accidentally strip what already works.

## Gotchas

- **Do not penalize passive reference weight.** A clean API table or output schema does not score high on Rule Density unless every item must be simultaneously tracked on every token.
- **Do not confuse missing detail with low load.** If a skill is short only because it is hopelessly ambiguous, it should score high on Verifiability and Ambiguity Load, not receive a clean pass.
- **Do not equate a long context window with immunity.** A 1M token window delays hard truncation, but does not prevent attention degradation, lost global constraints, or error compounding in long-horizon runs.
- **Do not rewrite the entire skill unprompted.** Diagnose and show targeted examples (such as split boundaries, a state-file schema, or a trimmed clause); rewrite the full file only when asked.
- **Account for the target model's baseline.** Instructions explaining basic writing hygiene or standard syntax add bloat; domain-specific constraints and brittle business logic earn their tokens.