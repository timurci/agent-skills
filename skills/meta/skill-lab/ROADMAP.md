# Skill Lab Roadmap

Maintainer notes only (intentionally kept out of `SKILL.md` so runtime context carries no future-work prose).

## Runtime evaluation / behavioral probing

If behavioral probing is added later, build it as a separate evaluation skill/workflow rather than folding it into `skill-lab`'s static review and drafting loop. Minimum prerequisites:

1. **Target runtime environment and permissions:** the user points the evaluator at a real workspace with the tools, fixtures, and permissions the target skill actually needs to run.
2. **Explicit model and provider selection:** ask the user which model(s) and provider(s) to run; never guess one or claim cross-model verification from a single model.
3. **Isolated checks:** fresh sessions and disposable working directories per run, baseline-exercised pass/fail predicates (`inconclusive` when the baseline never triggered the rule), and separate trigger tests for `model_invoked=yes` description edits.
