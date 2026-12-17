#!/bin/sh
# Tests for swe-lint (artifacts, templates, ledger validation, Task-ID consistency).

set -u

tests_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
swe_lint="$tests_dir/../swe-lint"
refs_dir="$tests_dir/../.."

tmp=$(mktemp -d "${TMPDIR:-/tmp}/test-swe-lint.XXXXXX")
cleanup() {
  [ -n "$tmp" ] && [ -d "$tmp" ] && rm -rf "$tmp"
}
trap cleanup EXIT INT TERM HUP

failures=0
pass_count=0

pass() {
  pass_count=$((pass_count + 1))
}

fail() {
  failures=$((failures + 1))
  printf 'FAIL: %s\n' "$1" >&2
}

run_ok() {
  desc=$1
  shift
  if "$@" >"$tmp/out" 2>"$tmp/err"; then
    pass
  else
    fail "$desc"
    printf '  command: %s\n' "$*" >&2
    printf '  stdout: %s\n' "$(cat "$tmp/out")" >&2
    printf '  stderr: %s\n' "$(cat "$tmp/err")" >&2
  fi
}

run_fail() {
  desc=$1
  shift
  if "$@" >"$tmp/out" 2>"$tmp/err"; then
    fail "$desc (expected nonzero exit)"
    printf '  stdout: %s\n' "$(cat "$tmp/out")" >&2
  else
    pass
  fi
}

# ---------------------------------------------------------------------------
# Valid artifact fixtures
# ---------------------------------------------------------------------------
base="$tmp/base"
mkdir -p "$base/handoff" "$base/memory" "$base/ledger"

cat > "$base/handoff/spec.md" <<'EOF'
# Task Spec: Demo Task

Task-ID: 20260101-demo-task

## 1. Intent & Outcome
Make the demo behavior work.

## 2. Scope & Non-Goals
- **In Scope:** `src/demo.sh`.
- **Non-Goals:** Nothing outside src.
- **Test Paths:** `tests/*.sh`, `src/demo.sh`

## 3. Module Seams & Boundary Types
- **Public Seam / Interface:** `demo()` function.
- **Boundary Parsing:** Parse CLI args.
- **Relevant ADRs:** None.

## 4. Ordered Verifiable Slices
1. Add behavior.

## 5. Runtime Verification & Evidence Required
- **Gate Command:** `sh tests/run.sh`
- **Runtime Proof:** Run demo and observe ok.
- **Proof Target & Side Effects:** Only writes inside `.work/tmp/`.
- **Known Baseline Failures:** None.

## 6. Stopping & Escalation Rules
- Return `NO_OP` if: the behavior already exists.
- Return `ESCALATE` if: a destructive change is required.

## Amendments
None
EOF

cat > "$base/handoff/intent.md" <<'EOF'
# Task Intent

Task-ID: 20260101-demo-task

## Prompt
Please make the demo work.

## Test Paths
- `tests/*.sh`

## Decisions
None
EOF

cat > "$base/handoff/evidence.md" <<'EOF'
# Execution Evidence Bundle

Task-ID: 20260101-demo-task
Pass: 1

## Terminal State
READY_FOR_VERIFY

## Escalation (only when Terminal State is ESCALATE)
- **Conflict:** None
- **Options:** None
- **Recommendation:** None
- **Conflict Diff:** None
- **Decision:** Pending

## 1. Summary of Changes
Added the demo behavior.

## 2. Files Changed
- `src/demo.sh`: implement demo

## 3. Before / After Proof
### Before
Command: `sh tests/run.sh`
- **Result:** failed

### After
Gate Command: `sh tests/run.sh` → PASS
Runtime Command: `sh src/demo.sh`
Proof Artifacts: `None`
- **Result:** ok exit 0

## 4. Residual Uncertainty & Assumptions
None.
EOF

cat > "$base/handoff/verdict.md" <<'EOF'
# Verification Verdict

Task-ID: 20260101-demo-task
Evidence Pass: 1

- **Verdict:** `APPROVED`
- **Proven:** Gate and runtime proof re-executed.
- **Residual Uncertainty:** None.
- **Blocking Issues:** None.
- **Excuse Comments / Dead Code:** None.
- **Merge Danger & Blast Radius:** Two-Way Door.
EOF

cat > "$base/memory/execute-memory.md" <<'EOF'
# Execution Memory

Task-ID: 20260101-demo-task

- **Task:** Demo Task
- **Pass:** `1`
- **Checkpoint:** `impl` — done so far
- **Before:** `sh tests/run.sh` → failed
- **Bug Reproduced:** yes — tests/run.sh

## Contract Tests
- `tests/run.sh` — demo behavior

## Open Work & Blockers
- None

## Key Facts & Dead Ends
- None

## Pass Log
- `Pass 1: implemented — added demo`
EOF

cat > "$base/memory/verify-memory.md" <<'EOF'
# Verification Memory

Task-ID: 20260101-demo-task

- **Task:** Demo Task
- **Passes:** `1`

## Cleared
- demo behavior — `sh tests/run.sh`

## Pass Log
- `Pass 1: APPROVED — ok`
EOF

cat > "$base/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
### demo-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260101-other-task`, `20260102-another-task`
- **Status:** `open`
- **Probe:** `grep -q demo src/demo.sh`
- **Seen:**
  - `src/demo.sh:10 @ 20260101-other-task`
  - `src/demo.sh:12 @ 20260102-another-task`
EOF

work="$tmp/work"
new_work() {
  rm -rf "$tmp/work"
  cp -R "$base" "$tmp/work"
  work="$tmp/work"
}

# Valid artifact tree and explicit files.
new_work
run_ok "valid --work tree" "$swe_lint" --work "$work"
[ "$(cat "$tmp/out")" = "lint: ok" ] && pass || fail "valid run should print 'lint: ok'"

new_work
run_ok "valid explicit files" "$swe_lint" \
  "$work/handoff/spec.md" \
  "$work/handoff/intent.md" \
  "$work/handoff/evidence.md" \
  "$work/handoff/verdict.md" \
  "$work/memory/execute-memory.md" \
  "$work/memory/verify-memory.md" \
  "$work/ledger/harden-candidates.md"

# Empty ledger with None is valid.
new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
None
EOF
run_ok "empty ledger with None" "$swe_lint" --work "$work"

# Declined status is valid.
new_work
sed 's/`open`/`declined (n=2)`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_ok "declined status" "$swe_lint" --work "$work"

# Ledger Task-IDs are ignored for cross-artifact consistency.
new_work
run_ok "ledger task IDs ignored in consistency check" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Valid spec variants: None in §6, prose separators in Test Paths.
# ---------------------------------------------------------------------------

# §6 allows None when a task needs no triggers beyond execute's invariants.
new_work
awk '
  /^## Amendments$/ && !done { print "None"; print ""; done = 1 }
  /^- Return `(NO_OP|ESCALATE)` if:/ { next }
  { print }
' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_ok "spec section 6 None accepted" "$swe_lint" --work "$work"

# §6 None still accepted when the template's italic guidance line is retained.
new_work
awk '
  /^## 6\./ { print; print "_Only per-task triggers beyond the generic invariants._"; next }
  /^## Amendments$/ && !done { print "None"; print ""; done = 1 }
  /^- Return `(NO_OP|ESCALATE)` if:/ { next }
  { print }
' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_ok "spec section 6 None with retained template guidance" "$swe_lint" --work "$work"

# Backticked Test Paths globs may be joined by prose connectors like "and".
new_work
sed 's/^- \*\*Test Paths:\*\*.*/- **Test Paths:** `tests\/*.sh` and `src\/demo.sh`/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_ok "spec Test Paths prose separator and" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Test Paths:\*\*.*/- **Test Paths:** `tests\/*.sh`, `src\/demo.sh` and `tests\/run.sh`/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_ok "spec Test Paths comma and prose separator" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Invalid spec artifacts
# ---------------------------------------------------------------------------
new_work
grep -v '^## Amendments$' "$work/handoff/spec.md" > "$tmp/x" && mv "$tmp/x" "$work/handoff/spec.md"
run_fail "spec missing Amendments heading" "$swe_lint" --work "$work"

new_work
sed 's/^Task-ID: .*/Task-ID: 2026-bad/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_fail "spec invalid Task-ID" "$swe_lint" --work "$work"

new_work
grep -v 'Test Paths' "$work/handoff/spec.md" > "$tmp/x" && mv "$tmp/x" "$work/handoff/spec.md"
run_fail "spec missing Test Paths" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Test Paths:\*\*.*/- **Test Paths:** tests\/*.sh/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_fail "spec unbackticked Test Paths" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Test Paths:\*\*.*/- **Test Paths:** `<glob>`/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_fail "spec placeholder Test Paths outside templates" "$swe_lint" --work "$work"

new_work
sed 's/^## 3\. Module Seams & Boundary Types$/## 3. Seams/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_fail "spec missing required heading" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Public Seam \/ Interface:\*\*.*/- **Public Seam \/ Interface:** <seam>/' "$base/handoff/spec.md" > "$work/handoff/spec.md"
run_fail "spec placeholder-only field outside templates" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Invalid intent artifacts
# ---------------------------------------------------------------------------
new_work
sed 's/^Task-ID: .*/Task-ID: 20260102-other-task/' "$base/handoff/intent.md" > "$work/handoff/intent.md"
run_fail "intent Task-ID mismatch" "$swe_lint" --work "$work"

new_work
grep -v '^## Prompt$' "$work/handoff/intent.md" > "$tmp/x" && mv "$tmp/x" "$work/handoff/intent.md"
run_fail "intent missing Prompt heading" "$swe_lint" --work "$work"

new_work
sed 's/^- `tests\/\*\.sh`/- tests\/*.sh/' "$base/handoff/intent.md" > "$work/handoff/intent.md"
run_fail "intent unbackticked Test Paths" "$swe_lint" --work "$work"

new_work
sed 's/^## Decisions$/## Decisions\nNot a bullet/' "$base/handoff/intent.md" > "$work/handoff/intent.md"
run_fail "intent Decisions non-bullet" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Invalid evidence artifacts
# ---------------------------------------------------------------------------
new_work
sed 's/^READY_FOR_VERIFY$/DONE/' "$base/handoff/evidence.md" > "$work/handoff/evidence.md"
run_fail "evidence invalid Terminal State" "$swe_lint" --work "$work"

new_work
sed 's/^READY_FOR_VERIFY$/ESCALATE/' "$base/handoff/evidence.md" | grep -v '^- \*\*Decision:\*\*' > "$work/handoff/evidence.md"
run_fail "ESCALATE missing Decision field" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Conflict Diff:\*\*.*//' "$base/handoff/evidence.md" | sed 's/^READY_FOR_VERIFY$/ESCALATE/' > "$work/handoff/evidence.md"
run_fail "ESCALATE missing Conflict Diff field" "$swe_lint" --work "$work"

new_work
sed 's/^Pass: .*/Pass: one/' "$base/handoff/evidence.md" > "$work/handoff/evidence.md"
run_fail "evidence non-integer Pass" "$swe_lint" --work "$work"

new_work
sed 's/^- `src\/demo.sh`: implement demo$/- src\/demo.sh implement demo/' "$base/handoff/evidence.md" > "$work/handoff/evidence.md"
run_fail "evidence malformed Files Changed bullet" "$swe_lint" --work "$work"

new_work
sed '/^Gate Command:/d' "$base/handoff/evidence.md" > "$work/handoff/evidence.md"
run_fail "evidence missing Gate Command" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Invalid verdict artifacts
# ---------------------------------------------------------------------------
new_work
sed '1s/^# Verification Verdict$/# Wrong Verdict Title/' "$base/handoff/verdict.md" > "$work/handoff/verdict.md"
run_fail "verdict wrong title" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Verdict:\*\*.*/- **Verdict:** `MAYBE`/' "$base/handoff/verdict.md" > "$work/handoff/verdict.md"
run_fail "verdict invalid enum" "$swe_lint" --work "$work"

new_work
sed 's/^Evidence Pass: .*/Evidence Pass: one/' "$base/handoff/verdict.md" > "$work/handoff/verdict.md"
run_fail "verdict non-integer Evidence Pass" "$swe_lint" --work "$work"

new_work
grep -v '^- \*\*Proven:\*\*' "$base/handoff/verdict.md" > "$work/handoff/verdict.md"
run_fail "verdict missing Proven field" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Invalid memory artifacts
# ---------------------------------------------------------------------------
new_work
sed 's/^- \*\*Checkpoint:\*\*.*/- **Checkpoint:** `deploy` — bad/' "$base/memory/execute-memory.md" > "$work/memory/execute-memory.md"
run_fail "execute-memory invalid Checkpoint" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Pass:\*\*.*/- **Pass:** many/' "$base/memory/execute-memory.md" > "$work/memory/execute-memory.md"
run_fail "execute-memory non-integer Pass" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Passes:\*\*.*/- **Passes:** many/' "$base/memory/verify-memory.md" > "$work/memory/verify-memory.md"
run_fail "verify-memory non-integer Passes" "$swe_lint" --work "$work"

new_work
grep -v '^## Cleared$' "$base/memory/verify-memory.md" > "$work/memory/verify-memory.md"
run_fail "verify-memory missing Cleared heading" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Invalid ledger artifacts
# ---------------------------------------------------------------------------
new_work
grep -v '^- \*\*Probe:\*\*' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger missing Probe" "$swe_lint" --work "$work"

new_work
grep -v '^- \*\*Status:\*\*' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger missing Status" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Probe:\*\*.*/- **Probe:** `rm -rf .`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger non-read-only Probe" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Probe:\*\*.*/- **Probe:** `grep -q x src\/demo.sh; rm -rf .`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger probe with shell separator" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `rg --pre /tmp/x`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger rg --pre probe" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `rg "--pre" x`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger quote-obfuscated rg --pre probe" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `rg --pr${x}e /tmp/x`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger probe with parameter expansion" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `rg $'\''--pre'\'' /tmp/x`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger probe with ANSI-C quoting" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `git grep --open-files-in-pager=/bin/sh x`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger git grep --open-files-in-pager probe" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `git grep --textconv x`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger git grep --textconv probe" "$swe_lint" --work "$work"

new_work
sed 's|^- \*\*Probe:\*\*.*|- **Probe:** `grep -q '\''^demo$'\'' src/demo.sh`|' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_ok "ledger quoted regex end-anchor probe" "$swe_lint" --work "$work"

# Seen paths containing @ (scoped packages) parse on the last @.
new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
### scoped-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260101-other-task`
- **Status:** `open`
- **Probe:** `grep -q demo packages/@scope/pkg/a.ts`
- **Seen:**
  - `packages/@scope/pkg/a.ts:10 @ 20260101-other-task`
EOF
run_ok "ledger @scope Seen path" "$swe_lint" --work "$work"

# Expansion smuggling ($* / $@) and rg --hostname-bin must be rejected.
new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
### demo-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260101-other-task`, `20260102-another-task`
- **Status:** `open`
- **Probe:** `grep -q $* src/demo.sh`
- **Seen:**
  - `src/demo.sh:10 @ 20260101-other-task`
  - `src/demo.sh:12 @ 20260102-another-task`
EOF
run_fail 'ledger probe with $* smuggling' "$swe_lint" --work "$work"

new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
### demo-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260101-other-task`, `20260102-another-task`
- **Status:** `open`
- **Probe:** `grep -q $@ src/demo.sh`
- **Seen:**
  - `src/demo.sh:10 @ 20260101-other-task`
  - `src/demo.sh:12 @ 20260102-another-task`
EOF
run_fail 'ledger probe with $@ smuggling' "$swe_lint" --work "$work"

new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
### demo-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260101-other-task`, `20260102-another-task`
- **Status:** `open`
- **Probe:** `rg --hostname-bin=/tmp/x demo src/demo.sh`
- **Seen:**
  - `src/demo.sh:10 @ 20260101-other-task`
  - `src/demo.sh:12 @ 20260102-another-task`
EOF
run_fail "ledger rg --hostname-bin= probe" "$swe_lint" --work "$work"

new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
### demo-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260101-other-task`, `20260102-another-task`
- **Status:** `open`
- **Probe:** `rg --hostname-bin /tmp/x demo src/demo.sh`
- **Seen:**
  - `src/demo.sh:10 @ 20260101-other-task`
  - `src/demo.sh:12 @ 20260102-another-task`
EOF
run_fail "ledger rg --hostname-bin probe" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Status:\*\*.*/- **Status:** `closed`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger invalid Status" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Kind:\*\*.*/- **Kind:** `bogus`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger invalid Kind" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Task-IDs:\*\*.*/- **Task-IDs:** `20260101-other-task`, `20260101-other-task`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger duplicate Task-IDs" "$swe_lint" --work "$work"

new_work
sed 's/^- \*\*Task-IDs:\*\*.*/- **Task-IDs:** `bad-id`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger invalid Task-ID" "$swe_lint" --work "$work"

new_work
sed 's/  - `src\/demo.sh:10 @ 20260101-other-task`/  - `src\/demo.sh @ 20260101-other-task`/' "$base/ledger/harden-candidates.md" > "$work/ledger/harden-candidates.md"
run_fail "ledger Seen missing line number" "$swe_lint" --work "$work"

new_work
cat >> "$work/ledger/harden-candidates.md" <<'EOF'

### demo-pattern
- **Kind:** `smell`
- **Task-IDs:** `20260103-third-task`
- **Status:** `open`
- **Probe:** `grep -q demo src/demo.sh`
- **Seen:**
  - `src/demo.sh:14 @ 20260103-third-task`
EOF
run_fail "ledger duplicate entry name" "$swe_lint" --work "$work"

new_work
cat > "$work/ledger/harden-candidates.md" <<'EOF'
# Harden Ledger

## Entries
EOF
run_fail "empty ledger without None" "$swe_lint" --work "$work"

# ---------------------------------------------------------------------------
# Cross-artifact Task-ID consistency
# ---------------------------------------------------------------------------
new_work
sed 's/^Task-ID: .*/Task-ID: 20260102-other-task/' "$base/handoff/verdict.md" > "$work/handoff/verdict.md"
run_fail "cross-artifact Task-ID mismatch (--work)" "$swe_lint" --work "$work"
run_fail "cross-artifact Task-ID mismatch (explicit files)" "$swe_lint" \
  "$work/handoff/spec.md" "$work/handoff/intent.md" "$work/handoff/evidence.md" \
  "$work/handoff/verdict.md" "$work/memory/execute-memory.md" "$work/memory/verify-memory.md"

# ---------------------------------------------------------------------------
# Unknown explicit filenames are an error, not a silent lint: ok.
# ---------------------------------------------------------------------------
new_work
printf '# Notes\n\nSome prose.\n' > "$work/handoff/notes.md"
run_fail "unknown explicit filename" "$swe_lint" "$work/handoff/notes.md"
if grep -Fxq "lint: ok" "$tmp/out"; then
  fail "unknown explicit filename must not print 'lint: ok'"
else
  pass
fi

new_work
printf '# Notes\n\nSome prose.\n' > "$work/handoff/notes.md"
run_fail "unknown explicit filename alongside valid file" "$swe_lint" \
  "$work/handoff/spec.md" "$work/handoff/notes.md"

# ---------------------------------------------------------------------------
# Templates mode
# ---------------------------------------------------------------------------
tmpl_base="$tmp/tmpl-base"
mkdir -p "$tmpl_base/swe-references/bin"
cp "$swe_lint" "$tmpl_base/swe-references/bin/swe-lint"
cp "$tests_dir/../swe-lib.sh" "$tmpl_base/swe-references/bin/swe-lib.sh"
chmod +x "$tmpl_base/swe-references/bin/swe-lint"

cat > "$tmpl_base/swe-references/spec-template.md" <<'EOF'
# Task Spec: <Title>

Task-ID: <YYYYMMDD-slug>

## 1. Intent & Outcome
<outcome>

## 2. Scope & Non-Goals
- **In Scope:** <scope>
- **Non-Goals:** <nongoals>
- **Test Paths:** `<glob>`, `<glob>`

## 3. Module Seams & Boundary Types
- **Public Seam / Interface:** <seam>
- **Boundary Parsing:** <parse>
- **Relevant ADRs:** <adrs>

## 4. Ordered Verifiable Slices
1. <slice>

## 5. Runtime Verification & Evidence Required
- **Gate Command:** `<cmd>`
- **Runtime Proof:** <proof>
- **Proof Target & Side Effects:** <target>
- **Known Baseline Failures:** <baseline>

## 6. Stopping & Escalation Rules
- Return `NO_OP` if: <trigger>
- Return `ESCALATE` if: <trigger>

## Amendments
<None, or entries: `Resolves: Pass <n>` — <what changed>.>
EOF

cat > "$tmpl_base/swe-references/intent-template.md" <<'EOF'
# Task Intent

Task-ID: <YYYYMMDD-slug>

## Prompt
<verbatim prompt>

## Test Paths
- `<glob>`

## Decisions
<None, or bullets; escalation resolutions use `Resolves: Pass <n>` — decision.>
EOF

cat > "$tmpl_base/swe-references/evidence-template.md" <<'EOF'
# Execution Evidence Bundle

Task-ID: <YYYYMMDD-slug>
Pass: <n>

## Terminal State
<`READY_FOR_VERIFY` | `NO_OP` | `ESCALATE` | `IN_PROGRESS` — one on its own line>

## Escalation (only when Terminal State is `ESCALATE`)
- **Conflict:** <conflict>
- **Options:** <options>
- **Recommendation:** <recommendation>
- **Conflict Diff:** <path or None>
- **Decision:** <decision or Pending>

## 1. Summary of Changes
<summary>

## 2. Files Changed
- `<path>`: <purpose>

## 3. Before / After Proof
### Before
Command: `<command>`
- **Result:** <result>

### After
Gate Command: `<gate>` → `<pass>`
Runtime Command: `<runtime>`
Proof Artifacts: `<artifacts or None>`
- **Result:** <result>

## 4. Residual Uncertainty & Assumptions
<residual>
EOF

cat > "$tmpl_base/swe-references/verdict-template.md" <<'EOF'
# Verification Verdict

Task-ID: <YYYYMMDD-slug>
Evidence Pass: <n>

- **Verdict:** `APPROVED` | `CHANGES_REQUIRED`
- **Proven:** <proven>
- **Residual Uncertainty:** <residual>
- **Blocking Issues:** <blocking>
- **Excuse Comments / Dead Code:** <excuse>
- **Merge Danger & Blast Radius:** <danger>
EOF

cat > "$tmpl_base/swe-references/execute-memory-template.md" <<'EOF'
# Execution Memory

Task-ID: <YYYYMMDD-slug>

- **Task:** <task>
- **Pass:** `<n>`
- **Checkpoint:** `<baseline|tests|snapshot|impl|proof>` — <done so far>
- **Before:** `<command>` → `<result>`
- **Bug Reproduced:** `N/A` | `yes — <path>` | `no (NO_OP)`

## Contract Tests
- `<test>` — <behavior>

## Open Work & Blockers
- <blocker>

## Key Facts & Dead Ends
- <fact>

## Pass Log
- `Pass <n>: <outcome> — <summary>`
EOF

cat > "$tmpl_base/swe-references/verify-memory-template.md" <<'EOF'
# Verification Memory

Task-ID: <YYYYMMDD-slug>

- **Task:** <task>
- **Passes:** `<n>`

## Cleared
- <item> — <command>

## Pass Log
- `Pass <n>: <verdict> — <summary>`
EOF

cat > "$tmpl_base/swe-references/harden-candidates-template.md" <<'EOF'
# Harden Ledger

## Entries
### <short-pattern-name>
- **Kind:** `smell` | `gap`
- **Task-IDs:** `<YYYYMMDD-slug>`, `<YYYYMMDD-slug>`
- **Status:** `open` | `declined (n=<count>)`
- **Probe:** `<read-only command>`
- **Seen:**
  - `<file:line> @ <YYYYMMDD-slug>`
EOF

fixture="$tmp/fixture"
new_fixture() {
  rm -rf "$tmp/fixture"
  cp -R "$tmpl_base" "$tmp/fixture"
  fixture="$tmp/fixture"
}
new_fixture
run_ok "templates mode valid fixture" "$fixture/swe-references/bin/swe-lint" --templates

new_fixture
grep -v 'Test Paths' "$fixture/swe-references/spec-template.md" > "$tmp/x" && mv "$tmp/x" "$fixture/swe-references/spec-template.md"
run_fail "templates mode missing spec label" "$fixture/swe-references/bin/swe-lint" --templates

new_fixture
grep -v '^## Amendments$' "$fixture/swe-references/spec-template.md" > "$tmp/x" && mv "$tmp/x" "$fixture/swe-references/spec-template.md"
run_fail "templates mode missing spec heading" "$fixture/swe-references/bin/swe-lint" --templates

new_fixture
grep -v 'Probe' "$fixture/swe-references/harden-candidates-template.md" > "$tmp/x" && mv "$tmp/x" "$fixture/swe-references/harden-candidates-template.md"
run_fail "templates mode missing ledger probe label" "$fixture/swe-references/bin/swe-lint" --templates

new_fixture
rm -f "$fixture/swe-references/intent-template.md"
run_fail "templates mode missing template file" "$fixture/swe-references/bin/swe-lint" --templates

# Run against the repo templates themselves if all are present.
if [ -f "$refs_dir/spec-template.md" ] && [ -f "$refs_dir/intent-template.md" ] && \
   [ -f "$refs_dir/evidence-template.md" ] && [ -f "$refs_dir/verdict-template.md" ] && \
   [ -f "$refs_dir/execute-memory-template.md" ] && [ -f "$refs_dir/verify-memory-template.md" ] && \
   [ -f "$refs_dir/harden-candidates-template.md" ]; then
  run_ok "templates mode repo templates" "$swe_lint" --templates
fi

printf 'test-swe-lint: %s passed, %s failed\n' "$pass_count" "$failures"
if [ "$failures" -ne 0 ]; then
  exit 1
fi
exit 0
