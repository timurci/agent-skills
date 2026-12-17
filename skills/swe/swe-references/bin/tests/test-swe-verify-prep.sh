#!/bin/sh
set -eu
TEST_NAME=test-swe-verify-prep
. "$(dirname "$0")/test-lib.sh"

tid=20260105-verify
tid2=20260106-other

write_spec() {
  mkdir -p .work/handoff
  cat > .work/handoff/spec.md <<EOF
# Task Spec: Verify Test

Task-ID: $1

## 1. Intent & Outcome
test

## 2. Scope & Non-Goals
- **In Scope:** test
- **Non-Goals:** test
- **Test Paths:** \`tests/**\`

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
None
EOF
}

write_intent() {
  mkdir -p .work/handoff
  cat > .work/handoff/intent.md <<EOF
# Task Intent

Task-ID: $1

## Prompt
test

## Test Paths
- \`tests/**\`

## Decisions
None
EOF
}

write_evidence() {
  # $1 tid, $2 pass, $3 terminal, rest = §2 file paths
  _ev_tid=$1
  _ev_pass=$2
  _ev_terminal=$3
  shift 3
  mkdir -p .work/handoff
  {
    printf '%s\n' '# Execution Evidence Bundle' '' \
      "Task-ID: $_ev_tid" "Pass: $_ev_pass" '' \
      '## Terminal State' "$_ev_terminal" '' \
      '## 1. Summary of Changes' 'test' '' \
      '## 2. Files Changed'
    for _p in "$@"; do
      printf '%s\n' "- \`$_p\`: test"
    done
    printf '%s\n' '' '## 3. Before / After Proof' 'test' '' \
      '## 4. Residual Uncertainty & Assumptions' 'None'
  } > .work/handoff/evidence.md
}

write_verdict() {
  # $1 tid, $2 evidence pass, $3 verdict
  mkdir -p .work/handoff
  {
    printf '%s\n' '# Verification Verdict' '' \
      "Task-ID: $1" "Evidence Pass: $2" '' \
      "- **Verdict:** \`$3\`" \
      '- **Proven:** test' \
      '- **Residual Uncertainty:** None' \
      '- **Blocking Issues:** None' \
      '- **Excuse Comments / Dead Code:** None' \
      '- **Merge Danger & Blast Radius:** Two-Way Door'
  } > .work/handoff/verdict.md
}

write_base() {
  mkdir -p .work/run
  printf '%s\n' "$1" > .work/run/base
}

run_prep_ok() {
  _label=$1
  shift
  run_cmd "$BIN_DIR/swe-verify-prep" "$@"
  assert_eq 0 "$RUN_RC" "$_label (stderr: $RUN_ERR)"
  assert_contains "$RUN_OUT" "prep: ok" "$_label output"
  assert_not_contains "$RUN_OUT" "MISMATCH:" "$_label mismatch"
  assert_not_contains "$RUN_OUT" "files: mismatch" "$_label mismatch marker"
}

run_prep_fail() {
  _label=$1
  shift
  run_cmd "$BIN_DIR/swe-verify-prep" "$@"
  if [ "$RUN_RC" -eq 0 ]; then
    fail "$_label: expected nonzero exit, got [$RUN_OUT]"
  fi
}

# --- normal mode: committed diff since base ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_spec "$tid"
write_file src/committed.txt "committed content"
commit_all "add committed file"
write_evidence "$tid" 1 READY_FOR_VERIFY "src/committed.txt"
run_prep_ok "committed diff normal mode"
assert_file_contains .work/run/verify.files "src/committed.txt" "committed file listed"
assert_file_contains .work/run/verify.diff "committed content" "committed diff includes content"
assert_file_absent .work/run/verify.mismatch "no mismatch file"
assert_file_absent .work/run/verify.index "temp index cleaned"
assert_not_contains "$RUN_OUT" "$c1" "must not print base id"

# --- normal mode: untracked and modified worktree files ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_spec "$tid"
write_evidence "$tid" 1 READY_FOR_VERIFY "untracked.txt" "prod.txt"
write_file untracked.txt "new untracked content"
write_file prod.txt "modified prod content"
run_prep_ok "worktree plus untracked diff"
assert_file_contains .work/run/verify.files "untracked.txt" "untracked file listed"
assert_file_contains .work/run/verify.files "prod.txt" "modified file listed"
assert_file_contains .work/run/verify.diff "new untracked content" "untracked diff content"
assert_file_contains .work/run/verify.diff "modified prod content" "modified diff content"
assert_file_not_contains .work/run/verify.files ".work/" "ignored .work not in files"
assert_file_absent .work/run/verify.index "worktree temp index cleaned"

# --- fallback mode: range diff, no untracked, writes base if absent ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_file one.txt "one content"
commit_all "add one"
c2=$(git rev-parse HEAD)
write_file two.txt "two content"
commit_all "add two"
c3=$(git rev-parse HEAD)
write_file untracked.txt "untracked outside range"
run_prep_ok "range fallback" --base "$c1" --head "$c2"
assert_file_contains .work/run/verify.files "one.txt" "range file listed"
assert_file_not_contains .work/run/verify.files "two.txt" "commit after head excluded"
assert_file_not_contains .work/run/verify.files "untracked.txt" "untracked excluded in range"
assert_file_contains .work/run/verify.diff "one content" "range diff content"
assert_file_not_contains .work/run/verify.diff "two content" "range diff excludes later commit"
assert_not_contains "$RUN_OUT" "$c1" "must not print range base id"
assert_not_contains "$RUN_OUT" "$c2" "must not print range head id"
assert_eq "$c1" "$(cat .work/run/base)" "fallback writes base when absent"
assert_eq "$c2" "$(cat .work/run/head)" "fallback writes head when absent"

run_prep_fail "range base not ancestor of head" --base "$c3" --head "$c1"

# --- fallback never overwrites an existing in-flight base ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_file one.txt "one content"
commit_all "add one"
c2=$(git rev-parse HEAD)
write_file two.txt "two content"
commit_all "add two"
c3=$(git rev-parse HEAD)
write_base "$c2"
run_prep_ok "fallback preserves existing base" --base "$c1" --head "$c3"
assert_eq "$c2" "$(cat .work/run/base)" "existing base must not be overwritten"
assert_file_contains .work/run/verify.files "one.txt" "fallback diff includes one"
assert_file_contains .work/run/verify.files "two.txt" "fallback diff includes two"

# --- fallback requires both flags when evidence is absent ---
new_scratch_repo
c1=$(git rev-parse HEAD)
run_prep_fail "fallback with no args"
run_prep_fail "fallback with only --base" --base "$c1"
run_prep_fail "fallback with only --head" --head "$c1"
assert_file_absent .work/run/verify.diff "no diff written on missing fallback args"

# --- normal mode requires .work/run/base ---
new_scratch_repo
write_spec "$tid"
write_evidence "$tid" 1 READY_FOR_VERIFY "prod.txt"
run_prep_fail "normal mode missing base file"

# --- normal mode requires spec.md or intent.md ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_evidence "$tid" 1 READY_FOR_VERIFY
run_prep_fail "normal mode missing spec and intent"

# --- refuses IN_PROGRESS and non-READY_FOR_VERIFY evidence ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_spec "$tid"
write_evidence "$tid" 2 IN_PROGRESS
run_prep_fail "refuses IN_PROGRESS evidence"
write_evidence "$tid" 2 ESCALATE
run_prep_fail "refuses ESCALATE evidence"
write_evidence "$tid" 2 NO_OP
run_prep_fail "refuses NO_OP evidence"

# --- verdict / evidence pass pair checks ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_spec "$tid"
write_evidence "$tid" 2 READY_FOR_VERIFY

write_verdict "$tid" 3 APPROVED
run_prep_fail "refuses verdict for later pass"

write_verdict "$tid" 2 APPROVED
run_prep_fail "refuses APPROVED for same evidence pass"

write_verdict "$tid" 2 CHANGES_REQUIRED
run_prep_fail "refuses CHANGES_REQUIRED for same evidence pass"

write_verdict "$tid2" 1 CHANGES_REQUIRED
run_prep_fail "refuses verdict with different Task-ID"

write_verdict "$tid" 1 CHANGES_REQUIRED
run_prep_ok "allows stale verdict from older pass"

# --- §2 files vs diff mismatch ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_spec "$tid"
write_file one.txt "one content"
write_file extra.txt "extra content"
write_evidence "$tid" 1 READY_FOR_VERIFY "one.txt" "missing.txt"
run_cmd "$BIN_DIR/swe-verify-prep"
assert_eq 0 "$RUN_RC" "mismatch still exits 0 (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "MISMATCH:" "mismatch marker printed"
assert_contains "$RUN_OUT" "prep: ok" "mismatch prep ok marker"
assert_contains "$RUN_OUT" "files: mismatch" "mismatch files marker"
assert_file_contains .work/run/verify.mismatch "missing-in-diff: missing.txt" "mismatch file missing-in-diff"
assert_file_contains .work/run/verify.mismatch "missing-in-evidence: extra.txt" "mismatch file missing-in-evidence"
assert_file_not_contains .work/run/verify.mismatch "one.txt" "matching file not in mismatch"
assert_file_contains .work/run/verify.files "one.txt" "mismatch files has one"
assert_file_contains .work/run/verify.files "extra.txt" "mismatch files has extra"

write_evidence "$tid" 1 READY_FOR_VERIFY "one.txt" "extra.txt"
run_prep_ok "fixed §2 files no mismatch"
assert_file_absent .work/run/verify.mismatch "mismatch file removed on success"

# --- Task-ID consistency with spec/intent ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_spec "$tid2"
write_evidence "$tid" 1 READY_FOR_VERIFY
run_prep_fail "refuses spec Task-ID mismatch"

new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_intent "$tid"
write_evidence "$tid" 1 READY_FOR_VERIFY
run_prep_ok "intent Task-ID match"
write_intent "$tid2"
run_prep_fail "refuses intent Task-ID mismatch"

# --- validates base file contents and ancestry ---
new_scratch_repo
main_branch=$(git symbolic-ref --short HEAD)
c1=$(git rev-parse HEAD)
write_spec "$tid"
write_evidence "$tid" 1 READY_FOR_VERIFY
blob=$(git hash-object .gitignore)
short=$(git rev-parse --short HEAD)
zeros=0000000000000000000000000000000000000000
for bad in "not-a-commit" "$zeros" "$blob" "$short"; do
  write_base "$bad"
  run_prep_fail "refuses invalid base [$bad]"
done

git checkout -q -b side
write_file side.txt "side"
commit_all "side commit"
side_sha=$(git rev-parse HEAD)
git checkout -q "$main_branch"
write_base "$side_sha"
run_prep_fail "refuses non-ancestor base commit"

# --- intent mode: no evidence, intent.md + base, worktree diff incl untracked ---
new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_intent "$tid"
write_file work.txt "changed"
run_prep_ok "intent mode accepts intent.md + base without evidence"
assert_file_contains .work/run/verify.diff "work.txt" "intent mode diff includes worktree change"
assert_file_contains .work/run/verify.files "work.txt" "intent mode files includes worktree change"

new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
run_prep_fail "no evidence, no intent, no range is refused"

new_scratch_repo
c1=$(git rev-parse HEAD)
write_base "$c1"
write_intent "bad-tid"
run_prep_fail "intent mode refuses invalid intent Task-ID"

printf 'PASS %s\n' "$TEST_NAME"
