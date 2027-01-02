# Shared Guidelines

Read by every lens worker; Develop mode applies the shared authoring guidelines below. Orchestrator synthesis rules live separately in `synthesis.md`.

## Shared terms

- **Null-effect pruning:** removing, collapsing, or compacting instructions, rules, or sections while leaving agent behavior unchanged. Always preserve intentional user-facing output persona requirements and non-obvious rationale (why a rule exists, exception boundaries).
- **Leading word:** a compact pretraining-grounded concept (e.g., `tight`, `red`, `tracer bullet`) that anchors execution or triggers a pointer in fewer tokens than a spelled-out explanation.
- **Instruction voice vs. output persona:** instruction voice is the lean, direct prose addressed to the agent executing a skill; output persona is an intentional user-facing tone or register requirement shaping the generated deliverable.
- **Target tier** *(authoring and review guideline — static only, not runtime-verified)*:
  - **`high`:** leanest explicitness; preserve non-obvious constraints, invariants, interfaces, and exit criteria. Weak-model handholding may be flagged as pruning candidates (`L1`), keeping required procedures and safety boundaries intact.
  - **`mid` *(default — cross-model target)*:** balance enough explicitness for consistent behavior across models without bloated step-by-step handholding. Favor explicit ordered procedure steps, concrete inputs/outputs, checkable completion criteria, stated preconditions/fail-closed stops, and model-neutral wording (avoid model-specific quirks and "infer the rest" gaps).
  - **`low`:** prefer explicit steps, concrete examples, narrow decisions, and literal output formats. Preserve scaffolding that prevents misreading; avoid proposing auto-cuts to it.

## Shared authoring guidelines

Apply the same criteria Evaluate audits:
- Match `SKILL.md` frontmatter to the package and mode: set `name` to the directory name, `disable-model-invocation` to a YAML boolean (`true` or `false`), and `description` to a trigger-bearing pointer when model-invoked or a human-facing one-line summary when `disable-model-invocation: true`.
- Prune or compact only behavior-preserving text; preserve intentional output persona rules and non-obvious rationale.
- Keep procedures inline unless task load, conditional branches, or deterministic multi-step work justifies a referenced file or script.
- When deferring context to a reference file, leave only the pointer and its trigger condition in `SKILL.md`; mention the deferred file's responsibilities in `SKILL.md` only when it holds subagent instructions or a deep branching task procedure.
- Write explicit ordered steps with concrete inputs/outputs, checkable completion criteria, fail-closed stops, and target-tier-appropriate explicitness.
- Use imperative instruction voice, positive target behaviors, active prose, and consistent terminology; keep output persona rules distinct.
- Keep scripts safe and non-interactive with documented invocation, arguments, outputs, exit codes, dependencies, and stdout/stderr roles.

## Finding schema

Emit one atomic finding per distinct claim and proposed fix (do not merge multiple incompatible fixes). Copy `Anchor` excerpts verbatim from files; put proposed replacement wording only inside `Fix`. Lens workers emit `L<N>-<seq>`; the orchestrator emits `M-<seq>` for manifest mechanical defects.

```markdown
- ID: <L<N>|M>-<seq>
  - Lens: <L<N>|M>
  - SEV: high | med | low
  - Change: scope-changing | behavior-changing | placement | claimed-preserving
  - Evidence: verified-static | reasoned | needs-runtime-check
  - Anchors:
    - A: <path>:<lines>
      ```text
      <verbatim excerpt>
      ```
    - B: <second path>:<lines>   # only for pairs/conflicts; add C, ... for 3+-party rules
      ```text
      <verbatim excerpt>
      ```
  - Claim: <one sentence; L1: concrete null-effect hypothesis; L4 conflict: state why overrides/precedence do not resolve it>
  - Fix: <one concrete edit, move + trigger pointer wording, or structural recommendation>
  - Check-note: <1 line, required only when Evidence is needs-runtime-check: behavior or triggering risk to watch if tested in a real environment later>
```

If a lens finds nothing in scope, output `L<N>` on line 1 followed by `No findings.`

## Tag rubrics

- **`SEV`:**
  - `high` — breaks loadability/execution, creates destructive risk, creates contradictory normative rules, or drops fail-closed safety.
  - `med` — silent drift, ambiguous/unbounded flow risking wrong deliverables, missing required script contract, or significant context/cognitive overload.
  - `low` — local phrasing polish, minor duplication/bloat, or non-blocking hygiene.
- **`Change`:**
  - `scope-changing` — adds or removes a task or capability (requires explicit user decision).
  - `behavior-changing` — alters instructions, defaults, error handling, or triggering.
  - `placement` — moves live material behind a pointer (changes load timing; requires trigger pointer + net-cost justification).
  - `claimed-preserving` — claimed to leave agent behavior unchanged (e.g., dead non-conflicting duplicate removal, equivalent compaction).
- **`Evidence`:**
  - `verified-static` — provable from the files alone (broken link, YAML error, explicit conflict, missing documented flag).
  - `reasoned` — sound design/instruction judgment without direct contradiction proof (clarity improvement, decomposition trade-off, placement cost).
  - `needs-runtime-check` — static review cannot prove removing/changing this preserves behavior or triggering; **keep by default** and supply `Check-note`.
