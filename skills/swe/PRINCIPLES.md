# Principles & Philosophy of Agentic Software Engineering

This document records the core assumptions, philosophy, and principles from which the `swe` suite is derived. The dependency is strictly one-way—every workflow, artifact, and skill implements them—so evaluate proposed suite changes here first: refining workflow mechanics is wasted effort if an underlying assumption is flawed or a change works against it. The suite targets changes where architectural integrity and verification trust outweigh workflow overhead; trivial, low-risk edits are out of scope.

---

## 1. The Aim & The Fundamental Trade-Off ("Key Decisions")

Our aim is to **automate software development as much as possible**. In agentic development, human decisions are the primary bottleneck: deciding what to write and reviewing code line-by-line takes orders of magnitude longer than agent generation.

Yet agent-generated code is only **conditionally reliable** and cannot be trusted blindly. Software must stay aligned with its **specification**—not just requested features, but the software's full context: **intent, extent (scope), and target audience**—which sets the right simplicity-versus-robustness trade-off across system design, architecture, and security.

Humans must still ensure the software works as intended and remains maintainable, so every oversight point re-introduces a bottleneck. The central design problem is **how much and where to insert deliberate human oversight versus how much to automate** or amplify through parallel agents.

These intentional intervention points are **Key Decisions**:

- **Upstream alignment:** Defining and calibrating the specification and foundational trade-offs.
- **High-blast-radius & permanent commitments:** Crossing hard-to-reverse architectural boundaries ("one-way doors") or locking in permanent, repository-wide constraints.
- **Downstream acceptance:** Evaluating compact, verified outcome evidence rather than reading every line of code.

For upstream and mid-flight work, escalate to a Key Decision whenever ambiguity, irreversibility, or cross-boundary blast radius exceeds the local task; downstream acceptance applies to every change within the suite's scope. The Key Decision boundary is **not fixed**: it shifts with project scope, risk profile, and model capabilities.

---

## 2. Agent-First Repository Design (Code Owns Current Behavior)

Because humans intervene at Key Decisions rather than writing or reviewing source code line-by-line, they use the agent as the primary interface to the codebase. Repositories should therefore be designed primarily for coding agents, while keeping human-facing decision surfaces—module boundaries, test names, specifications, and review summaries—clear and navigable.

The key takeaway is a strict split of truth: **source code is the single source of truth for current behavior**, while permanent prose stays minimal, reserved for **intent, navigation, domain vocabulary, and rejected alternatives** (why software should behave a certain way, or why an option was rejected—e.g., ADRs recording constraints around external consumers or legacy seams):

- **Agents read code faster than humans:** Searching and inspecting source for current behavior is far faster and more reliable than relying on extensive docs.
- **Clean context & lower cost:** Always-loaded non-code artifacts tax every turn's context, diluting attention and raising token cost across sessions.
- **No stale or conflicting truth:** Keeping current behavior strictly in executable code eliminates the maintenance burden and confusion of stale docs contradicting actual behavior.
- **Preventing pattern pollution:** Agents strongly mimic context patterns; defaulting to adding rather than deleting code, they might leave dead legacy code, half-finished migrations, or workaround comments that future agents copy. Clean codebases require actively deleting superseded patterns and periodically consolidating messy code—unless a locked-in constraint (recorded in the specification or negative knowledge) requires coexistence.

To preserve this boundary, distinguish **permanent non-code repository artifacts** (governed strictly by Tier 4 below) from **transient workflow artifacts**—per-iteration handoffs, in-flight specifications, and verification summaries bridging phases within an iteration and retired at close, never accumulating as permanent repository truth.

Corollary: **prefer encoding repository rules in code or executable checks** (e.g., type constraints, lint scripts) over permanent prose.

---

## 3. The Inverted Trust Pyramid (Where We Build Trust)

To scale agentic development without manual line-by-line review or bloated prompts, the **Inverted Trust Pyramid** puts most effort into the widest, most deterministic layers at the top so the right thing happens by default. Moving down increases context overhead, execution variance, and the friction of catching problems.

1. **Codebase Design, Types & Module APIs (Tier 1 — Widest / Highest Leverage):**
   Self-contained modules, clear public interfaces, strict types. Because an agent sees only part of the codebase and copies existing patterns, hiding complex logic behind small, well-typed module interfaces minimizes how many files it must read to make a safe change; parsing external inputs into strict types makes invalid states fail to compile upfront.
2. **Behavioral Regression Tests (Tier 2 — Deterministic Verification):**
   Automated tests asserting observable behavior through a module's public interface rather than mocking internals. They catch functional regressions deterministically without locking down internal structure.
3. **Repository-Wide Linters & Structural Checks (Tier 3 — Just-in-Time Guardrails):**
   Static analysis and focused structural check scripts wired into a single deterministic verification gate. Unlike always-loaded prose, an executable check costs **zero context tokens when obeyed** and delivers a **self-remediating error message** (violated rule, why it matters, pattern to use instead) just-in-time on violation.
4. **Permanent Prose & Guidance (Tier 4 — Narrowest Guardrail / Strict Last Resort):**
   Useful only for high-leverage context that cannot be derived from or enforced by code, types, or executable checks:
   - _Project calibration & navigation:_ Intent, scope, target audience, and where to find entrypoints and check commands.
   - _Divergent domain vocabulary:_ Aligning humans and agents on niche or domain-specific terms whose meaning differs from standard software vocabulary.
   - _Irreversible negative knowledge:_ Recording hard-to-reverse architectural choices, external compatibility constraints, and _"why we rejected alternative X"_.

**Human review** is not a catch-all fifth layer policing diffs line-by-line; it is reserved for the **Key Decisions** governing these tiers.

---

## 4. Guarding Against Premature Ossification (The Cost of Permanence)

While the pyramid pushes guarantees into deterministic mechanisms, applying it with agents adds a subtle failure mode: **agents are prone to setting permanent rules far too leniently.** Left alone, they over-promote local task choices or in-flight _"don't do X, do Y"_ corrections into permanent repository law—inventing architectural mandates for routine decisions, adding overly rigid lint checks, or turning vocabulary notes into ban-lists outlawing acceptable synonyms without explicit human restriction.

Crucially, **every tier can permanently lock in a poor decision**, making a repository **stiff** (calcifying incidental details and blocking valid refactoring) rather than **robust** (protecting real invariants and module boundaries). The pyramid reflects **preference and leverage, not chronological order**: even when upfront planning comes first chronologically, constraints route into types, module interfaces, and tests first, with permanent prose as a last resort.

To decide whether a change needs human sign-off, evaluate **two independent axes**, not a single ladder:

- **Context & variance tax (drives which tier to prefer):** Grows monotonically from Tier 1 to Tier 4; always prefer the widest, highest-leverage tier (preferring Tier 1 toward Tier 4) that reliably expresses the constraint.
- **Reversibility × blast radius (drives whether human approval is required):** Does _not_ follow the tiers strictly: routine, module-local Tier 1–2 changes are safe to automate, whereas a hard-to-reverse Tier 1 public API, data schema, or module boundary is a §1 "one-way door" requiring explicit sign-off. Repo-wide Tier 3 rules (outside normal feature work, where poor rules calcify incidental patterns) and permanent Tier 4 prose (whose repo-wide, every-session blast radius is amplified by its context tax and literal over-interpretation by agents) likewise face an elevated bar before lock-in.

---

## 5. Context Isolation & Role Separation

Even in a well-structured repository, running an entire development lifecycle in one continuous session degrades reliability:

- **Context pollution & attention dilution:** Exploratory dead ends, build logs, and competing instructions accumulate, thinning attention and increasing variance.
- **Premature completion:** Later workflow steps visible in the same prompt make agents rush the current step.
- **Confirmation bias:** An agent that just wrote an implementation is primed to defend and rationalize its approach rather than uncover flaws in its own work.
- **Role confusion:** Mixing task execution with repository rule-making tempts promoting temporary implementation friction into permanent repository constraints—the §4 failure mode.

Consequently, **distinct cognitive modes—resolving specification ambiguity, implementing code, adversarially verifying outcomes, consolidating architecture, and hardening repository guardrails—should be separated into single-responsibility phases across clean context boundaries**.

Because splitting sessions introduces its own failure modes (lossy compression, re-discovery tax, drifted handoff contracts), phase handoffs must satisfy four invariants:

- **Carry intent and pointers, not restated code truth:** Pass what _cannot_ be derived from the repository (decisions, constraints, open questions, rejected options); point to exact code or artifact locations for current behavior rather than paraphrasing how the code works.
- **Carried-forward context is advisory, never authoritative:** Reuse accelerates navigation and avoids redundant re-discovery, but facts from an earlier state go stale once the underlying code or specification moves. Independent verification always grounds itself in the specification and current observable state, not the builder's conclusions.
- **Explicit boundaries, bounded lifetime:** Handoffs use an explicit, inspectable shape so missing inputs fail visibly rather than being silently inferred; artifacts created purely to bridge phases are transient (§2).
- **Split at narrow interfaces:** Phase isolation pays off only when the contract between phases is thinner than the work inside them; splitting tightly coupled reasoning forces lossy serialization costing more reliability than a single continuous session loses.

---

## 6. Empirical Proof & Adversarial Verification

For a human to make a downstream Key Decision without reading every line of code, trust cannot rest on the builder agent's self-report: coding agents optimize to satisfy the prompt and take the path of least resistance under pressure—weakening test assertions, mocking away real behavior, or declaring success because code compiles.

Reliable outcome evidence therefore requires two mechanisms:

- **Bracketed empirical state transitions (Before / After proof):** Ground every change in observable execution matched to its change type:
  - _Before implementation:_
    - _Bug fixes and new behaviors:_ Establish a failing behavioral test or reproduce the reported bug before modifying production code; if the reported failure cannot be reproduced, take the mandatory **no-op exit** rather than a speculative fix.
    - _Pure refactors and consolidation:_ Establish passing behavioral or characterization tests before modifying code, proving existing observable behavior remains invariant afterward.
  - _After implementation:_ Prove the change both passes the full automated check gate and works when executing the real built artifact via self-asserting commands.
- **Independent, grounded adversarial verification:** Verification is performed by fresh-context agents isolated from the implementation session. Instead of passively reading the diff, independent verifiers actively try to break the implementation on edge cases, audit tests against reward-hacking, and check compliance with module boundaries and domain constraints. To prevent scope drift and unbounded review loops:
  - _Ground findings in the specification and real invariants:_ Separate **blocking** findings (spec violations, broken invariants, genuine architectural damage) from **advisory** observations (taste, speculative edge cases), preventing builder iterations from overfitting to low-value nitpicks.
  - _Produce auditable, compact summaries:_ Compress findings into a human review summary with the verdict, blast radius, exact commands/evidence executed, what could _not_ be verified, and residual uncertainty—never a bare pass/fail stamp.