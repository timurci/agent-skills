# Skill Lab Develop Guide

Develop mode only. Open this guide after routing to `develop <spec>`. Shared terms live in [glossary](GLOSSARY.md) and contracts in [contracts](CONTRACTS.md); link to them rather than restating them here.

## 1. Pin parameters

Ask the user once for the skill's scope and task class (the job the skill covers, what it excludes, and the family of inputs it must handle), the invocation mode (model-invoked or `disable-model-invocation: true`), and `target_tier` (default `mid`). If drafting from a completed run, keep that run as evidence and mark every repo-specific path, branch, or value for generalization.

## 2. Draft the minimal skill

Draft the smallest skill file that performs the pinned task class: strong leading words, explicit observable completion criteria, and invocation mode chosen in step 1. Keep procedures inline by default; delegate a deterministic multi-step procedure to a `scripts/*.sh` script only when the user explicitly asks for identical behavior or when removing the prose procedure and replacing it with a script alleviates high cognitive load. Strip repo-specific paths and details from the evidence run so the draft targets the task class. Keep one authoritative home per rule; point to `GLOSSARY.md` and `CONTRACTS.md` for shared definitions and contracts instead of copying them into the draft.

## 3. Hand off to Evaluate

Route the draft to Evaluate mode immediately through the orchestrator in [the skill entry point](../SKILL.md). Apply only approved refinements through the same Evaluate flow, then re-check findings and probe results before finishing.
