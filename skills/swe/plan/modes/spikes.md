# Throwaway Design Spikes

- **When to load:** `plan` Step 3 determines running throwaway code is cheaper than comparing designs on paper.
- **Returns to:** `plan` Step 3 (remaining Key Decisions).

## Steps

1. Ask one focused question naming **two** throwaway spikes and what each tests. Wait for user confirmation before building them.
2. Do **not** write spikes inside the repository. Build both exclusively under `/tmp/<iteration-id>/` (using the iteration ID from Step 1).
3. Run both spikes, present the observed results, and settle the Key Decision with the user.
4. Delete `/tmp/<iteration-id>/` spike files before handoff, and record only the chosen outcome and a one-line rejection reason for the unchosen spike in `.work/memory/plan.md`.
