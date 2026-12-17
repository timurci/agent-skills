#!/bin/sh
# swe-lib.sh: sourced helper library for the swe-* scripts. Not a CLI.
# Source it (from a script in this directory) with:
#   . "$script_dir/swe-lib.sh"
# When sourced, $0 is the caller's name/path; when executed directly,
# $0 is this file, so the guard below rejects direct execution.

case "$0" in
  */swe-lib.sh|swe-lib.sh)
    printf 'swe-lib.sh: sourced library, not a standalone command\n' >&2
    exit 1
    ;;
esac

PROBE_ERR=""

trim() {
  printf '%s' "$1" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

strip_bt() {
  printf '%s' "$1" \
    | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' \
    | sed 's/^`\(.*\)`$/\1/' \
    | sed 's/^[[:space:]]*//; s/[[:space:]]*$//'
}

strip_val() {
  printf '%s' "$1" | tr -d '\r' | sed \
    -e 's/^[[:space:]]*//' \
    -e 's/[[:space:]]*$//' \
    -e 's/^`//' \
    -e 's/`$//' \
    -e 's/^[[:space:]]*//' \
    -e 's/[[:space:]]*$//'
}

get_field() {
  _f=$1
  _l=$2
  _v=$(sed -n "s/^[[:space:]]*${_l}:[[:space:]]*//p" "$_f" | sed -n '1p')
  if [ -z "$_v" ]; then
    _v=$(sed -n \
      -e "s/^[[:space:]]*-[[:space:]]*\*\*${_l}:\*\*[[:space:]]*//p" \
      -e "s/^[[:space:]]*\*\*${_l}:\*\*[[:space:]]*//p" "$_f" | sed -n '1p')
  fi
  strip_val "$_v"
}

valid_tid() {
  case "$1" in
    '') return 1 ;;
  esac
  printf '%s' "$1" | grep -Eq '^[0-9]{8}-[a-z0-9][a-z0-9-]*$'
}

is_uint() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
    *) return 0 ;;
  esac
}

get_terminal() {
  tr -d '\r' < "$1" | awk '
    /^##[[:space:]]+Terminal State[[:space:]]*$/ { in_sec=1; next }
    in_sec && /^##[[:space:]]/ { exit }
    in_sec && NF {
      line=$0
      sub(/^[[:space:]]+/, "", line)
      sub(/[[:space:]]+$/, "", line)
      gsub(/`/, "", line)
      sub(/^[[:space:]]+/, "", line)
      sub(/[[:space:]]+$/, "", line)
      print line
      exit
    }
  '
}

has_heading() {
  awk -v h="$2" '
    {
      s = $0
      sub(/[[:space:]]+$/, "", s)
      if (s == h) { found = 1; exit }
    }
    END { exit found ? 0 : 1 }
  ' "$1"
}

field_line() {
  awk -v label="$2" '
    {
      s = $0
      sub(/^[[:space:]]+/, "", s)
      p = "- **" label ":**"
      if (index(s, p) == 1) { print $0; exit }
    }
  ' "$1"
}

field_value() {
  line=$(field_line "$1" "$2")
  [ -n "$line" ] || return 0
  printf '%s\n' "$line" | awk -v label="$2" '
    {
      s = $0
      sub(/^[[:space:]]+/, "", s)
      p = "- **" label ":**"
      v = substr(s, length(p) + 1)
      sub(/^[[:space:]]+/, "", v)
      sub(/[[:space:]]+$/, "", v)
      print v
    }
  '
}

has_field() {
  [ -n "$(field_line "$1" "$2")" ]
}

is_full_hex() {
  printf '%s' "$1" | grep -Eq '^[0-9a-f]{40}$|^[0-9a-f]{64}$'
}

resolve_commit() {
  _ref=$1
  case "$_ref" in
    '') return 1 ;;
  esac
  _id=$(git rev-parse --verify --quiet "${_ref}^{commit}" 2>/dev/null) || return 1
  if ! is_full_hex "$_id"; then
    return 1
  fi
  _type=$(git cat-file -t "$_id" 2>/dev/null) || return 1
  [ "$_type" = "commit" ] || return 1
  printf '%s\n' "$_id"
}

split_ledger_entries() {
  sl_ledger=$1
  sl_dir=$2
  mkdir -p "$sl_dir"
  awk -v dir="$sl_dir" '
    /^## Entries[[:space:]]*$/ { in_entries = 1; next }
    in_entries && /^## / { in_entries = 0; next }
    in_entries && /^### / {
      n++
      fn = sprintf("%s/%04d.entry", dir, n)
      print > fn
      cur = fn
      next
    }
    in_entries && cur != "" { print >> cur }
    END { print n + 0 }
  ' "$sl_ledger"
}

entry_name() {
  awk '
    NR == 1 {
      s = $0
      sub(/^###[[:space:]]*/, "", s)
      sub(/[[:space:]]+$/, "", s)
      print s
      exit
    }
  ' "$1"
}

seen_bullets() {
  awk '
    function ltrim(s) { sub(/^[[:space:]]+/, "", s); return s }
    {
      s = $0
      s = ltrim(s)
      if (index(s, "- **Seen:**") == 1) {
        seen = 1
        rest = substr(s, length("- **Seen:**") + 1)
        gsub(/^[[:space:]]+/, "", rest)
        gsub(/[[:space:]]+$/, "", rest)
        if (rest != "") print rest
        next
      }
      if (seen) {
        if (s ~ /^- \*\*/) { seen = 0; next }
        if (s ~ /^## /) { seen = 0; next }
        if (s ~ /^- /) print s
      }
    }
  ' "$1"
}

# Parse one Seen bullet: "path:line @ Task-ID" (leading "- " and backticks
# are stripped). Splits on the LAST @ so paths containing @ (for example
# packages/@scope/pkg/a.ts) parse cleanly. On success sets PSL_PATH (path
# without :line), PSL_LINENO and PSL_TID and returns 0. PSL_BEFORE_AT (the
# trimmed text before the last @) and PSL_TID are set whenever an @ is
# present, even on failure. On failure PARSE_SEEN_ERR is "no-at" or
# "no-line" and the return status is 1.
parse_seen_line() {
  PSL_PATH=""
  PSL_LINENO=""
  PSL_TID=""
  PSL_BEFORE_AT=""
  PARSE_SEEN_ERR=""
  _psl_clean=$(printf '%s' "$1" | sed 's/^[[:space:]]*-[[:space:]]*//; s/`//g')
  _psl_clean=$(trim "$_psl_clean")
  case "$_psl_clean" in
    *@*) ;;
    *)
      PARSE_SEEN_ERR="no-at"
      return 1
      ;;
  esac
  PSL_TID=$(trim "${_psl_clean##*@}")
  PSL_BEFORE_AT=$(trim "${_psl_clean%@*}")
  case "$PSL_BEFORE_AT" in
    *:*)
      PSL_LINENO=${PSL_BEFORE_AT##*:}
      PSL_PATH=${PSL_BEFORE_AT%:*}
      ;;
    *)
      PARSE_SEEN_ERR="no-line"
      return 1
      ;;
  esac
  if [ -z "$PSL_PATH" ] || ! is_uint "$PSL_LINENO"; then
    PARSE_SEEN_ERR="no-line"
    PSL_PATH=""
    PSL_LINENO=""
    return 1
  fi
  return 0
}

# Tokenize a probe into shell words, honoring single quotes, double quotes,
# adjacent concatenated quoted/unquoted parts, and backslash escapes.
# Prints each token prefixed with "W" (so tokens can never collide with the
# here-doc terminator) and exits nonzero on malformed quoting or on any $
# outside single quotes (inside single quotes $ is literal). A backslash
# still escapes the next character for quote tracking outside single
# quotes, but an escaped $ is rejected too: only single-quoted $ is safe.
probe_tokens() {
  printf '%s\n' "$1" | awk '
    BEGIN { tok = ""; have = 0; q = 0; err = 0 }
    {
      line = $0
      len = length(line)
      for (i = 1; i <= len; i++) {
        c = substr(line, i, 1)
        if (q == 1) {
          if (c == "\047") { q = 0 } else { tok = tok c }
        } else if (q == 2) {
          if (c == "\"") { q = 0 }
          else if (c == "\\") {
            i++
            if (i > len) { err = 1; break }
            d = substr(line, i, 1)
            if (d == "$") { err = 1; break }
            else if (d == "`" || d == "\"" || d == "\\") tok = tok d
            else tok = tok "\\" d
          } else if (c == "$") { err = 1; break }
          else { tok = tok c }
        } else {
          if (c == " " || c == "\t") {
            if (have) { print "W" tok; tok = ""; have = 0 }
          } else if (c == "\047") { q = 1; have = 1 }
          else if (c == "\"") { q = 2; have = 1 }
          else if (c == "\\") {
            i++
            if (i > len) { err = 1; break }
            if (substr(line, i, 1) == "$") { err = 1; break }
            tok = tok substr(line, i, 1); have = 1
          } else if (c == "$") {
            # Reject any $ outside single quotes ($*, $@, $#, $?, $-, $$,
            # $!, $var, ${...}, $(...), ANSI-C and locale quoting): sh -c
            # would expand it after this validation has run.
            err = 1; break
          } else { tok = tok c; have = 1 }
        }
      }
      if (err || q != 0) exit 1
    }
    END {
      if (err || q != 0) exit 1
      if (have) print "W" tok
    }
  '
}

# Validate an allowlisted read-only probe. Rejects shell metacharacters,
# any $ outside single quotes, malformed quoting, and option-level
# execution escapes (rg --pre*/--hostname-bin*/--no-config, git grep
# -O*/--open-files-in-pager*/--textconv*).
validate_probe_value() {
  vp_probe=$(trim "$1")
  PROBE_ERR=""
  if [ -z "$vp_probe" ]; then
    PROBE_ERR="empty probe"
    return 1
  fi
  if printf '%s' "$vp_probe" | grep -q '[;&|<>`]'; then
    PROBE_ERR="probe contains shell control/redirection characters"
    return 1
  fi
  case $vp_probe in
    *'
'*)
      PROBE_ERR="probe contains a newline"
      return 1
      ;;
  esac
  # Quote-aware $ scan: reject any $ outside single quotes. Single quotes
  # are literal in sh -c, so a $ there cannot expand; a backslash outside
  # single quotes escapes the next character for quote tracking, but an
  # escaped $ is still rejected.
  if ! printf '%s\n' "$vp_probe" | awk '
    BEGIN { q = 0; bad = 0 }
    {
      line = $0
      len = length(line)
      for (i = 1; i <= len; i++) {
        c = substr(line, i, 1)
        if (q == 1) {
          if (c == "\047") q = 0
        } else if (q == 2) {
          if (c == "\\") {
            i++
            if (i > len) { bad = 1; break }
            if (substr(line, i, 1) == "$") bad = 1
          } else if (c == "\"") { q = 0 }
          else if (c == "$") { bad = 1 }
        } else {
          if (c == "\\") {
            i++
            if (i > len) { bad = 1; break }
            if (substr(line, i, 1) == "$") bad = 1
          } else if (c == "\047") { q = 1 }
          else if (c == "\"") { q = 2 }
          else if (c == "$") { bad = 1 }
        }
        if (bad) break
      }
    }
    END { exit bad ? 1 : 0 }
  '; then
    PROBE_ERR='probe contains $ outside single quotes'
    return 1
  fi
  vp_tokens=$(probe_tokens "$vp_probe") || {
    PROBE_ERR="probe has malformed shell quoting"
    return 1
  }
  set --
  while IFS= read -r vp_line; do
    set -- "$@" "${vp_line#W}"
  done <<EOF
$vp_tokens
EOF
  if [ $# -lt 1 ]; then
    PROBE_ERR="empty probe"
    return 1
  fi
  case $1 in
    grep|test)
      ;;
    rg)
      shift
      for vp_tok in "$@"; do
        case $vp_tok in
          --*)
            vp_name=${vp_tok#--}
            vp_name=${vp_name%%=*}
            case $vp_name in
              p|pr|pre*|hostname-bin*|no-config*)
                PROBE_ERR="probe uses disallowed rg option: $vp_tok"
                return 1
                ;;
            esac
            ;;
        esac
      done
      ;;
    git)
      if [ $# -lt 2 ] || [ "$2" != "grep" ]; then
        PROBE_ERR="probe command not allowed: git ${2:-}"
        return 1
      fi
      shift 2
      for vp_tok in "$@"; do
        case $vp_tok in
          --*)
            vp_name=${vp_tok#--}
            vp_name=${vp_name%%=*}
            case $vp_name in
              op*|open-files-in-pager*|tex*|textconv*)
                PROBE_ERR="probe uses disallowed git grep option: $vp_tok"
                return 1
                ;;
            esac
            ;;
          -*)
            case $vp_tok in
              *O*)
                PROBE_ERR="probe uses disallowed git grep option: $vp_tok"
                return 1
                ;;
            esac
            ;;
        esac
      done
      ;;
    *)
      PROBE_ERR="probe command not allowed: $1"
      return 1
      ;;
  esac
  return 0
}
