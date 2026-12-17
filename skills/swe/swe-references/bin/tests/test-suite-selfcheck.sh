#!/bin/sh
# Self-check SWE reference docs: lint templates, Markdown links, section and
# step references, verdict naming, and script executability/syntax.

set -u

script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

if repo_root=$(git -C "$script_dir" rev-parse --show-toplevel 2>/dev/null) && [ -n "$repo_root" ]; then
  :
else
  repo_root=$(CDPATH= cd -- "$script_dir/../../../../.." && pwd)
fi

cd "$repo_root" || {
  echo "test-suite-selfcheck: cannot cd to repo root: $repo_root" >&2
  exit 1
}

tmp=$(mktemp -d "${TMPDIR:-/tmp}/swe-selfcheck.XXXXXX") || {
  echo "test-suite-selfcheck: mktemp failed" >&2
  exit 1
}
cleanup() {
  [ -n "${tmp:-}" ] && [ -d "$tmp" ] && rm -rf "$tmp"
}
trap cleanup 0 1 2 3 15

failures=0
report() {
  failures=$((failures + 1))
  printf 'FAIL: %s\n' "$*" >&2
}

report_file() {
  if [ -s "$1" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] && report "$line"
    done < "$1"
  fi
}

# ---------------------------------------------------------------------------
# 1. swe-lint --templates
# ---------------------------------------------------------------------------
swe_lint="skills/swe/swe-references/bin/swe-lint"
if [ ! -x "$swe_lint" ]; then
  report "swe-lint is missing or not executable: $swe_lint"
elif ! "$swe_lint" --templates >"$tmp/swe-lint.out" 2>&1; then
  report "swe-lint --templates failed"
  while IFS= read -r line; do
    [ -n "$line" ] && report "  $line"
  done < "$tmp/swe-lint.out"
fi

# ---------------------------------------------------------------------------
# Collect Markdown files and template section numbers.
# ---------------------------------------------------------------------------
find skills/swe -type f -name '*.md' ! -path '*/.work/*' | LC_ALL=C sort >"$tmp/md.list"

extract_sections() {
  if [ ! -f "$1" ]; then
    printf ''
    return
  fi
  awk '
    /^## [0-9]+\./ {
      line = $0
      sub(/^## /, "", line)
      sub(/\..*/, "", line)
      printf "%s ", line
    }
  ' "$1" | sed 's/[[:space:]]*$//'
}

spec_nums=$(extract_sections skills/swe/swe-references/spec-template.md)
evidence_nums=$(extract_sections skills/swe/swe-references/evidence-template.md)
principles_nums=$(extract_sections skills/swe/PRINCIPLES.md)

# ---------------------------------------------------------------------------
# 2. Markdown links resolve relative to the containing file.
# ---------------------------------------------------------------------------
while IFS= read -r md; do
  [ -n "$md" ] || continue
  dir=$(dirname -- "$md")
  awk '
    {
      rest = $0
      while (match(rest, /\[[^][]*\]\([^()]*\)/)) {
        s = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        p = index(s, "](")
        if (p == 0) continue
        target = substr(s, p + 2, length(s) - p - 2)
        gsub(/^[ \t]+/, "", target)
        gsub(/[ \t]+$/, "", target)
        if (substr(target, 1, 1) == "<") {
          q = index(target, ">")
          if (q > 0) target = substr(target, 2, q - 2)
        } else {
          sub(/[ \t].*$/, "", target)
        }
        gsub(/^[ \t]+/, "", target)
        gsub(/[ \t]+$/, "", target)
        if (target != "") print NR " " target
      }
    }
  ' "$md" >"$tmp/links"
  while read -r lineno target; do
    [ -n "${target:-}" ] || continue
    case "$target" in
      \#*|http://*|https://*|*://*|mailto:*) continue ;;
    esac
    target=${target%%#*}
    [ -n "$target" ] || continue
    if [ ! -e "$dir/$target" ]; then
      report "$md:$lineno: unresolved Markdown link target: $target"
    fi
  done <"$tmp/links"
done <"$tmp/md.list"

# ---------------------------------------------------------------------------
# 3a. Section references resolve to template headings.
# ---------------------------------------------------------------------------
while IFS= read -r md; do
  [ -n "$md" ] || continue
  : >"$tmp/refs.out"
  awk \
    -v file="$md" \
    -v spec_nums="$spec_nums" \
    -v evidence_nums="$evidence_nums" \
    -v principles_nums="$principles_nums" '
    function has_num(list, n) {
      return index(" " list " ", " " n " ") > 0
    }
    function default_doc(path) {
      if (path ~ /\/spec\/SKILL\.md$/) return "spec"
      if (path ~ /\/audit\/SKILL\.md$/) return "spec"
      if (path ~ /\/verify\/SKILL\.md$/) return "spec"
      if (path ~ /\/PRINCIPLES\.md$/) return "principles"
      if (path ~ /\/execute\/SKILL\.md$/) return "evidence"
      if (path ~ /spec-template\.md$/) return "spec"
      if (path ~ /evidence-template\.md$/) return "evidence"
      return "spec"
    }
    function doc_has(doc, n) {
      if (doc == "spec") return has_num(spec_nums, n)
      if (doc == "evidence") return has_num(evidence_nums, n)
      if (doc == "principles") return has_num(principles_nums, n)
      return 0
    }
    function doc_list(doc) {
      if (doc == "spec") return spec_nums
      if (doc == "evidence") return evidence_nums
      if (doc == "principles") return principles_nums
      return ""
    }
    {
      line = $0
      pos = 1
      while (pos <= length(line)) {
        tail = substr(line, pos)
        if (!match(tail, /§§?[0-9]+/)) break
        start = pos + RSTART - 1
        seg = substr(line, start, RLENGTH)
        pos = start + RLENGTH

        nums = ""
        tmpseg = seg
        sub(/^§§?/, "", tmpseg)
        first = tmpseg + 0
        nums = first
        second = first

        after = substr(line, pos)
        if (match(after, /^[-–]§?[0-9]+/)) {
          rseg = substr(after, RSTART, RLENGTH)
          rlen = RLENGTH
          sub(/^[-–]§?/, "", rseg)
          second = rseg + 0
          pos += rlen
        }

        prefix = substr(line, 1, start - 1)
        qword = prefix
        sub(/[ \t]+$/, "", qword)
        word = ""
        if (match(qword, /[A-Za-z][A-Za-z0-9_.-]*$/)) {
          word = substr(qword, RSTART, RLENGTH)
        }
        low = tolower(word)
        doc = ""
        unknown_doc = ""
        if (low == "spec" || low == "spec.md") doc = "spec"
        else if (low == "evidence" || low == "evidence.md") doc = "evidence"
        else if (low == "principles" || low == "principles.md") doc = "principles"
        else if (low == "intent" || low == "intent.md") {
          doc = "intent"
          unknown_doc = word
        } else if (low ~ /\.md$/ ||
                   low == "verdict" || low == "memory" || low == "ledger" ||
                   low == "onboarding" || low == "writing" || low == "plan") {
          unknown_doc = word
        }

        # Ambiguous prose such as "spec (or intent / fallback intent) §1–§2".
        if (doc == "" && unknown_doc == "") {
          paren = prefix
          sub(/[ \t]+$/, "", paren)
          if (paren ~ /\)$/ && tolower(paren) ~ /(spec|intent)/) {
            printf "%s:%d: ambiguous unqualified § reference after parenthetical: qualify as spec §N or intent §N\n", file, NR
          }
        }

        if (unknown_doc != "") {
          printf "%s:%d: unresolved § reference with unknown document qualifier %s\n", file, NR, unknown_doc
          continue
        }

        if (doc == "") doc = default_doc(file)
        if (doc == "intent") {
          printf "%s:%d: unresolved § reference: unexpected intent § reference\n", file, NR
          continue
        }
        if (doc == "spec" || doc == "evidence" || doc == "principles") {
          if (first <= second) {
            lo = first
            hi = second
          } else {
            lo = second
            hi = first
          }
          for (n = lo; n <= hi; n++) {
            if (!doc_has(doc, n)) {
              printf "%s:%d: unresolved § reference: %s §%d not found in template sections (%s)\n", file, NR, doc, n, doc_list(doc)
            }
          }
        }
      }
    }
  ' "$md" >"$tmp/refs.out" 2>"$tmp/refs.err"
  if [ -s "$tmp/refs.err" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] && report "internal awk error in section check for $md: $line"
    done <"$tmp/refs.err"
  fi
  report_file "$tmp/refs.out"
done <"$tmp/md.list"

# ---------------------------------------------------------------------------
# 3b. Step references resolve to numbered steps in the target SKILL.md.
# ---------------------------------------------------------------------------
extract_steps() {
  if [ ! -f "$1" ]; then
    printf ''
    return
  fi
  awk '
    /^## Steps[ \t]*$/ { in_steps = 1; next }
    /^## / && in_steps { in_steps = 0 }
    in_steps && /^[0-9]+\. \*\*/ {
      match($0, /^[0-9]+/)
      printf "%s ", substr($0, RSTART, RLENGTH)
    }
  ' "$1" | sed 's/[[:space:]]*$//'
}

steps_spec=$(extract_steps skills/swe/spec/SKILL.md)
steps_execute=$(extract_steps skills/swe/execute/SKILL.md)
steps_verify=$(extract_steps skills/swe/verify/SKILL.md)
steps_audit=$(extract_steps skills/swe/audit/SKILL.md)
steps_harden=$(extract_steps skills/swe/harden/SKILL.md)

while IFS= read -r md; do
  [ -n "$md" ] || continue
  cur_skill=""
  case "$md" in
    skills/swe/*/SKILL.md)
      rel=${md#skills/swe/}
      cand=${rel%%/*}
      case "$cand" in
        spec|execute|verify|audit|harden) cur_skill=$cand ;;
      esac
      ;;
  esac
  : >"$tmp/steps.out"
  awk \
    -v file="$md" \
    -v cur_skill="$cur_skill" \
    -v s_spec="$steps_spec" \
    -v s_execute="$steps_execute" \
    -v s_verify="$steps_verify" \
    -v s_audit="$steps_audit" \
    -v s_harden="$steps_harden" '
    BEGIN {
      steps["spec"] = s_spec
      steps["execute"] = s_execute
      steps["verify"] = s_verify
      steps["audit"] = s_audit
      steps["harden"] = s_harden
    }
    function known_skill(s) {
      return s == "spec" || s == "execute" || s == "verify" ||
             s == "audit" || s == "harden"
    }
    function has_step(skill, n) {
      return index(" " steps[skill] " ", " " n " ") > 0
    }
    {
      line = $0
      pos = 1
      while (pos <= length(line)) {
        tail = substr(line, pos)
        if (!match(tail, /Steps?[ \t]+[0-9]+([–-][0-9]+)?/)) break
        start = pos + RSTART - 1
        seg = substr(line, start, RLENGTH)
        pos = start + RLENGTH

        prev_c = (start > 1) ? substr(line, start - 1, 1) : ""
        if (prev_c ~ /[A-Za-z0-9_]/) continue

        prefix = substr(line, 1, start - 1)
        pt = prefix
        sub(/[ \t]+$/, "", pt)
        sub(/[`*]+$/, "", pt)
        sub(/[ \t]+$/, "", pt)
        pword = ""
        if (match(pt, /[A-Za-z][A-Za-z0-9_-]*$/)) {
          pword = tolower(substr(pt, RSTART, RLENGTH))
        } else if (match(pt, /[A-Za-z][A-Za-z0-9_-]*'\''s$/)) {
          pword = tolower(substr(pt, RSTART, RLENGTH - 2))
        }
        skill = ""
        if (known_skill(pword)) {
          skill = pword
        } else if (cur_skill != "") {
          skill = cur_skill
        }

        # Extract first and optional second step numbers from seg.
        nline = seg
        a = -1
        b = -1
        while (match(nline, /[0-9]+/)) {
          n = substr(nline, RSTART, RLENGTH) + 0
          if (a < 0) a = n
          else b = n
          nline = substr(nline, RSTART + RLENGTH)
        }
        if (a < 0) continue
        if (b < 0) b = a
        if (a > b) {
          t = a
          a = b
          b = t
        }

        if (skill == "") {
          printf "%s:%d: unresolved Step reference \"%s\": not in a skill SKILL.md and no skill qualifier\n", file, NR, seg
          continue
        }
        for (n = a; n <= b; n++) {
          if (!has_step(skill, n)) {
            printf "%s:%d: unresolved Step reference \"%s\": %s SKILL.md has steps [%s]\n", file, NR, seg, skill, steps[skill]
          }
        }
      }
    }
  ' "$md" >"$tmp/steps.out" 2>"$tmp/steps.err"
  if [ -s "$tmp/steps.err" ]; then
    while IFS= read -r line; do
      [ -n "$line" ] && report "internal awk error in step check for $md: $line"
    done <"$tmp/steps.err"
  fi
  report_file "$tmp/steps.out"
done <"$tmp/md.list"

# ---------------------------------------------------------------------------
# 4. Verdict naming (case-insensitive, anywhere under skills/swe).
# The patterns are split so this checker does not match itself.
# ---------------------------------------------------------------------------
forbidden='60-Second Ver''dict|Independent Ver''ification Verdict|60-Second Ver''ification Verdict'
if grep -rniI -E "$forbidden" skills/swe >"$tmp/verdict.out" 2>/dev/null; then
  while IFS= read -r line; do
    [ -n "$line" ] && report "forbidden verdict name: $line"
  done <"$tmp/verdict.out"
fi

# ---------------------------------------------------------------------------
# 5. Scripts in bin are executable (except the sourced swe-lib.sh library,
# which may be non-executable); all bin and bin/tests scripts pass sh -n.
# Step lists in section 3b are extracted dynamically from each SKILL.md, so
# they stay aligned if a step is merged (e.g. spec Step 7 into Step 6): only
# references to the merged step number would then (correctly) fail.
# ---------------------------------------------------------------------------
bin_dir="skills/swe/swe-references/bin"
for f in "$bin_dir"/*; do
  [ -f "$f" ] || continue
  case ${f##*/} in
    swe-lib.sh)
      # Sourced helper library, not a standalone CLI: it may be
      # non-executable, but the sh -n check below still applies to it.
      ;;
    *)
      if [ ! -x "$f" ]; then
        report "script is not executable: $f"
      fi
      ;;
  esac
  if ! sh -n "$f" >"$tmp/sh-n.out" 2>&1; then
    report "shell syntax error: $f"
    while IFS= read -r line; do
      [ -n "$line" ] && report "  $line"
    done <"$tmp/sh-n.out"
  fi
done

for f in "$bin_dir"/tests/*.sh; do
  [ -f "$f" ] || continue
  if [ ! -x "$f" ]; then
    report "test script is not executable: $f"
  fi
  if ! sh -n "$f" >"$tmp/sh-n.out" 2>&1; then
    report "shell syntax error: $f"
    while IFS= read -r line; do
      [ -n "$line" ] && report "  $line"
    done <"$tmp/sh-n.out"
  fi
done

if [ "$failures" -ne 0 ]; then
  printf 'test-suite-selfcheck: %s failure(s)\n' "$failures" >&2
  exit 1
fi

printf 'test-suite-selfcheck: PASS\n'
exit 0
