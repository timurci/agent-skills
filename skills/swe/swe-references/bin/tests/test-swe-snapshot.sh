#!/bin/sh
set -eu
TEST_NAME=test-swe-snapshot
. "$(dirname "$0")/test-lib.sh"

tid=20260104-snapshot

write_spec_globs() {
  mkdir -p .work/handoff
  cat > .work/handoff/spec.md <<EOF
# Task Spec: Snapshot Test

Task-ID: $tid

## 1. Intent & Outcome
test

## 2. Scope & Non-Goals
- **In Scope:** test
- **Non-Goals:** test
- **Test Paths:** \`tests/**\`, \`test_*.sh\`, \`tests/case[0-9]_?.sh\`, \`**/fixtures/*.json\`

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

write_intent_globs() {
  mkdir -p .work/handoff
  cat > .work/handoff/intent.md <<EOF
# Task Intent

Task-ID: $tid

## Prompt
test snapshot rollback

## Test Paths
- \`tests/**\`
- \`test_*.sh\`

## Decisions
None
EOF
}

# --- save/pre snapshot behavior ---
new_scratch_repo
write_spec_globs
write_file tests/new_test.sh "echo test"
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "snapshot save (stderr: $RUN_ERR)"
assert_file_exists .work/run/pre-impl.tree "pre-impl.tree written"
assert_file_absent .work/run/pre-impl.index "pre-impl.index cleaned"
tree=$(cat .work/run/pre-impl.tree)
if ! git ls-tree -r --name-only "$tree" | grep -Fxq "tests/new_test.sh"; then
  fail "save snapshot should include untracked test file"
fi

run_cmd "$BIN_DIR/swe-snapshot" save
if [ "$RUN_RC" -eq 0 ]; then fail "save should refuse to overwrite existing snapshot"; fi
assert_eq "$tree" "$(cat .work/run/pre-impl.tree)" "snapshot preserved on refusal"

rm -f .work/run/pre-impl.tree
run_cmd "$BIN_DIR/swe-snapshot" pre
assert_eq 0 "$RUN_RC" "snapshot pre alias (stderr: $RUN_ERR)"
assert_file_exists .work/run/pre-impl.tree "pre alias wrote snapshot"

# --- delta: production-only changes have no violations ---
new_scratch_repo
write_spec_globs
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "save production scenario"
write_file prod.txt "prod changed"
write_file src/feature.txt "new production"
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta production (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "touched: prod.txt" "prod touched"
assert_contains "$RUN_OUT" "touched: src/feature.txt" "new prod touched"
assert_not_contains "$RUN_OUT" "violation:" "no production violations"
assert_file_exists .work/run/post-impl.delta "delta file written"
assert_file_contains .work/run/post-impl.delta "prod.txt" "delta records prod"
assert_file_contains .work/run/post-impl.delta "src/feature.txt" "delta records new prod"
assert_file_empty .work/run/post-impl.test-violations "violations empty"
assert_file_absent .work/run/post-impl.index "post-impl index cleaned"

# --- delta: glob violations for modified/added test paths ---
new_scratch_repo
write_spec_globs
run_cmd "$BIN_DIR/swe-snapshot" save
write_file tests/base_test.sh "tampered base"
write_file tests/deep/new_test.sh "deep"
write_file test_root.sh "root"
write_file tests/case1_a.sh "case"
write_file fixtures/a.json "{}"
write_file tests/fixtures/b.json "{}"
write_file testsx/not_matched.sh "no"
write_file test_root.sh.bak "no"
write_file case9_z.sh "no"
write_file fixtures/a.txt "no"
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta violations (stderr: $RUN_ERR)"
for v in tests/base_test.sh tests/deep/new_test.sh test_root.sh tests/case1_a.sh fixtures/a.json tests/fixtures/b.json; do
  assert_contains "$RUN_OUT" "violation: $v" "violation output for $v"
  assert_file_contains .work/run/post-impl.test-violations "$v" "violations file has $v"
done
for non in testsx/not_matched.sh test_root.sh.bak case9_z.sh fixtures/a.txt; do
  assert_contains "$RUN_OUT" "touched: $non" "non-matching path touched $non"
  assert_not_contains "$RUN_OUT" "violation: $non" "non-matching path not violation $non"
  assert_file_not_contains .work/run/post-impl.test-violations "$non" "violations file excludes $non"
done

# --- delta: deleted test paths are violations ---
new_scratch_repo
write_spec_globs
write_file tests/extra_test.sh "extra"
run_cmd "$BIN_DIR/swe-snapshot" save
rm -f tests/base_test.sh tests/extra_test.sh
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta deletion (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "violation: tests/base_test.sh" "deleted committed test violation"
assert_contains "$RUN_OUT" "violation: tests/extra_test.sh" "deleted snapshot test violation"
assert_file_contains .work/run/post-impl.test-violations "tests/base_test.sh" "violations records deleted base"
assert_file_contains .work/run/post-impl.test-violations "tests/extra_test.sh" "violations records deleted extra"
if ! grep -Eq '^D[[:space:]]+tests/base_test.sh$' .work/run/post-impl.delta; then
  fail "delta should record deleted test status D"
fi

# --- rollback: conflict diff, restore modified/deleted, remove added, keep production ---
new_scratch_repo
write_spec_globs
write_file tests/pre_test.sh "pre test"
run_cmd "$BIN_DIR/swe-snapshot" save
write_file prod.txt "prod changed"
write_file src/keep.txt "keep prod"
write_file tests/base_test.sh "tampered base"
rm -f tests/pre_test.sh
write_file tests/rogue_test.sh "rogue"

run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta before rollback"
assert_file_contains .work/run/post-impl.test-violations "tests/base_test.sh" "modified violation listed"
assert_file_contains .work/run/post-impl.test-violations "tests/pre_test.sh" "deleted violation listed"
assert_file_contains .work/run/post-impl.test-violations "tests/rogue_test.sh" "added violation listed"

run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "rollback (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "rolled-back: tests/base_test.sh" "rollback reports modified test"
assert_contains "$RUN_OUT" "rolled-back: tests/pre_test.sh" "rollback reports deleted test"
assert_contains "$RUN_OUT" "rolled-back: tests/rogue_test.sh" "rollback reports added test"
assert_contains "$RUN_OUT" ".work/run/test-contract-conflict.diff" "rollback reports conflict diff path"

assert_eq "base test" "$(cat tests/base_test.sh)" "modified test restored"
assert_eq "pre test" "$(cat tests/pre_test.sh)" "deleted test restored"
if git ls-files --error-unmatch tests/pre_test.sh >/dev/null 2>&1; then
  fail "rollback must not stage an untracked pre-implementation test"
fi
assert_file_absent tests/rogue_test.sh "rogue added test removed"
assert_eq "prod changed" "$(cat prod.txt)" "production modification preserved"
assert_eq "keep prod" "$(cat src/keep.txt)" "production addition preserved"
assert_file_absent .work/run/post-impl.index "rollback cleans temp index"

conflict=.work/run/test-contract-conflict.diff
assert_file_exists "$conflict" "conflict diff written"
assert_file_contains "$conflict" "tampered" "conflict diff has tampered content"
assert_file_contains "$conflict" "pre_test.sh" "conflict diff has deleted test path"
assert_file_contains "$conflict" "rogue_test.sh" "conflict diff has added test path"
assert_file_not_contains "$conflict" "prod.txt" "conflict diff excludes production"
assert_file_not_contains "$conflict" "src/keep.txt" "conflict diff excludes production addition"

run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta after rollback"
assert_file_empty .work/run/post-impl.test-violations "no violations after rollback"
assert_not_contains "$RUN_OUT" "violation:" "no violation output after rollback"
assert_contains "$RUN_OUT" "touched: prod.txt" "production still touched after rollback"
assert_contains "$RUN_OUT" "touched: src/keep.txt" "production addition still touched"

# --- rollback directly without prior delta; intent globs; staged rogue path ---
new_scratch_repo
write_intent_globs
write_file tests/one_test.sh "one"
run_cmd "$BIN_DIR/swe-snapshot" save
write_file prod.txt "prod direct"
write_file tests/base_test.sh "direct tamper"
write_file tests/rogue_test.sh "rogue direct"
git add tests/rogue_test.sh

run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "direct rollback (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "rolled-back: tests/base_test.sh" "direct rollback modified test"
assert_contains "$RUN_OUT" "rolled-back: tests/rogue_test.sh" "direct rollback added test"
assert_eq "base test" "$(cat tests/base_test.sh)" "direct rollback restores modified test"
assert_file_absent tests/rogue_test.sh "direct rollback removes rogue test"
if git ls-files --error-unmatch tests/rogue_test.sh >/dev/null 2>&1; then
  fail "direct rollback should unstage/remove rogue test from index"
fi
assert_eq "prod direct" "$(cat prod.txt)" "direct rollback keeps production"
assert_file_contains .work/run/test-contract-conflict.diff "direct tamper" "direct conflict diff content"

# --- rollback: staged modified/deleted test paths restore real index too ---
new_scratch_repo
write_spec_globs
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "staged rollback save"
write_file tests/base_test.sh "staged tamper"
git add tests/base_test.sh
run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "staged rollback (stderr: $RUN_ERR)"
assert_eq "base test" "$(git show :tests/base_test.sh)" "staged modification restored in index"
assert_eq "base test" "$(cat tests/base_test.sh)" "staged modification restored in worktree"

new_scratch_repo
write_spec_globs
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "staged delete rollback save"
rm -f tests/base_test.sh
git add -A tests/base_test.sh
run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "staged delete rollback (stderr: $RUN_ERR)"
assert_eq "base test" "$(git show :tests/base_test.sh)" "staged deletion restored in index"
assert_eq "base test" "$(cat tests/base_test.sh)" "staged deletion restored in worktree"

# --- update: overwrite snapshot, print changed paths, clean delta/index ---
new_scratch_repo
write_spec_globs
write_file tests/one_test.sh "one"
run_cmd "$BIN_DIR/swe-snapshot" save
old_tree=$(cat .work/run/pre-impl.tree)
write_file tests/one_test.sh "one updated"
write_file tests/two_test.sh "two"
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta before update"

run_cmd "$BIN_DIR/swe-snapshot" update
assert_eq 0 "$RUN_RC" "snapshot update (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "changed: tests/one_test.sh" "update reports modified test"
assert_contains "$RUN_OUT" "changed: tests/two_test.sh" "update reports added test"
assert_not_contains "$RUN_OUT" "$old_tree" "update must not print tree id"
new_tree=$(cat .work/run/pre-impl.tree)
if [ "$old_tree" = "$new_tree" ]; then fail "update should replace snapshot tree"; fi
assert_not_contains "$RUN_OUT" "$new_tree" "update must not print new tree id"
assert_eq "one updated" "$(git show "$new_tree:tests/one_test.sh")" "snapshot has updated test content"
assert_file_absent .work/run/post-impl.index "update cleans post-impl index"
assert_file_absent .work/run/post-impl.delta "update cleans delta"
assert_file_absent .work/run/post-impl.test-violations "update cleans violations"

run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "delta after update"
assert_file_empty .work/run/post-impl.test-violations "updated tests not violations"
assert_not_contains "$RUN_OUT" "violation:" "no violations after update"

# --- rollback recomputes violations when cached post-impl.* is stale ---
new_scratch_repo
write_spec_globs
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "stale-cache save (stderr: $RUN_ERR)"
write_file prod.txt "prod stale-cache"
write_file tests/base_test.sh "tampered before delta"
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "stale-cache delta (stderr: $RUN_ERR)"
assert_file_contains .work/run/post-impl.test-violations "tests/base_test.sh" "delta caches base violation"

# Tamper further AFTER delta ran, so the cached post-impl.* files are stale:
# rollback must recompute violations fresh, not trust the cache.
write_file tests/base_test.sh "tampered again after delta"
write_file tests/rogue_test.sh "rogue after delta"
run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "stale-cache rollback (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "rolled-back: tests/base_test.sh" "stale-cache rollback reports base test"
assert_contains "$RUN_OUT" "rolled-back: tests/rogue_test.sh" "stale-cache rollback recomputes and reports rogue test"
assert_eq "base test" "$(cat tests/base_test.sh)" "stale-cache rollback restores base test"
assert_file_absent tests/rogue_test.sh "stale-cache rollback removes rogue test added after delta"
assert_eq "prod stale-cache" "$(cat prod.txt)" "stale-cache rollback keeps production"
assert_file_contains .work/run/test-contract-conflict.diff "rogue after delta" "stale-cache conflict diff recomputed with rogue content"

# --- rollback restores +x on untracked pre-impl scripts ---
new_scratch_repo
write_spec_globs
write_file tests/pre_tool.sh "tool v1"
chmod +x tests/pre_tool.sh
write_file tests/pre_gone.sh "gone tool"
chmod +x tests/pre_gone.sh
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "executable save (stderr: $RUN_ERR)"

# Tamper one script and strip its +x; delete the other entirely.
write_file tests/pre_tool.sh "tampered tool"
chmod 644 tests/pre_tool.sh
rm -f tests/pre_gone.sh

run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "executable rollback (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "rolled-back: tests/pre_tool.sh" "executable rollback reports tampered script"
assert_contains "$RUN_OUT" "rolled-back: tests/pre_gone.sh" "executable rollback reports deleted script"
assert_eq "tool v1" "$(cat tests/pre_tool.sh)" "tampered untracked script content restored"
assert_eq "gone tool" "$(cat tests/pre_gone.sh)" "deleted untracked script content restored"
if [ ! -x tests/pre_tool.sh ]; then
  fail "rollback must restore +x on tampered untracked pre-impl script"
fi
if [ ! -x tests/pre_gone.sh ]; then
  fail "rollback must restore +x on deleted untracked pre-impl script"
fi
if git ls-files --error-unmatch tests/pre_tool.sh >/dev/null 2>&1; then
  fail "rollback must not stage an untracked pre-implementation script"
fi

# --- multi-**/** glob matches (glob_match must not clobber its own locals) ---
new_scratch_repo
mkdir -p .work/handoff
cat > .work/handoff/spec.md <<EOF
# Task Spec: Multi Glob Test

Task-ID: $tid

## 2. Scope & Non-Goals
- **Test Paths:** \`**/tests/**/*.sh\`
EOF
write_file tests/foo.sh "foo v1"
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "multi-glob save (stderr: $RUN_ERR)"
write_file tests/foo.sh "foo tampered"
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 0 "$RUN_RC" "multi-glob delta (stderr: $RUN_ERR)"
assert_file_contains .work/run/post-impl.test-violations "tests/foo.sh" "multi-** glob flags top-level test file"
run_cmd "$BIN_DIR/swe-snapshot" rollback
assert_eq 0 "$RUN_RC" "multi-glob rollback (stderr: $RUN_ERR)"
assert_eq "foo v1" "$(cat tests/foo.sh)" "multi-glob rollback restores test file"

# --- zero Test Paths globs with a spec present fails explicitly ---
new_scratch_repo
write_spec_globs
grep -v 'Test Paths' .work/handoff/spec.md > .work/handoff/spec.md.tmp && mv .work/handoff/spec.md.tmp .work/handoff/spec.md
run_cmd "$BIN_DIR/swe-snapshot" save
assert_eq 0 "$RUN_RC" "zero-glob save (stderr: $RUN_ERR)"
write_file prod.txt "prod zero-glob"
run_cmd "$BIN_DIR/swe-snapshot" delta
assert_eq 1 "$RUN_RC" "zero-glob delta exits non-zero"
assert_contains "$RUN_ERR" "no Test Paths globs" "zero-glob delta explains the failure"

printf 'PASS %s\n' "$TEST_NAME"
