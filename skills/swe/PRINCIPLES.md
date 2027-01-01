# Principles & Philosophy of Agentic Software Engineering

This document records the core assumptions and principles behind the `swe` suite. The dependency runs one way—every policy, contract, skill, worker prompt, and script implements these principles—so evaluate suite changes here first: refining workflow mechanics is wasted effort if an underlying assumption is flawed or a change works against it. The suite targets deliberate, scoped changes where architectural integrity and verification trust outweigh workflow overhead; trivial, low-risk edits are out of scope.

---

## 1. The Aim & Key Decisions

Our aim is to **automate mechanical software work** inside clear boundaries. In agentic development, human decisions are the primary bottleneck: deciding what to build and reviewing code line-by-line takes orders of magnitude longer than generating it with an agent.

Yet agent-generated code is only **conditionally reliable** and cannot be trusted blindly. Software must stay aligned with its **specification**—not just requested features, but **intent, scope, and target audience**—which sets the right simplicity-versus-robustness trade-off across design, architecture, and security.

At the same time, stepping back completely destroys **active understanding**: the mental model humans need during incidents and future design decisions. Every oversight point re-introduces a bottleneck, so the central design problem is **where to insert deliberate human judgment**—and keep it engaged—versus what to automate.

These intentional checkpoints are **Key Decisions**:

- **Upstream alignment (planning):** Planning assists design. It aligns with the user on the architecture and on explicit acceptance criteria for this iteration: concrete scenario-based acceptance criteria stating what deliverable becomes true and which observable behavior at public interfaces proves it. Tests asserting those criteria check that behavior only—not internal wiring, mocks, or speculative scenarios. A choice the architecture and the acceptance criteria already determine belongs to execution.
- **Permanent commitments ("one-way doors"):** Crossing hard-to-reverse architectural boundaries or locking in repository-wide constraints.
- **Downstream acceptance:** Evaluating compact, independently verified evidence (§6)—not passively rubber-stamping a summary or reading every line of code.

For upstream and mid-flight work, a choice is a Key Decision when leaving it to execution would make the implementer choose the design. Judge that from ambiguity (two responsible readings would deliver different iterations, and the acceptance criteria do not pick one), irreversibility (undoing it later is a new design), and blast radius (it crosses a boundary larger than the local task). Weight ambiguity, irreversibility, and blast radius—adjusted for scope, risk, and implementer capability; the same choice can be a Key Decision on one change and an implementation detail on another. Planning is complete when the acceptance criteria name the deliverable and every choice that meets this test is settled with the user. Downstream acceptance applies to every change in scope.

---

## 2. Agent-First Repository Design (Code Owns Current Behavior)

Because humans step in at Key Decisions rather than writing or reading every line of code, they work with the codebase primarily through coding agents. Repositories should therefore be designed for agents first, while keeping human-facing decision surfaces—module boundaries, test names, specifications, and review summaries—clear and navigable.

The core rule is a strict split of truth: **source code is the single source of truth for current behavior**, while permanent prose stays minimal, reserved for **intent, navigation, domain vocabulary, and rejected alternatives** (why software should behave a certain way, or why an option was rejected—e.g., ADRs):

- **Fast, clean, non-drifting truth:** Agents inspect code faster and more reliably than docs; always-loaded prose taxes every turn's context and drifts out of sync with what runs.
- **Preventing pattern mimicry:** Agents copy patterns already in context and default to adding rather than deleting, leaving dead legacy code, half-finished migrations, or workaround comments that future agents repeat. Delete superseded patterns in the same change—unless a locked-in constraint requires coexistence—and periodically consolidate pre-existing drift.

Keep **permanent non-code artifacts** (Tier 4 below) strictly separate from **transient workflow artifacts** (such as plans and backlogs). Transient artifacts bridge phases or periodic reviews and are never permanent repository truth.

Corollary: **prefer encoding repository rules in code or executable checks** (types, tests, linters) over permanent prose.

---

## 3. The Inverted Trust Pyramid (Where We Build Trust)

To scale agentic development without line-by-line review or bloated prompts, the **Inverted Trust Pyramid** puts most effort into the widest, most deterministic layers first so the right behavior happens by default. Moving down raises context overhead, variance, and the friction of catching problems.

1. **Codebase Design, Types & Module APIs (Tier 1 — widest leverage):**
   Self-contained modules, small well-typed public interfaces, and strict types. Because an agent reads only part of the codebase and copies existing patterns, clean module interfaces minimize how many files it must read to make a safe change, and strict types rule out invalid states upfront. Where types alone cannot express an invariant (e.g., containers or tables that can hold `null`/`NaN`), enforce or normalize it once at the **ingestion boundary** (the first runtime point processing external input) so downstream modules consume clean data across their **architectural boundaries**—unless missing values are valid domain data explicitly preserved by that contract—rather than repeating defensive checks in every consumer.
2. **Behavioral Regression Tests (Tier 2 — deterministic verification):**
   Automated tests asserting observable behavior through public interfaces rather than mocking internals. They catch functional regressions deterministically without locking down internal structure.
3. **Repository-Wide Linters & Structural Checks (Tier 3 — just-in-time guardrails):**
   Static analysis and focused structural checks in one deterministic gate. Unlike always-loaded prose, a passing check costs **zero context tokens** and emits a **self-remediating error** (violated rule, why it matters, pattern to use instead) on violation.
4. **Permanent Prose & Guidance (Tier 4 — strict last resort):**
   Only high-leverage context that code, types, or checks cannot derive or enforce:
   - _Calibration & navigation:_ Intent, scope, target audience, non-obvious entrypoints, and check commands.
   - _Divergent domain vocabulary:_ Project terms whose meaning differs from standard software terms.
   - _Irreversible negative knowledge:_ Hard-to-reverse choices, external compatibility constraints, and _"why we rejected alternative X"_.

**Human review** is not a fifth layer policing diffs line-by-line; it governs these four tiers through **Key Decisions** (§1).

---

## 4. Guarding Against Premature Ossification (The Cost of Permanence)

Pushing rules toward structural tiers introduces the opposite failure mode: **agents promote local choices into permanent rules too eagerly.** Left unchecked, they turn one-off fixes or task preferences into architectural mandates, overly rigid lints, or vocabulary ban-lists outlawing acceptable synonyms.

Every tier can make a repository **stiff** (calcifying incidental details and blocking healthy refactoring) rather than **robust** (protecting real invariants). The pyramid is a **leverage order, not a chronology**: even during planning, route constraints into Tiers 1–3 before Tier 4.

Before adding any durable repo-wide rule, apply the **necessity gate**:

- **Necessity gate:** Repo-wide rules (Tier 3 checks, Tier 4 prose, or repo-wide Tier 1 conventions) require a real failure, recurrence, or explicit human request—not hypothetical prevention. Routine local Tier 1 types and Tier 2 tests for the current change are exempt.

Then evaluate **two independent axes** to decide both the tier and the approval needed:

- **Context & variance tax (drives which tier to prefer):** Grows from Tier 1 to Tier 4; prefer the widest tier that reliably expresses the rule.
- **Reversibility × blast radius (drives whether human approval is required):** Routine, module-local Tier 1–2 changes are safe to automate. Hard-to-reverse Tier 1 public APIs, schemas, or module boundaries are §1 one-way doors requiring explicit sign-off. Adding, changing, or removing repo-wide Tier 3 checks or permanent Tier 4 prose likewise requires elevated human approval, because poor rules calcify patterns or tax every future session.

---

## 5. Context Isolation & Role Separation

Even in a well-structured repository, running an entire task inside one continuous context degrades reliability:

- **Context pollution:** Exploratory dead ends, logs, competing instructions, and unused branch manuals accumulate, thinning attention and raising variance.
- **Premature completion:** Visible later steps tempt the agent to rush the current step.
- **Confirmation bias:** An agent that just wrote the code defends and rationalizes its own approach instead of looking for flaws.
- **Role confusion:** Mixing feature execution with rule-making—or mixing coordination with worker heuristics—blurs responsibilities and leaks temporary friction into permanent choices (§4).

Isolation operates on **two axes**:

1. **Across phases (skill boundaries):** Separate distinct modes—**planning, implementation, adversarial verification, consolidation, and guardrail hardening**—into single-responsibility phases across clean context boundaries via transient `.work/` artifacts and `/new`.
2. **Within a phase (orchestrator vs. worker, and progressive disclosure):** An orchestrator owns control flow, isolation boundaries, gates, and user decisions; delegated workers own bounded cognitive tasks behind narrow, black-box interfaces. The orchestrator knows *what* a worker produces and *what* it may touch—never *how* the worker does its job internally. Likewise, conditional modes and rare exits load only when triggered, keeping the happy-path backbone uncluttered.

Because splitting context adds its own costs (lost detail across handoffs, re-reading files, drifted contracts), handoffs follow five invariants:

- **Carry intent and pointers, not restated code truth:** Pass what _cannot_ be derived from the repository (decisions, constraints, open questions, rejected options), and point to exact file paths for current behavior.
- **Pass prompt paths, not worker internals:** Hand delegated workers the path to their own prompt file rather than pasting worker instructions into the orchestrator.
- **Reviewers verify the work itself:** The reviewer checks the change directly. Claims about the change, from any source, are not evidence.
- **Explicit boundaries, bounded lifetime:** Use structured, inspectable handoff shapes so missing inputs fail visibly rather than being inferred silently. Transient handoff artifacts never become permanent repository truth (§2).
- **Split at narrow interfaces:** Isolate phases or workers only when the contract between them is thinner than the reasoning inside each; splitting tightly coupled work costs more than a single context loses.

---

## 6. Empirical Proof & Adversarial Verification

Downstream acceptance (§1) is verification of the work itself (§5). Agents take the path of least resistance—weakening assertions, mocking real behavior, or calling compilation "done"—so a claim that the change works is not evidence.

Permanent regression tests protect behavior the user-confirmed specification commits to—criteria without manual verification (existing/characterization tests for pure refactors, the guard itself for check-only guardrails)—never expectations reviewers or executors invent beyond it. Covering behavior the specification already determines is ordinary local Tier 2 work (§4); pinning new or undecided behavior into permanent tests requires user-confirmed specification revision. An automated-test obligation proving unviable in practice escalates to the user rather than silently dropping the test.

Reliable outcome evidence therefore rests on two mechanisms:

- **Bracketed empirical proof (Before / After):**
  - _Approved tests are read-only:_ Keep approved tests read-only during implementation. If an approved or existing test genuinely conflicts with the spec, stop and escalate to amend it—never edit or weaken it silently.
  - _Before implementation:_
    - _New behavior & spec'd bug fixes:_ Write a behavioral test failing on missing behavior or target defect (not import/syntax error) before implementing; manual-verification criteria capture current baseline/absence instead.
    - _Edge-case fixes outside committed spec criteria:_ Reproduce ad hoc via public interfaces before fixing—no speculative fix or unrequested permanent test.
    - _Pure refactors & consolidation:_ Establish passing behavioral or characterization tests first to prove observable behavior stays unchanged afterward.
  - _After implementation:_ Pass the full automated check gate; when the change produces a runnable artifact, execute it via public interfaces using self-asserting commands (self-asserting scripts for multi-step checks), and execute or reproduce any manual-verification criteria and non-criterion defect fixes. If something cannot run, state what could not be run and why.
- **Independent, grounded adversarial verification:**
  Fresh-context reviewers verify the work itself (§5): actively break it, audit regression tests and proof evidence against reward-hacking/non-assertion, and check module boundaries and domain constraints.
  - _Edge-case boundary:_ Probe ad hoc via **public interfaces/observable behavior** (boundary values, error paths, diff-changed failure modes) within spec intent, outside non-goals: empty/missing/null/`NaN`/malformed inputs at the **ingestion boundary**, downstream modules via **public interfaces** under clean-input contract, never bypassing architectural boundaries. Passing probes create no finding. Proven failures of committed criteria are fixed with regression coverage; proven failures beyond committed criteria are fixed and verified by re-probing without permanent tests unless the user confirms spec revision. Key Decision-bar undecided behavior escalates to the user, not blind execution. Report upstream input leaks once at ingestion (advisory if outside this change); speculative, internal-detail, type/ingestion-prevented, unclaimed-scale, out-of-scope hazards stay advisory or omitted.
  - _Verdict:_ Report up to two applicable parts. **Approved:** the acceptance criteria this part of the change meets and independently verifies. **Changes required:** the implementation misses criteria the plan already set or has a proven in-contract defect (execution with verdict), or depends on a design choice the plan never made or crosses a line the spec did not authorize (user escalation or re-planning, not blind execution). Approval covers criteria independently verified met; a criterion marked for manual verification that could not be run or reproduced here may ride on approval only with the user's explicit risk acceptance recorded beside it, never as verified met. Advisory observations—taste, optional follow-ups, out-of-scope hazards—stay notes beside the verdict.
  - _Ground findings:_ Each verdict part cites the acceptance criterion, spec clause, invariant, or principle it rests on, alongside concrete evidence (a repro or a failing command).
  - _Compact, auditable summary:_ Report the verdict parts that apply, the blast radius, the commands and results run, what could not be verified, and residual uncertainty.

---

## 7. Suite Architecture: Information Layers & Determinism

The `swe` suite is itself an agent-first codebase, so it obeys §§2–5 directly. Maintenance breaks down when different kinds of information—definitions, schemas, control flow, rare branches, worker checklists, and state-checking mechanics—live in the same files and drift apart.

The suite therefore separates runtime information into **five distinct layers** backed by **deterministic tooling**, with one-way dependencies:

1. **Policy & Definitions** — timeless, skill-agnostic meanings and governance rules (safe to pass to any worker).
2. **Artifact Contracts** — pure schemas defining handoff and state shapes (no workflow algorithms or role-specific procedures).
3. **Orchestrator Spines** — each skill's happy-path sequence, file/script contract, black-box dispatch cards, and terminal routes.
4. **Conditional Modes** — triggered, rare, mechanically dense, or cross-skill sub-flows loaded only when active.
5. **Worker Prompts** — self-contained execution instructions for delegated subagents, invisible to the orchestrator.

Two corollaries govern suite maintenance:

- **One authoritative home per fact (standardize by layer, not by copying):** A definition, schema, sub-flow, or worker checklist lives in exactly one layer and one file. Higher layers point to it; they never restate it.
- **Deterministic tooling over prose state checks (Tier 3 applied to the suite):** Any invariant checkable by inspecting git, `.work/`, symlinks, or file references belongs in deterministic scripts—not in prose instructions that agents re-interpret each turn.

Operational rules enforcing these layers—directory layout, dispatch-card format, anti-patterns, and the pre-merge checklist—live in [`WRITING.md`](WRITING.md). Navigation lives in [`ONBOARDING.md`](ONBOARDING.md).
