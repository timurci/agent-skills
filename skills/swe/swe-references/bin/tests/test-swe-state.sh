#!/bin/sh
set -eu
TEST_NAME=test-swe-state
. "$(dirname "$0")/test-lib.sh"

new_scratch_repo

tid=20260101-state
tid2=20260102-other

reset_work() {
  rm -rf .work
  mkdir -p .work/handoff .work/memory
}

write_memory() {
  mkdir -p .work/memory
  cat > .work/memory/execute-memory.md <<EOF
# Execution Memory

Task-ID: $1
- **Task:** test
- **Pass:** $2
EOF
}

write_spec() {
  mkdir -p .work/handoff
  cat > .work/handoff/spec.md <<EOF
# Task Spec: Test

Task-ID: $1

## 1. Intent & Outcome
test

## 2. Scope & Non-Goals
- **In Scope:** test
- **Non-Goals:** test

## 3. Module Seams & Boundary Types
- **Public Seam / Interface:** test
- **Boundary Parsing:** test
- **Relevant ADRs:** None

## 4. Ordered Verifiable Slices
1. slice

## 5. Runtime Verification & Evidence Required
- **Gate Command:** \`true\`
- **Runtime Proof:** test
- **Proof Target & Side Effects:** test
- **Known Baseline Failures:** None

## 6. Stopping & Escalation Rules
- test

## Amendments
${2:-None}
EOF
}

write_intent() {
  mkdir -p .work/handoff
  cat > .work/handoff/intent.md <<EOF
# Task Intent

Task-ID: $1

## Prompt
do the task

## Test Paths
- \`tests/**\`

## Decisions
${2:-None}
EOF
}

write_evidence() {
  mkdir -p .work/handoff
  cat > .work/handoff/evidence.md <<EOF
# Execution Evidence Bundle

Task-ID: $1
Pass: $2

## Terminal State
$3

## 1. Summary of Changes
test

## 2. Files Changed
- \`prod.txt\`: test

## 3. Before / After Proof
test

## 4. Residual Uncertainty & Assumptions
None
EOF
}

write_escalation() {
  cat >> .work/handoff/evidence.md <<EOF

## Escalation
- **Conflict:** test
- **Options:** option A or option B
- **Recommendation:** option A
- **Conflict Diff:** None
- **Decision:** $1
EOF
}

write_verdict() {
  mkdir -p .work/handoff
  cat > .work/handoff/verdict.md <<EOF
# Verification Verdict

Task-ID: $1
Evidence Pass: $2

- **Verdict:** \`$3\`
- **Proven:** test
- **Residual Uncertainty:** None
- **Blocking Issues:** None
- **Excuse Comments / Dead Code:** None
- **Merge Danger & Blast Radius:** Two-Way Door
EOF
}

expect_state() {
  expected=$1
  label=$2
  run_cmd "$BIN_DIR/swe-state"
  assert_eq 0 "$RUN_RC" "$label: exit (stderr: $RUN_ERR)"
  assert_eq "$expected" "$RUN_OUT" "$label"
}

expect_state_error() {
  label=$1
  run_cmd "$BIN_DIR/swe-state"
  if [ "$RUN_RC" -eq 0 ]; then
    fail "$label: expected nonzero exit, got [$RUN_OUT]"
  fi
  assert_eq 2 "$RUN_RC" "$label: exit code"
}

# Row: no memory => NEW_TASK
reset_work
expect_state NEW_TASK "no memory"

# Row: memory Task-ID missing => NEW_TASK
reset_work
printf '%s\n' '# Execution Memory' '' '- **Task:** test' '- **Pass:** 1' \
  > .work/memory/execute-memory.md
expect_state NEW_TASK "memory Task-ID missing"

# Row: memory Task-ID differs from spec => NEW_TASK
reset_work
write_spec "$tid"
write_memory "$tid2" 1
expect_state NEW_TASK "memory differs from spec"

# Row: memory Task-ID differs from intent => NEW_TASK
reset_work
write_intent "$tid"
write_memory "$tid2" 1
expect_state NEW_TASK "memory differs from intent"

# Row: spec and memory match but stale intent differs => NEW_TASK
reset_work
write_spec "$tid"
write_intent "$tid2"
write_memory "$tid" 1
expect_state NEW_TASK "stale intent differs despite spec match"

# Row: evidence Task-ID differs => NEW_TASK
reset_work
write_spec "$tid"
write_intent "$tid"
write_memory "$tid" 1
write_evidence "$tid2" 1 READY_FOR_VERIFY
expect_state NEW_TASK "evidence Task-ID differs"

# Row: NO_OP => FINISHED
reset_work
write_spec "$tid"
write_memory "$tid" 1
write_evidence "$tid" 1 NO_OP
expect_state FINISHED "NO_OP"

# Row: READY + APPROVED for current pass => FINISHED
reset_work
write_spec "$tid"
write_memory "$tid" 1
write_evidence "$tid" 1 READY_FOR_VERIFY
write_verdict "$tid" 1 APPROVED
expect_state FINISHED "READY with matching APPROVED"

# Row: READY + APPROVED for a later/other pass => NEEDS_VERIFY (stale verdict)
reset_work
write_spec "$tid"
write_memory "$tid" 2
write_evidence "$tid" 2 READY_FOR_VERIFY
write_verdict "$tid" 1 APPROVED
expect_state NEEDS_VERIFY "READY with stale APPROVED"

# Row: IN_PROGRESS => INTERRUPTED (interrupted pass 2)
reset_work
write_spec "$tid"
write_memory "$tid" 2
write_evidence "$tid" 2 IN_PROGRESS
expect_state INTERRUPTED "interrupted pass 2"

# Row: evidence missing with memory present => INTERRUPTED
reset_work
write_spec "$tid"
write_memory "$tid" 1
expect_state INTERRUPTED "evidence missing"

# Row: READY with verdict missing => NEEDS_VERIFY
reset_work
write_spec "$tid"
write_memory "$tid" 1
write_evidence "$tid" 1 READY_FOR_VERIFY
expect_state NEEDS_VERIFY "READY no verdict"

# Row: READY with older verdict => NEEDS_VERIFY
reset_work
write_spec "$tid"
write_memory "$tid" 2
write_evidence "$tid" 2 READY_FOR_VERIFY
write_verdict "$tid" 1 CHANGES_REQUIRED
expect_state NEEDS_VERIFY "READY with older verdict"

# Row: READY with newer verdict => NEEDS_VERIFY
reset_work
write_spec "$tid"
write_memory "$tid" 2
write_evidence "$tid" 2 READY_FOR_VERIFY
write_verdict "$tid" 3 CHANGES_REQUIRED
expect_state NEEDS_VERIFY "READY with newer verdict"

# Row: READY with verdict for another Task-ID => NEEDS_VERIFY
reset_work
write_spec "$tid"
write_memory "$tid" 1
write_evidence "$tid" 1 READY_FOR_VERIFY
write_verdict "$tid2" 1 CHANGES_REQUIRED
expect_state NEEDS_VERIFY "READY with verdict Task-ID mismatch"

# Row: READY + CHANGES_REQUIRED matching pass => CONTINUE
reset_work
write_spec "$tid"
write_memory "$tid" 2
write_evidence "$tid" 2 READY_FOR_VERIFY
write_verdict "$tid" 2 CHANGES_REQUIRED
expect_state CONTINUE "READY with CHANGES_REQUIRED current pass"

# Row: ESCALATE with no recorded decision => AWAITING_DECISION
reset_work
write_spec "$tid" "None"
write_memory "$tid" 1
write_evidence "$tid" 1 ESCALATE
expect_state AWAITING_DECISION "ESCALATE no decision"

# Row: ESCALATE resolved by spec Amendments => CONTINUE
reset_work
write_spec "$tid" '- `Resolves: Pass 1` — picked option A'
write_memory "$tid" 1
write_evidence "$tid" 1 ESCALATE
expect_state CONTINUE "ESCALATE resolved in spec amendments"

# Resolution for a different pass does not count
reset_work
write_spec "$tid" '- `Resolves: Pass 1` — picked option A'
write_memory "$tid" 2
write_evidence "$tid" 2 ESCALATE
expect_state AWAITING_DECISION "ESCALATE resolution pass mismatch"

# Row: ESCALATE resolved by intent Decisions => CONTINUE
reset_work
write_intent "$tid" '- `Resolves: Pass 2` — direct decision'
write_memory "$tid" 2
write_evidence "$tid" 2 ESCALATE
expect_state CONTINUE "ESCALATE resolved in intent decisions"

# ESCALATE with Decisions None => AWAITING_DECISION
reset_work
write_intent "$tid" "None"
write_memory "$tid" 1
write_evidence "$tid" 1 ESCALATE
expect_state AWAITING_DECISION "ESCALATE intent decisions none"

# ESCALATE with evidence Decision Pending => AWAITING_DECISION
reset_work
write_intent "$tid" "None"
write_memory "$tid" 1
write_evidence "$tid" 1 ESCALATE
write_escalation "Pending"
expect_state AWAITING_DECISION "ESCALATE evidence decision pending"

# ESCALATE with evidence Decision recorded => CONTINUE
reset_work
write_intent "$tid" "None"
write_memory "$tid" 1
write_evidence "$tid" 1 ESCALATE
write_escalation "chose option A"
expect_state CONTINUE "ESCALATE evidence decision recorded"

# ESCALATE with empty evidence Decision => AWAITING_DECISION
reset_work
write_intent "$tid" "None"
write_memory "$tid" 1
write_evidence "$tid" 1 ESCALATE
write_escalation ""
expect_state AWAITING_DECISION "ESCALATE evidence decision empty"

# Optional backticks around header values
reset_work
mkdir -p .work/handoff .work/memory
printf '%s\n' '# Task Spec: Test' '' "Task-ID: \`$tid\`" > .work/handoff/spec.md
printf '%s\n' '# Execution Memory' '' "Task-ID: \`$tid\`" '- **Task:** test' '- **Pass:** `1`' \
  > .work/memory/execute-memory.md
printf '%s\n' '# Execution Evidence Bundle' '' "Task-ID: $tid" 'Pass: `1`' '' \
  '## Terminal State' '`READY_FOR_VERIFY`' > .work/handoff/evidence.md
expect_state NEEDS_VERIFY "backticked header values"

# Unknown/missing Terminal State => exit 2
reset_work
write_spec "$tid"
write_memory "$tid" 1
write_evidence "$tid" 1 BOGUS_STATE
expect_state_error "unknown Terminal State"

reset_work
write_spec "$tid"
write_memory "$tid" 1
printf '%s\n' '# Execution Evidence Bundle' '' "Task-ID: $tid" 'Pass: 1' '' \
  '## Terminal State' '' > .work/handoff/evidence.md
expect_state_error "missing Terminal State"

printf 'PASS %s\n' "$TEST_NAME"
