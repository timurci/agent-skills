---
name: ai-architecture
description: Use when applying domain-driven design and clean architecture to an LLM-based Python system — designing or structuring one, or refactoring an AI codebase where a single class (a `RAGService` monolith) encodes the whole workflow. Settles layering, ports, adapters, use-case boundaries, signatures, observability, and the composition root.
---

# AI Architecture — Domain-Driven Design for LLM Systems

A guide, not a template — take what fits and apply it with judgement, not by checklist. Domain-driven design and clean/hexagonal architecture applied to LLM systems: the four placement tests below are heuristics; the settled decisions are defaults to follow unless you deliberately override them with a documented reason.

The recurring failure mode is the **`RAGService` monolith** — a single infrastructure class that secretly encodes the whole workflow (retrieve → rerank → generate → cite). Every rule below is a defence against it. When auditing an AI codebase, hold it against every rule, not just the first smell you notice: every port's location, every domain file for infra leakage, every multi-step adapter for the monolith smell.

The guide is written against a Python stack, but only one tool is load-bearing: **Pydantic**, which the domain layer, boundary validation, and DTOs all lean on. **DSPy** (prompt construction and optimization) and **MLflow** (AI evaluation; planned for observability) are the running examples — the patterns they illustrate travel. The swap test assumes DSPy is replaceable by a hand-written prompt adapter; the observability pattern (middleware wrappers plus `contextvars`) is the same mechanism OpenTelemetry uses and works with any vendor. Take the layering, not the tool names.

## The three layers

Three layers: **domain**, **application**, and **infrastructure**. The domain holds the ubiquitous language, invariants, ports, and quality metrics. The application orchestrates use cases. Infrastructure implements ports with concrete adapters. A composition root wires it at startup. The domain depends on nothing; everything else depends inward.

```
application  ──depends on──▶  domain
infrastructure ──depends on──▶  domain  (+ application ports)
composition root ──constructs──▶  all of the above
```

| Layer | What belongs | What must not appear |
|---|---|---|
| **Domain** | Pydantic value objects and entities, port Protocols named in the domain's vocabulary, quality metrics as pure functions, curated few-shot seed examples | Prompt text, tokenization, model names, temperature, API keys, DB configs, LLM-framework types (`dspy.Signature`, `LM`, client objects), few-shot selection logic, the act of calling an LLM |
| **Application** | Use-case handlers (thin orchestrators over ports), input/output DTOs, unit-of-work / transaction boundaries | Infrastructure imports, adapter classes, DSPy or LLM types |
| **Infrastructure** | DSPy adapters implementing domain ports, DSPy Signatures (authored in domain vocabulary), LLM clients, vector stores, embedding models, MLflow tracing wrappers (when observability lands), the optimization and evaluation pipelines (separate, non-DDD packages — see below) | Business logic, use-case orchestration, domain invariants |
| **Composition root** | Construction and wiring of concrete objects, Settings/secrets injection, DSPy artifact loading, application of cross-cutting wrappers | Business logic, use-case orchestration — it constructs, it doesn't decide |

## Design heuristics

Four tests that decide whether a piece of code sits in the right layer. Apply them as a smell detector.

### 1. Verb-noun workflow test

Does a component encode an ordered verb-noun workflow (rerank → generate → cite)? If yes, it's a use case hiding in infra. **Promote it to the application layer.** Infra fills individual capabilities; the application orchestrates them.

The prototypical smell is the `RAGService` that retrieves, reranks, generates, and cites — all in one adapter. Break it apart: each verb becomes a port, the sequence becomes a use case.

### 2. Swap test

Can you replace DSPy with a hand-written prompt adapter without touching the application service? If not, **the port boundary is wrong.** The application must not know which vendor, model, or prompting framework sits behind a port.

### 3. Fake test

Can you unit-test the use case with in-memory fakes and no network? If not, **infra has leaked** into the application or domain. Every use case should be testable with stub ports.

### 4. Narrative test

Would a domain expert name this step? **Yes → application orchestration. No → infra plumbing.** If a domain expert says "assess risk" but never says "call the OpenAI API with temperature 0.3," the former is a use-case step and the latter is an infra detail.

## Settled architectural decisions

These decisions are settled. Only violate them with a deliberate, documented reason.

### Layer boundaries

- The domain depends on nothing. Everything else depends inward.
- Prompts are infra, not domain. The *intent* behind a prompt (a typed contract, a port) is domain-ish; the *phrasing* is infra.
- Pydantic validators encode domain invariants — a `RiskScore` that rejects values outside [0,1] means invalid output fails loudly at the boundary, not silently downstream.
- Few-shot seed examples (curated canonical input→output pairs) are domain fixtures — domain knowledge, not infra.

### Ports and adapters

- Ports live in the domain, named in the domain's own vocabulary. `RiskAssessor` and `Retriever` belong; `DSPyRiskAssessor` and `OpenAIAdapter` do not.
- DSPy Signatures are authored in domain vocabulary — field names and docstrings read like domain sentences — but live in infrastructure. A `dspy.Signature` is a prompt contract tied to "we are calling an LLM," which makes it an implementation detail, not a domain concept.
- Signatures reference domain Pydantic models directly as output field types. The adapter maps at the boundary; Pydantic validates, so the adapter shrinks to reading a field off the prediction. If the LM hallucinates a `RiskScore` of 1.5, Pydantic rejects it at the seam — invalid output fails loudly and early.
- A wrapper model for a collection field (`CitationList`) only earns its keep if there's a collection-level invariant: non-empty, deduplicated, at-most-N. Without one, plain `list[Citation]` is the honest choice. Wrappers without validation are ceremony.

### Signature sharing

The optimization pipeline must reference the exact same Signature definitions as the runtime adapter. If optimization optimizes against `AssessSignature` v1 and the runtime loads artifacts into `AssessSignature` v2, optimized prompts silently mismatch production. Make Signatures importable from a module shared by both code paths — a structural guard against drift.

### Async-by-default

Application-layer methods and the ports they call are `async`. This is a Python concurrency convention, not an infrastructure dependency — it does not leak a vendor or framework into the domain. Synchronous CPU-bound work stays private to infra; deferring to a thread or process pool is resolved entirely within the adapter and never surfaces in a port signature.

### Composition root — hand-wired, no DI container

For this shape — a handful of use cases, ~10–20 adapters, no request-scoped lifecycle — hand-wiring beats a DI container. The graph is small enough to read at a glance; a stack trace points at the exact construction line. A container earns its keep at 30+ services, request-scoped objects, conditional wiring, or a plugin system. Revisit only if you outgrow hand-wiring.

Other composition-root decisions:

- **Secrets and config injected at the seam** via a Settings object. Never globals. Secrets flow in at construction — the domain never sees a key, a model name, or a temperature.
- **Per-use-case factory functions**, not one giant `build_app`. Each factory is readable and independently testable.
- **Artifact loading — Style A by default:** the composition root loads the DSPy program and hands a ready module to the adapter. The adapter is constructed with `(program, lm)` and its job reduces to "execute this program." Style B, where the adapter depends on a loader, only earns its keep with a concrete need: hot-reload during development, or A/B testing two versions behind one adapter. Unjustified indirection is the most common way this layer rots.
- **Version selection is a deployment knob** — a config value resolved to a file path at startup. The application logic never knows a version number exists.
- **No domain repository for artifacts.** An artifact (a trained DSPy program) is not a domain aggregate — it carries no identity and no invariants the domain protects. A `PromptRepository` in the domain would be a category error that drags build-time concepts into a layer that knows nothing about how capabilities are implemented. If you genuinely need swappable loading, an `ArtifactStore` Protocol in infra (not a port in the domain) handles it — and you build it only when you actually have two storage backends. One implementation behind a Protocol is premature abstraction.

### Evaluation — separate harness, pinned by domain metrics

Offline AI evaluation lives outside the runtime application (e.g. `src/evals`). Domain quality metrics remain pure functions over domain value objects; the harness adapts them to the evaluation vendor (MLflow scorers today) without redefining what "good" means. That split prevents metric drift between optimization, evaluation, and any future online monitoring.

MLflow is the chosen evaluation platform: code-based scorers wrap domain metrics for `mlflow.genai.evaluate()`, and the same vendor is the intended future home for tracing/observability so eval and production signals share one system.

### Observability — middleware, not ports

Tracing is a cross-cutting infra concern. The architecture keeps it out of the domain and application entirely (planned; not required for the evaluation harness):

- **Use-case-level tracing:** a `TracingUseCase` wrapper applied at the composition root. The use case never mentions tracing.
- **LLM-call-level tracing:** MLflow (or DSPy's native integration into it) wired inside adapters. Don't reinvent it.
- **Span nesting via `contextvars`:** spans nest automatically. A `contextvars.ContextVar` holds the current span; wrappers push and pop it around inner calls. The use case and ports never see a span, parent, or trace context. The retriever span naturally nests under the use-case span because the TracingAdapter reads the contextvar the TracingUseCase set.
- **No `Tracer` port in the domain.** An optional Protocol in infra is a thin swap hedge — build it only with a concrete second-vendor requirement, not "for flexibility."
- **Observability catalogs and correlates; it does not own behavior.** Never load prompts or demos from the observability vendor. A DSPy program carries instruction text *and* bootstrapped few-shot demos; a text-only prompt registry would reconstruct only the instruction and silently lose the demos. Files (compiled artifacts) are the source of truth for behavior; MLflow tags traces with the version that produced them, closing the loop between "this trace looks bad" and "which version caused it."

The clinching argument for middleware over ports: the port approach forces span handles to flow through domain signatures. For the retriever span to nest under the use-case span, the `Retriever` port must carry a parent handle — an infra concept leaking into the domain. Middleware + `contextvars` sidesteps this entirely.

### Optimization — separate pipeline, pinned by contracts

The DSPy optimization pipeline is build-time, not request-handling. Don't force it into clean architecture — no ports, fakes, or unit-of-work. It's a straightforward script: load examples, define the metric, run the optimizer, save the artifact.

It stays pinned to the runtime by two shared contracts:

1. **The same Signatures** — prevent prompt drift. If optimization optimizes for a different Signature than production loads, you ship silently wrong prompts.
2. **The same domain quality metrics** — prevent metric drift. "What good means" must be the same definition at build time and run time.

Optimization imports contracts only, never runtime adapters. The evaluation harness depends on ports — real adapters are injected at eval-wiring time, exactly as the composition root does at startup. Change a provider or model and only the injected adapter changes; the harness is untouched.

## Deferred — do not pre-build

These topics are parked. Acknowledge them in design discussions but don't encode them in code until the pressure is real.

- **`LM` seam** — the port contract the application uses to invoke a language-model-based capability. Determines provider swap, offline replay, and the fakes that make the whole thing unit-testable. The next topic to settle.
- **Resilience / failure handling** — retry, fallback, partial degradation. LLM calls fail; Pydantic detects bad output loudly, but the *response* (retry policy, fallback models, use-case behaviour on capability failure) is not yet designed.
- **DI container** — revisit only past ~30 services or request-scoped lifecycle.
- **`Tracer` port** — build only with a concrete second observability vendor.
- **Artifact loader abstraction** — build only with two genuinely different storage backends.
- **A/B testing** — justifies the adapter-depends-on-loader style only when it's a real feature.
- **Cross-process span propagation** — `contextvars` covers single-process; needs explicit propagation across async task boundaries or process boundaries.
- **Aggregates, repositories, unit-of-work** — introduce together when persistence with consistency boundaries is needed. Don't introduce a UoW with no aggregate behind it.
- **Caching** — cross-cutting wrapper, caching adapter, or adapter-internal. Each has different key-shape and invalidation implications.
- **Cost / token budgets and rate limiting** — open whether enforcement is adapter-internal or surfaces through the port as a typed result the use case reacts to.
- **Guardrails / prompt-injection defense** — the narrative test decides each: domain-named ("is this output safe?") vs. pure infra plumbing.
- **Conversation memory / multi-turn state** — where history is held and persisted.
- **Cross-cutting wrapper ordering** — stacked wrappers (`Tracing(Timing(Logging(Real)))`) have ordering-dependent semantics (timing-inside-tracing captures tracing overhead; tracing-inside-timing doesn't; logging wants to envelope the whole call), and inconsistent ordering makes metrics and traces incomparable. Open: adopt a fixed canonical order — the leading candidate is logging outermost, timing next, tracing innermost — or leave ordering to each factory; a thin `with_cross_cutting(...)` helper is an optional enforcement mechanism.
