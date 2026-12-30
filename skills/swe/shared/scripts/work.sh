#!/usr/bin/env bash
# Transient .work/run helpers for the swe skill suite.
# State lives in .work/run/passes.jsonl (gitignored, written only by this script).
# init starts an iteration: it removes every entry under .work/ except .work/ledger/,
# and /tmp/<previous-iteration-id>/ when that id is recorded, then writes a new init line.
# Safe to run from any subdirectory: the script cds to the repo toplevel first.
set -euo pipefail

fail() { printf 'work.sh: %s\n' "$*" >&2; exit 1; }

if ! repo_root=$(git rev-parse --show-toplevel 2>/dev/null); then
  fail "not inside a git repository"
fi
cd "$repo_root" || fail "cannot cd to repo toplevel: $repo_root"

passes_file=".work/run/passes.jsonl"

tmp_to_clean=""
cleanup_tmp() {
  if [ -n "$tmp_to_clean" ]; then
    rm -f "$tmp_to_clean"
  fi
}
trap cleanup_tmp EXIT

usage() {
  fail "usage: work.sh {status|init|iteration-id|record|get <base|pass:<N>|latest>|diff [--patch|--stat|--name-status|--name-only] <lhs..rhs>|squash|undo|help}"
}

show_help() {
  cat <<'EOF'
work.sh — transient .work/run helpers for the swe skill suite (run from anywhere inside the repo).

usage: work.sh <command> [args]

Commands:
  help
      Print this help and exit 0.
  status
      Read-only inspection of .work/run/passes.jsonl and git state. Prints key=value lines
      (state, work_gitignored, clean, head, iteration_id, base, base_ancestor, latest_pass,
      latest_pass_commit, latest_pass_tree, head_is_latest_pass, squashed_through).
      Exits 0 on successful inspection (even when state=none or clean=no).
  init
      Start an iteration. Requires a HEAD commit. Removes every .work/* entry except .work/ledger/ and /tmp/<previous-iteration-id>/ when recorded, writes the init line to .work/run/passes.jsonl, and prints the new iteration id.
  iteration-id
      Requires an init line in .work/run/passes.jsonl. Prints the current iteration id.
  record
      Requires an init line, the last log line not squashed, a clean worktree, and HEAD different from the predecessor with the predecessor as an ancestor. Appends a pass record for HEAD and prints "Recorded last commit as pass:<N>".
  get <base|pass:<N>|latest>
      Resolves the label to a commit SHA and prints it. Fails on unknown labels, missing commits, or no recorded passes.
  diff [--patch|--stat|--name-status|--name-only] <lhs..rhs>
      Resolves labels in a diff range (.. or ...) and runs git diff (default --patch). Prints the diff to stdout.
  undo
      Requires the last log line to be a pass and HEAD to equal that pass commit. Soft-resets HEAD to the predecessor, removes that pass line, and prints "Undid pass:<N>".
  squash
      Requires an unsquashed pass history, a clean worktree, and HEAD equal to the latest pass commit/tree. Soft-resets HEAD to the base commit, records the squash marker, stages the changes, and prints "Squashed through pass:<N> to base; changes staged".

Side effects:
  - Writes .work/run/passes.jsonl; temporary files stay under .work/run/ or TMPDIR.
  - init clears .work/ except .work/ledger/; squash and undo rewrite HEAD via git reset --soft.
Exit status: 0 on success; 1 for usage/contract failures; underlying git errors propagate non-zero. Messages go to stderr on failure.
EOF
}

json_escape() {
  local s=$1 out="" c i
  for ((i = 0; i < ${#s}; i++)); do
    c=${s:i:1}
    case "$c" in
      '"') out+='\"' ;;
      '\') out+='\\' ;;
      $'\n') out+='\n' ;;
      $'\r') out+='\r' ;;
      $'\t') out+='\t' ;;
      $'\b') out+='\b' ;;
      $'\f') out+='\f' ;;
      *)
        local code hex
        LC_ALL=C printf -v code '%d' "'$c"
        if (( code < 32 )); then
          printf -v hex '%04x' "$code"
          out+="\\u$hex"
        else
          out+="$c"
        fi
        ;;
    esac
  done
  printf '%s' "$out"
}

sanitize() {
  local s=${1,,}
  printf '%s' "$s" | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//'
}

extract_str() {
  local line=$1 key=$2 pattern
  pattern="\"${key}\":\"([^\"]*)\""
  if [[ $line =~ $pattern ]]; then
    printf '%s' "${BASH_REMATCH[1]}"
  else
    return 1
  fi
}

extract_num() {
  local line=$1 key=$2 pattern
  pattern="\"${key}\":([0-9]+)"
  if [[ $line =~ $pattern ]]; then
    printf '%s' "${BASH_REMATCH[1]}"
  else
    return 1
  fi
}

require_passes_file() {
  [ -s "$passes_file" ] || fail "missing $passes_file (run: work.sh init)"
}

clear_previous_iteration() {
  local old_id="" old_line="" entry="" base=""
  if [ -s "$passes_file" ]; then
    old_line=$(head -n 1 "$passes_file")
    old_id=$(extract_str "$old_line" iteration_id || true)
  fi
  if [ -z "$old_id" ] && [ -f .work/handoff/spec.md ]; then
    old_id=$(sed -n 's/^\*\*Iteration ID:\*\* *\([a-z0-9][a-z0-9-]*\).*/\1/p' .work/handoff/spec.md | head -n 1)
  fi
  if [[ $old_id =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
    rm -rf -- "/tmp/${old_id}" 2>/dev/null || true
  fi
  [ -d .work ] || return 0
  shopt -s nullglob
  for entry in .work/* .work/.[!.]* .work/..?*; do
    base=${entry##*/}
    [ "$base" = "ledger" ] && continue
    rm -rf "$entry"
  done
  shopt -u nullglob
}

init_line=""
require_init_line() {
  require_passes_file
  init_line=$(head -n 1 "$passes_file")
  local t=""
  t=$(extract_str "$init_line" type || true)
  [ "$t" = "init" ] || fail "invalid $passes_file: missing init line (run: work.sh init)"
}

last_line=""
load_last_line() {
  require_passes_file
  last_line=$(tail -n 1 "$passes_file")
}

assert_clean() {
  local st
  st=$(git status --porcelain)
  [ -z "$st" ] || fail "working tree dirty (git status --porcelain is non-empty)"
}

latest_pass_line=""
latest_pass_n=0
latest_pass_commit=""
latest_pass_tree=""
find_latest_pass() {
  latest_pass_line=""
  latest_pass_n=0
  latest_pass_commit=""
  latest_pass_tree=""
  local line="" t="" n=""
  while IFS= read -r line || [ -n "$line" ]; do
    t=$(extract_str "$line" type || true)
    [ "$t" = "pass" ] || continue
    n=$(extract_num "$line" n || true)
    [ -n "$n" ] || continue
    if [ "$n" -ge "$latest_pass_n" ]; then
      latest_pass_n=$n
      latest_pass_line=$line
      latest_pass_commit=$(extract_str "$line" commit || true)
      latest_pass_tree=$(extract_str "$line" tree || true)
    fi
  done < "$passes_file"
  [ -n "$latest_pass_line" ]
}

resolve_label() {
  local label=$1
  require_init_line
  local sha=""
  case "$label" in
    base)
      sha=$(extract_str "$init_line" commit || true)
      [ -n "$sha" ] || fail "invalid init line: missing commit"
      ;;
    latest)
      if ! find_latest_pass; then
        fail "no passes recorded (label: latest)"
      fi
      sha=$latest_pass_commit
      ;;
    pass:*)
      [[ $label =~ ^pass:[0-9]+$ ]] || fail "unknown label: $label"
      local wanted=${label#pass:}
      local line="" t="" n="" found=""
      while IFS= read -r line || [ -n "$line" ]; do
        t=$(extract_str "$line" type || true)
        [ "$t" = "pass" ] || continue
        n=$(extract_num "$line" n || true)
        [ -n "$n" ] || continue
        if [ "$n" -eq "$wanted" ]; then
          found=$line
        fi
      done < "$passes_file"
      [ -n "$found" ] || fail "no such pass label: $label"
      sha=$(extract_str "$found" commit || true)
      [ -n "$sha" ] || fail "invalid pass line for label: $label"
      ;;
    *)
      fail "unknown label: $label"
      ;;
  esac
  git cat-file -e "${sha}^{commit}" 2>/dev/null || fail "commit object missing for label $label: $sha"
  printf '%s' "$sha"
}

branch_json_value() {
  local b=""
  b=$(git branch --show-current 2>/dev/null || true)
  if [ -n "$b" ]; then
    printf '"%s"' "$(json_escape "$b")"
  else
    printf 'null'
  fi
}

cmd=${1:-}
[ -n "$cmd" ] || usage
shift

case "$cmd" in
  help)
    [ $# -eq 0 ] || fail "usage: work.sh help"
    show_help
    ;;

  status)
    [ $# -eq 0 ] || fail "usage: work.sh status"
    work_gitignored="no"
    if git check-ignore -q .work/ 2>/dev/null || git check-ignore -q .work/handoff 2>/dev/null; then
      work_gitignored="yes"
    fi
    st=$(git status --porcelain --untracked-files=normal 2>/dev/null || true)
    clean="no"
    [ -z "$st" ] && clean="yes"
    head_sha="none"
    head_tree="none"
    if head_sha=$(git rev-parse HEAD 2>/dev/null); then
      head_tree=$(git rev-parse 'HEAD^{tree}' 2>/dev/null || printf 'none')
    else
      head_sha="none"
    fi

    if [ ! -s "$passes_file" ]; then
      printf 'state=none\nwork_gitignored=%s\nclean=%s\nhead=%s\n' "$work_gitignored" "$clean" "$head_sha"
      exit 0
    fi

    init_line=$(head -n 1 "$passes_file")
    first_type=$(extract_str "$init_line" type || true)
    id_value=$(extract_str "$init_line" iteration_id || true)
    base_commit=$(extract_str "$init_line" commit || true)
    if [ "$first_type" != "init" ] || [ -z "$id_value" ] || [ -z "$base_commit" ]; then
      printf 'state=invalid\nwork_gitignored=%s\nclean=%s\nhead=%s\n' "$work_gitignored" "$clean" "$head_sha"
      exit 0
    fi

    bad_line="no"
    seen_pass="no"
    seen_squashed="no"
    line_no=0
    while IFS= read -r line || [ -n "$line" ]; do
      line_no=$((line_no + 1))
      [ "$line_no" -eq 1 ] && continue
      if [ "$seen_squashed" = "yes" ]; then
        bad_line="yes"
        break
      fi
      rec_type=$(extract_str "$line" type || true)
      case "$rec_type" in
        pass)
          rec_n=$(extract_num "$line" n || true)
          rec_commit=$(extract_str "$line" commit || true)
          rec_tree=$(extract_str "$line" tree || true)
          if [ -z "$rec_n" ] || [ -z "$rec_commit" ] || [ -z "$rec_tree" ]; then
            bad_line="yes"
            break
          fi
          seen_pass="yes"
          ;;
        squashed)
          rec_sq_n=$(extract_num "$line" through_pass || true)
          rec_commit=$(extract_str "$line" commit || true)
          if [ "$seen_pass" = "no" ] || [ -z "$rec_sq_n" ] || [ -z "$rec_commit" ]; then
            bad_line="yes"
            break
          fi
          seen_squashed="yes"
          ;;
        *)
          bad_line="yes"
          break
          ;;
      esac
    done < "$passes_file"
    if [ "$bad_line" = "yes" ]; then
      printf 'state=invalid\nwork_gitignored=%s\nclean=%s\nhead=%s\n' "$work_gitignored" "$clean" "$head_sha"
      exit 0
    fi

    last_line=$(tail -n 1 "$passes_file")
    last_type=$(extract_str "$last_line" type || true)
    base_ancestor="no"
    if [ "$head_sha" != "none" ] && git cat-file -e "${base_commit}^{commit}" 2>/dev/null && git merge-base --is-ancestor "$base_commit" HEAD 2>/dev/null; then
      base_ancestor="yes"
    fi

    has_pass="no"
    if find_latest_pass; then
      has_pass="yes"
    fi

    if [ "$last_type" = "squashed" ]; then
      sq_n=$(extract_num "$last_line" through_pass || true)
      state="squashed"
    elif [ "$has_pass" = "yes" ]; then
      state="pass"
    else
      state="init"
    fi

    printf 'state=%s\nwork_gitignored=%s\nclean=%s\nhead=%s\niteration_id=%s\nbase=%s\nbase_ancestor=%s\n' \
      "$state" "$work_gitignored" "$clean" "$head_sha" "$id_value" "$base_commit" "$base_ancestor"
    if [ "$has_pass" = "yes" ]; then
      head_is_latest="no"
      if [ "$head_sha" = "$latest_pass_commit" ] && [ "$head_tree" = "$latest_pass_tree" ]; then
        head_is_latest="yes"
      fi
      printf 'latest_pass=pass:%s\nlatest_pass_commit=%s\nlatest_pass_tree=%s\nhead_is_latest_pass=%s\n' \
        "$latest_pass_n" "$latest_pass_commit" "$latest_pass_tree" "$head_is_latest"
    else
      printf 'latest_pass=none\nhead_is_latest_pass=n/a\n'
    fi
    if [ "$state" = "squashed" ] && [ -n "${sq_n:-}" ]; then
      printf 'squashed_through=pass:%s\n' "$sq_n"
    fi
    ;;

  init)
    [ $# -eq 0 ] || fail "usage: work.sh init"
    if ! head_sha=$(git rev-parse HEAD 2>/dev/null); then
      fail "no HEAD commit (cannot init)"
    fi
    head_tree=$(git rev-parse 'HEAD^{tree}')
    branch_raw=$(git branch --show-current 2>/dev/null || true)
    parts=()
    if [ -n "$branch_raw" ]; then
      seg=$(sanitize "$branch_raw")
      if [ -n "$seg" ]; then
        parts+=("$seg")
      fi
    fi
    repo_seg=$(sanitize "$(basename "$repo_root")")
    if [ -n "$repo_seg" ]; then
      parts+=("$repo_seg")
    fi
    parts+=("${head_sha:0:5}")
    iteration_id=""
    for part in "${parts[@]}"; do
      if [ -z "$iteration_id" ]; then
        iteration_id=$part
      else
        iteration_id="$iteration_id-$part"
      fi
    done
    branch_json=$(branch_json_value)
    tmp_to_clean=$(mktemp "${TMPDIR:-/tmp}/work-init.XXXXXX")
    printf '{"v":1,"type":"init","iteration_id":"%s","branch":%s,"commit":"%s","tree":"%s"}\n' \
      "$iteration_id" "$branch_json" "$head_sha" "$head_tree" > "$tmp_to_clean"
    clear_previous_iteration
    mkdir -p .work/run
    if ! mv "$tmp_to_clean" "$passes_file" 2>/dev/null; then
      cat "$tmp_to_clean" > "$passes_file"
      rm -f "$tmp_to_clean"
    fi
    tmp_to_clean=""
    printf '%s\n' "$iteration_id"
    ;;

  iteration-id)
    [ $# -eq 0 ] || fail "usage: work.sh iteration-id"
    require_init_line
    id_value=$(extract_str "$init_line" iteration_id || true)
    [ -n "$id_value" ] || fail "missing iteration_id in $passes_file"
    printf '%s\n' "$id_value"
    ;;

  record)
    [ $# -eq 0 ] || fail "usage: work.sh record"
    require_init_line
    load_last_line
    last_type=$(extract_str "$last_line" type || true)
    if [ "$last_type" = "squashed" ]; then
      fail "iteration closed by squash; cannot record"
    fi
    assert_clean
    if ! head_sha=$(git rev-parse HEAD 2>/dev/null); then
      fail "no HEAD commit"
    fi
    head_tree=$(git rev-parse 'HEAD^{tree}')
    pred_commit=$(extract_str "$init_line" commit || true)
    [ -n "$pred_commit" ] || fail "invalid init line: missing commit"
    next_n=1
    if find_latest_pass; then
      pred_commit=$latest_pass_commit
      next_n=$((latest_pass_n + 1))
    fi
    [ "$head_sha" != "$pred_commit" ] || fail "HEAD equals predecessor commit; nothing to record"
    git merge-base --is-ancestor "$pred_commit" HEAD || fail "predecessor commit is not an ancestor of HEAD: $pred_commit"
    branch_json=$(branch_json_value)
    mkdir -p .work/run
    printf '{"v":1,"type":"pass","n":%s,"branch":%s,"commit":"%s","tree":"%s"}\n' \
      "$next_n" "$branch_json" "$head_sha" "$head_tree" >> "$passes_file"
    printf 'Recorded last commit as pass:%s\n' "$next_n"
    ;;

  get)
    [ $# -eq 1 ] || fail "usage: work.sh get <base|pass:<N>|latest>"
    sha=$(resolve_label "$1")
    printf '%s\n' "$sha"
    ;;

  diff)
    mode="--patch"
    range=""
    for arg in "$@"; do
      case "$arg" in
        --patch | --stat | --name-status | --name-only)
          mode=$arg
          ;;
        --*)
          fail "unknown diff flag: $arg"
          ;;
        *)
          [ -z "$range" ] || fail "usage: work.sh diff [--patch|--stat|--name-status|--name-only] <lhs..rhs>"
          range=$arg
          ;;
      esac
    done
    [ -n "$range" ] || fail "usage: work.sh diff [--patch|--stat|--name-status|--name-only] <lhs..rhs>"
    if [[ $range == *"..."* ]]; then
      sep="..."
      lhs=${range%%...*}
      rhs=${range#*...}
    elif [[ $range == *".."* ]]; then
      sep=".."
      lhs=${range%%..*}
      rhs=${range#*..}
    else
      fail "diff range must contain '..' or '...': $range"
    fi
    [ -n "$lhs" ] && [ -n "$rhs" ] || fail "invalid diff range: $range"
    lhs_sha=$(resolve_label "$lhs")
    rhs_sha=$(resolve_label "$rhs")
    git -c color.ui=never diff --no-ext-diff --no-textconv "$mode" "${lhs_sha}${sep}${rhs_sha}"
    ;;

  squash)
    [ $# -eq 0 ] || fail "usage: work.sh squash"
    require_init_line
    load_last_line
    last_type=$(extract_str "$last_line" type || true)
    if [ "$last_type" = "squashed" ]; then
      fail "iteration already squashed"
    fi
    if ! find_latest_pass; then
      fail "no passes to squash"
    fi
    squash_n=$latest_pass_n
    squash_commit=$latest_pass_commit
    squash_tree=$latest_pass_tree
    assert_clean
    head_sha=$(git rev-parse HEAD 2>/dev/null) || fail "no HEAD commit"
    head_tree=$(git rev-parse 'HEAD^{tree}')
    [ "$head_tree" = "$squash_tree" ] || fail "HEAD tree differs from latest pass tree; refusing to squash"
    [ "$head_sha" = "$squash_commit" ] || fail "HEAD is not the latest pass commit; refusing to squash"
    base_commit=$(extract_str "$init_line" commit || true)
    [ -n "$base_commit" ] || fail "invalid init line: missing commit"
    git cat-file -e "${base_commit}^{commit}" 2>/dev/null || fail "base commit object missing: $base_commit"
    git merge-base --is-ancestor "$base_commit" HEAD || fail "base commit is not an ancestor of HEAD; refusing to squash"
    tmp_to_clean=$(mktemp ".work/run/.passes.jsonl.XXXXXX")
    cat "$passes_file" > "$tmp_to_clean"
    printf '{"v":1,"type":"squashed","through_pass":%s,"commit":"%s"}\n' \
      "$squash_n" "$squash_commit" >> "$tmp_to_clean"
    git reset --soft "$base_commit"
    if ! mv "$tmp_to_clean" "$passes_file"; then
      if ! git reset --soft "$head_sha"; then
        fail "failed to update $passes_file; rollback reset to $head_sha failed — HEAD was not restored; manual recovery required"
      fi
      fail "failed to update $passes_file; restored HEAD"
    fi
    tmp_to_clean=""
    printf 'Squashed through pass:%s to base; changes staged\n' "$squash_n"
    ;;

  undo)
    [ $# -eq 0 ] || fail "usage: work.sh undo"
    require_init_line
    load_last_line
    last_type=$(extract_str "$last_line" type || true)
    if [ "$last_type" = "squashed" ]; then
      fail "iteration closed by squash; cannot undo"
    fi
    [ "$last_type" = "pass" ] || fail "no pass to undo"
    undo_n=$(extract_num "$last_line" n || true)
    undo_commit=$(extract_str "$last_line" commit || true)
    [ -n "$undo_n" ] && [ -n "$undo_commit" ] || fail "invalid pass line: $last_line"
    pass_commits=()
    line=""
    t=""
    while IFS= read -r line || [ -n "$line" ]; do
      t=$(extract_str "$line" type || true)
      if [ "$t" = "pass" ]; then
        c=$(extract_str "$line" commit || true)
        pass_commits+=("$c")
      fi
    done < "$passes_file"
    [ "${#pass_commits[@]}" -ge 1 ] || fail "no pass to undo"
    if [ "${#pass_commits[@]}" -ge 2 ]; then
      pred_commit=${pass_commits[$(( ${#pass_commits[@]} - 2 ))]}
    else
      pred_commit=$(extract_str "$init_line" commit || true)
      [ -n "$pred_commit" ] || fail "invalid init line: missing commit"
    fi
    if ! head_sha=$(git rev-parse HEAD 2>/dev/null); then
      fail "no HEAD commit"
    fi
    [ "$head_sha" = "$undo_commit" ] || fail "HEAD does not equal pass:$undo_n commit; refusing to undo"
    mkdir -p .work/run
    tmp_to_clean=$(mktemp ".work/run/.passes.jsonl.XXXXXX")
    total_lines=$(awk 'END {print NR}' "$passes_file")
    if [ "$total_lines" -gt 1 ]; then
      head -n $((total_lines - 1)) "$passes_file" > "$tmp_to_clean"
    else
      : > "$tmp_to_clean"
    fi
    git reset --soft "$pred_commit"
    if ! mv "$tmp_to_clean" "$passes_file"; then
      if ! git reset --soft "$head_sha"; then
        fail "failed to update $passes_file; rollback reset to $head_sha failed — HEAD was not restored; manual recovery required"
      fi
      fail "failed to update $passes_file; restored HEAD"
    fi
    tmp_to_clean=""
    printf 'Undid pass:%s\n' "$undo_n"
    ;;

  *)
    usage
    ;;
esac
