#!/bin/sh
set -eu
TEST_NAME=test-swe-reset
. "$(dirname "$0")/test-lib.sh"

new_scratch_repo

tid=20260103-reset

write_artifacts() {
  # $1 = Terminal State, $2 = optional verdict value (Pass 2)
  mkdir -p .work/handoff .work/memory .work/run .work/scripts .work/tmp .work/ledger
  printf '%s\n' '# Task Spec: Reset Test' '' "Task-ID: $tid" '' '## Amendments' 'None' \
    > .work/handoff/spec.md
  printf '%s\n' '# Task Intent' '' "Task-ID: $tid" '' '## Prompt' 'keep me' \
    '' '## Test Paths' '- `tests/**`' '' '## Decisions' 'None' \
    > .work/handoff/intent.md
  printf '%s\n' '# Execution Memory' '' "Task-ID: $tid" '- **Task:** test' '- **Pass:** 2' \
    > .work/memory/execute-memory.md
  printf '%s\n' '# Execution Evidence Bundle' '' "Task-ID: $tid" 'Pass: 2' '' \
    '## Terminal State' "$1" '' '## 1. Summary of Changes' 'test' \
    > .work/handoff/evidence.md
  printf '%s\n' '# Verification Verdict' '' "Task-ID: $tid" 'Evidence Pass: 2' '' \
    "- **Verdict:** \`${2:-}\`" > .work/handoff/verdict.md
  if [ -z "${2:-}" ]; then
    rm -f .work/handoff/verdict.md
  fi
  printf '%s\n' 'keep junk' > .work/handoff/junk.md
  printf '%s\n' 'abc123' > .work/run/base
  printf '%s\n' 'echo proof' > .work/scripts/proof.sh
  printf '%s\n' 'temp' > .work/tmp/scratch.txt
  printf '%s\n' '# Harden Ledger' '' '## Entries' 'None' \
    > .work/ledger/harden-candidates.md
}

# Refuse in-flight without confirmation.
write_artifacts IN_PROGRESS
run_cmd "$BIN_DIR/swe-reset"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-reset without --yes should refuse INTERRUPTED"; fi
assert_file_exists .work/handoff/evidence.md "evidence preserved on refusal"
assert_file_exists .work/memory/execute-memory.md "memory preserved on refusal"
assert_file_exists .work/run/base "run preserved on refusal"
assert_file_exists .work/scripts/proof.sh "scripts preserved on refusal"
assert_file_exists .work/tmp/scratch.txt "tmp preserved on refusal"
assert_file_exists .work/ledger/harden-candidates.md "ledger preserved on refusal"
assert_file_exists .work/handoff/spec.md "spec preserved on refusal"
assert_file_exists .work/handoff/intent.md "intent preserved on refusal"

# Refuses every in-flight state without --yes.
for spec_case in \
  "READY_FOR_VERIFY:" \
  "READY_FOR_VERIFY:CHANGES_REQUIRED" \
  "ESCALATE:" \
  "BOGUS_STATE:"
do
  terminal=${spec_case%%:*}
  verdict=${spec_case#*:}
  write_artifacts "$terminal" "$verdict"
  run_cmd "$BIN_DIR/swe-reset"
  if [ "$RUN_RC" -eq 0 ]; then
    fail "swe-reset should refuse $terminal/$verdict without --yes"
  fi
  assert_file_exists .work/handoff/evidence.md "evidence preserved for $terminal"
done

# --yes clears task state, preserves spec/intent and ledger.
write_artifacts IN_PROGRESS
run_cmd "$BIN_DIR/swe-reset" --yes
assert_eq 0 "$RUN_RC" "--yes should succeed (stderr: $RUN_ERR)"
assert_file_exists .work/handoff/spec.md "spec preserved"
assert_file_exists .work/handoff/intent.md "intent preserved"
assert_file_contains .work/handoff/intent.md "keep me" "intent content preserved"
assert_file_exists .work/ledger/harden-candidates.md "ledger preserved"
assert_file_contains .work/ledger/harden-candidates.md "Harden Ledger" "ledger content preserved"
assert_file_absent .work/handoff/evidence.md "evidence cleared"
assert_file_absent .work/handoff/verdict.md "verdict cleared"
assert_file_absent .work/handoff/junk.md "other handoff cleared"
assert_file_absent .work/memory/execute-memory.md "memory cleared"
assert_file_absent .work/run/base "run cleared"
assert_file_absent .work/scripts "scripts cleared"
assert_file_absent .work/tmp "tmp cleared"
if [ ! -d .work/handoff ] || [ ! -d .work/memory ] || [ ! -d .work/run ]; then
  fail "swe-reset must recreate handoff, memory, and run directories"
fi

# --drop-intent removes intent while preserving spec and ledger.
run_cmd "$BIN_DIR/swe-reset" --yes --drop-intent
assert_eq 0 "$RUN_RC" "--drop-intent should succeed (stderr: $RUN_ERR)"
assert_file_exists .work/handoff/spec.md "spec preserved with --drop-intent"
assert_file_absent .work/handoff/intent.md "intent removed with --drop-intent"
assert_file_exists .work/ledger/harden-candidates.md "ledger still preserved"

# --drop-spec removes spec while preserving ledger.
run_cmd "$BIN_DIR/swe-reset" --yes --drop-spec
assert_eq 0 "$RUN_RC" "--drop-spec should succeed (stderr: $RUN_ERR)"
assert_file_absent .work/handoff/spec.md "spec removed with --drop-spec"
assert_file_exists .work/ledger/harden-candidates.md "ledger preserved with --drop-spec"

# Alias flags work on an in-flight state.
write_artifacts ESCALATE
run_cmd "$BIN_DIR/swe-reset" -y
assert_eq 0 "$RUN_RC" "-y should clear in-flight state (stderr: $RUN_ERR)"
assert_file_absent .work/handoff/evidence.md "evidence cleared with -y"

# Idempotent when .work is absent; recreates expected directories.
rm -rf .work
run_cmd "$BIN_DIR/swe-reset"
assert_eq 0 "$RUN_RC" "reset with absent .work should succeed (stderr: $RUN_ERR)"
if [ ! -d .work/handoff ] || [ ! -d .work/memory ] || [ ! -d .work/run ]; then
  fail "reset with absent .work must recreate handoff, memory, and run"
fi
run_cmd "$BIN_DIR/swe-reset"
assert_eq 0 "$RUN_RC" "second reset should be idempotent (stderr: $RUN_ERR)"
if [ ! -d .work/handoff ] || [ ! -d .work/memory ] || [ ! -d .work/run ]; then
  fail "second reset must leave expected directories"
fi

printf 'PASS %s\n' "$TEST_NAME"
