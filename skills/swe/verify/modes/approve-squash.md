# `APPROVED` Post-Verdict Offer

- **When to load:** `verify` Step 4 when `verdict.md` is `APPROVED`.
- **Returns to:** `Stop`.

## Steps

1. Offer (do **not** auto-run) two choices:
   - Run `$SKILL/scripts/work.sh squash` and create a single commit from the staged changes, **or**
   - Keep the recorded pass commits as-is.
2. Run `work.sh squash` and commit **only** after the user explicitly accepts that option.
3. Optionally mention that grounded prevention candidates were recorded in `.work/ledger/patterns.md` for `/skill:harden`. Stop.
