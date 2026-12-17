#!/bin/sh
# Shared helpers for swe script tests. Source this file from a test script.

if [ -z "${BIN_DIR:-}" ]; then
  BIN_DIR=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
fi

ALL_SCRATCH=""
SCRATCH_ROOT=""
REPO=""

fail() {
  printf 'FAIL [%s]: %s\n' "${TEST_NAME:-test}" "$*" >&2
  exit 1
}

assert_eq() {
  if [ "$1" != "$2" ]; then
    fail "${3:-assert_eq}: expected [$1], got [$2]"
  fi
}

assert_contains() {
  if ! printf '%s\n' "$1" | grep -Fq -e "$2"; then
    fail "${3:-assert_contains}: [$2] not found in output:\n$1"
  fi
}

assert_not_contains() {
  if printf '%s\n' "$1" | grep -Fq -e "$2"; then
    fail "${3:-assert_not_contains}: [$2] unexpectedly found in output:\n$1"
  fi
}

assert_file_exists() {
  if [ ! -e "$1" ]; then
    fail "${2:-assert_file_exists}: missing $1"
  fi
}

assert_file_absent() {
  if [ -e "$1" ]; then
    fail "${2:-assert_file_absent}: should not exist: $1"
  fi
}

assert_file_contains() {
  if [ ! -f "$1" ]; then
    fail "${3:-assert_file_contains}: missing $1"
  fi
  if ! grep -Fq -e "$2" "$1"; then
    fail "${3:-assert_file_contains}: [$2] not found in $1"
  fi
}

assert_file_not_contains() {
  if [ ! -f "$1" ]; then
    fail "${3:-assert_file_not_contains}: missing $1"
  fi
  if grep -Fq -e "$2" "$1"; then
    fail "${3:-assert_file_not_contains}: [$2] unexpectedly found in $1"
  fi
}

assert_file_empty() {
  if [ ! -f "$1" ]; then
    fail "${2:-assert_file_empty}: missing $1"
  fi
  if [ -s "$1" ]; then
    fail "${2:-assert_file_empty}: file is not empty: $1"
  fi
}

cleanup_scratch() {
  for d in ${ALL_SCRATCH:-}; do
    if [ -n "$d" ]; then
      rm -rf "$d"
    fi
  done
  ALL_SCRATCH=""
}

new_scratch_repo() {
  SCRATCH_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/swe-test.XXXXXX") || fail "mktemp failed"
  if [ -z "${ALL_SCRATCH:-}" ]; then
    ALL_SCRATCH=$SCRATCH_ROOT
  else
    ALL_SCRATCH="$ALL_SCRATCH $SCRATCH_ROOT"
  fi
  trap cleanup_scratch 0 1 2 3 15

  REPO="$SCRATCH_ROOT/repo"
  mkdir -p "$REPO"
  cd "$REPO" || fail "unable to cd to scratch repo"
  git init -q
  git config user.email "test@example.com"
  git config user.name "Test User"
  git config commit.gpgsign false
  printf '.work/\n' > .gitignore
  printf 'prod\n' > prod.txt
  mkdir -p tests
  printf 'base test\n' > tests/base_test.sh
  git add -A
  git commit -q -m "initial commit"
}

write_file() {
  mkdir -p "$(dirname "$1")"
  printf '%s\n' "$2" > "$1"
}

commit_all() {
  git add -A
  git commit -q -m "${1:-commit}"
}

run_cmd() {
  RUN_RC=0
  RUN_OUT=$("$@" 2>"$SCRATCH_ROOT/last.err") || RUN_RC=$?
  RUN_ERR=$(cat "$SCRATCH_ROOT/last.err")
}
