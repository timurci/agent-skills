#!/bin/sh
set -eu
TEST_NAME=test-swe-base
. "$(dirname "$0")/test-lib.sh"

# No args writes HEAD, idempotent, refuses a different existing base.
new_scratch_repo
c1=$(git rev-parse HEAD)
run_cmd "$BIN_DIR/swe-base"
assert_eq 0 "$RUN_RC" "swe-base no args (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "base: ok" "swe-base output"
assert_not_contains "$RUN_OUT" "$c1" "swe-base must not print base id"
assert_eq "$c1" "$(cat .work/run/base)" "base file content"

run_cmd "$BIN_DIR/swe-base"
assert_eq 0 "$RUN_RC" "swe-base idempotent same base"
assert_eq "$c1" "$(cat .work/run/base)" "base unchanged after idempotent run"

run_cmd "$BIN_DIR/swe-base" --base "$c1"
assert_eq 0 "$RUN_RC" "swe-base --base same id"
assert_eq "$c1" "$(cat .work/run/base)" "base unchanged after --base same"

write_file second.txt "second"
commit_all "second commit"
c2=$(git rev-parse HEAD)
run_cmd "$BIN_DIR/swe-base"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base should refuse overwriting different base"; fi
assert_eq "$c1" "$(cat .work/run/base)" "base preserved on refusal"

run_cmd "$BIN_DIR/swe-base" --base "$c2"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base --base should refuse overwriting different base"; fi
assert_eq "$c1" "$(cat .work/run/base)" "base preserved on --base refusal"

# --base resolves refs to a full commit id.
new_scratch_repo
c1=$(git rev-parse HEAD)
write_file a.txt "a"
commit_all "second"
write_file b.txt "b"
commit_all "third"
run_cmd "$BIN_DIR/swe-base" --base HEAD~2
assert_eq 0 "$RUN_RC" "--base HEAD~2 (stderr: $RUN_ERR)"
assert_eq "$c1" "$(cat .work/run/base)" "--base ref resolved to full id"
assert_not_contains "$RUN_OUT" "$c1" "must not print resolved base id"

# --head writes head and validates base ancestry; no overwrite for head.
new_scratch_repo
c1=$(git rev-parse HEAD)
write_file a.txt "a"
commit_all "second"
c2=$(git rev-parse HEAD)
write_file b.txt "b"
commit_all "third"
c3=$(git rev-parse HEAD)

run_cmd "$BIN_DIR/swe-base" --base "$c1" --head "$c2"
assert_eq 0 "$RUN_RC" "swe-base --base --head (stderr: $RUN_ERR)"
assert_contains "$RUN_OUT" "base: ok" "base ok output"
assert_contains "$RUN_OUT" "head: ok" "head ok output"
assert_not_contains "$RUN_OUT" "$c1" "must not print base id"
assert_not_contains "$RUN_OUT" "$c2" "must not print head id"
assert_eq "$c1" "$(cat .work/run/base)" "base file written"
assert_eq "$c2" "$(cat .work/run/head)" "head file written"

run_cmd "$BIN_DIR/swe-base" --base "$c1" --head HEAD~1
assert_eq 0 "$RUN_RC" "swe-base range idempotent (stderr: $RUN_ERR)"
assert_eq "$c1" "$(cat .work/run/base)" "base idempotent"
assert_eq "$c2" "$(cat .work/run/head)" "head idempotent"

run_cmd "$BIN_DIR/swe-base" --base "$c1" --head "$c3"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base should refuse different existing head"; fi
assert_eq "$c2" "$(cat .work/run/head)" "head preserved on refusal"
assert_eq "$c1" "$(cat .work/run/base)" "base preserved when head refuses"

run_cmd "$BIN_DIR/swe-base" --base "$c2" --head "$c2"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base should refuse different existing base with --head"; fi
assert_eq "$c1" "$(cat .work/run/base)" "base still preserved"

# --head alone defaults base to HEAD; rejects a base not ancestor of head.
new_scratch_repo
c1=$(git rev-parse HEAD)
write_file a.txt "a"
commit_all "second"
c2=$(git rev-parse HEAD)
run_cmd "$BIN_DIR/swe-base" --head HEAD~1
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base --head older than default HEAD should fail ancestry"; fi
assert_file_absent .work/run/base "no base written on failed ancestry"
assert_file_absent .work/run/head "no head written on failed ancestry"

run_cmd "$BIN_DIR/swe-base" --head HEAD
assert_eq 0 "$RUN_RC" "swe-base --head HEAD (stderr: $RUN_ERR)"
assert_eq "$c2" "$(cat .work/run/base)" "base defaults to HEAD"
assert_eq "$c2" "$(cat .work/run/head)" "head written"

# Invalid base values are rejected without writing files.
new_scratch_repo
main_branch=$(git symbolic-ref --short HEAD)
c1=$(git rev-parse HEAD)
blob=$(git hash-object .gitignore)
short=$(git rev-parse --short HEAD)
zeros=0000000000000000000000000000000000000000

for bad in "not-a-ref" "$zeros" "$blob" "$short"; do
  run_cmd "$BIN_DIR/swe-base" --base "$bad"
  if [ "$RUN_RC" -eq 0 ]; then fail "swe-base should reject invalid base [$bad]"; fi
  assert_file_absent .work/run/base "no base written for invalid base [$bad]"
done

run_cmd "$BIN_DIR/swe-base" --base "$c1" --head "not-a-ref"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base should reject invalid head ref"; fi
assert_file_absent .work/run/head "no head written for invalid ref"

git checkout -q -b side
write_file side.txt "side"
commit_all "side commit"
side_sha=$(git rev-parse HEAD)
git checkout -q "$main_branch"
run_cmd "$BIN_DIR/swe-base" --base "$side_sha"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base should reject non-ancestor base"; fi
assert_file_absent .work/run/base "no base written for non-ancestor"

# --check validates the recorded base without writing.
new_scratch_repo
c1=$(git rev-parse HEAD)
run_cmd "$BIN_DIR/swe-base"
assert_eq 0 "$RUN_RC" "--check setup base (stderr: $RUN_ERR)"
write_file a.txt "a"
commit_all "second"
c2=$(git rev-parse HEAD)
before=$(find .work -type f | sort)
run_cmd "$BIN_DIR/swe-base" --check
assert_eq 0 "$RUN_RC" "--check ancestor after HEAD advances (stderr: $RUN_ERR)"
assert_eq "base: ok" "$RUN_OUT" "--check output"
after=$(find .work -type f | sort)
assert_eq "$before" "$after" "--check writes nothing"
assert_eq "$c1" "$(cat .work/run/base)" "base preserved by --check"

run_cmd "$BIN_DIR/swe-base" --check --head "$c2"
assert_eq 0 "$RUN_RC" "--check --head ancestor (stderr: $RUN_ERR)"
assert_eq "base: ok" "$RUN_OUT" "--check --head output"
run_cmd "$BIN_DIR/swe-base" --check --head "$c1"
assert_eq 0 "$RUN_RC" "--check --head equal to base (stderr: $RUN_ERR)"

run_cmd "$BIN_DIR/swe-base" --check --base "$c1"
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base --check should reject --base"; fi

# --check fails when base is missing and writes nothing.
new_scratch_repo
run_cmd "$BIN_DIR/swe-base" --check
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base --check should fail when base is missing"; fi
assert_file_absent .work/run/base "no base created by --check"
assert_file_absent .work/run "no run dir created by --check"

# --check rejects an invalid base id.
new_scratch_repo
c1=$(git rev-parse HEAD)
short=$(git rev-parse --short HEAD)
mkdir -p .work/run
for bad in "not-a-commit-id" "HEAD" "$short"; do
  printf '%s\n' "$bad" > .work/run/base
  run_cmd "$BIN_DIR/swe-base" --check
  if [ "$RUN_RC" -eq 0 ]; then fail "swe-base --check should reject invalid base id [$bad]"; fi
  assert_eq "$bad" "$(cat .work/run/base)" "base file unchanged for invalid id [$bad]"
done

# --check rejects a non-ancestor base.
new_scratch_repo
c1=$(git rev-parse HEAD)
main_branch=$(git symbolic-ref --short HEAD)
git checkout -q -b side
write_file side.txt "side"
commit_all "side commit"
side_sha=$(git rev-parse HEAD)
git checkout -q "$main_branch"
mkdir -p .work/run
printf '%s\n' "$side_sha" > .work/run/base
run_cmd "$BIN_DIR/swe-base" --check
if [ "$RUN_RC" -eq 0 ]; then fail "swe-base --check should reject non-ancestor base"; fi
assert_eq "$side_sha" "$(cat .work/run/base)" "base file unchanged for non-ancestor"

printf 'PASS %s\n' "$TEST_NAME"
