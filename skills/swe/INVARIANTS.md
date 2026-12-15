# Invariants — Writing Skills in the `swe` Suite

A writing guide for authoring skills under `skills/swe/`: non-obvious rules that are easy to miss. Read [`PRINCIPLES.md`](PRINCIPLES.md) for philosophy and [`ONBOARDING.md`](ONBOARDING.md) for workflow.

- **Two storage tiers:** `handoff` carries facts communicated across skills; `memory` carries facts a skill and its subagents keep across passes because rediscovering them would be expensive. Memory may retain compact historical summaries that overlap handoff when useful, but never duplicates the current handoff payload or acts as its source of truth—point to handoff instead.
