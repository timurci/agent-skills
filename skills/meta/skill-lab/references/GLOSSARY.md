# Skill Lab Glossary

Shared definitions for every lens.

- **Context tax:** Wasted, redundant, or competing content in a skill that dilutes attention or causes instruction drift, whether at rest from a frontmatter description when `model_invoked=yes` or on demand when the body loads.
- **Cognitive load:** Agent-side load made up of the number and scope of distinct tasks a skill asks the agent to perform, plus the procedures and branching that follow once the skill is loaded.
- **Null-effect pruning:** An edit that removes, collapses, or replaces an instruction, rule, or section with a more compact form without changing what the agent does.
- **Stale rules:** Rules, warnings, workarounds, or references retained from older models or earlier workflows that no longer change behavior.
- **Leading word:** A compact concept grounded in pretraining (for example `tight`, `red`, or `tracer bullet`) that steers execution or triggers a pointer in fewer tokens than a spelled-out explanation, gaining meaning through repeated use.
- **Information hierarchy:** The ladder of placement by immediacy: in-file step, then in-file reference, then deferred reference file behind a pointer, then script check/command behind a pointer.
- **Target tier:** The model capability a skill targets: `high` (decides well without exact instructions), `mid` (default; follows instructions well with small-to-moderate specification for reproducible cross-model behavior), or `low` (small models; need explicit handholding and concrete cues).
- **Instruction voice vs. output persona:** Instruction voice is the lean, unambiguous prose addressed to the agent executing a skill; output persona is an intentional user-facing tone or register requirement that shapes the generated deliverable.
