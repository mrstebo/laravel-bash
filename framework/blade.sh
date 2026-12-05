# shellcheck shell=bash
# Blade. Views are Bash files that print HTML with heredocs, so they are already "compiled".
#
#   view posts.show post="$post" title="Hello"
#   LAYOUT=site view welcome            # wrap it in layouts/site.blade.sh instead of app
#
# Each key=value becomes a variable in the view. A value holding exactly one row of query results
# (a header line and one data line) becomes an associative array, so the view can use ${post[title]}.
# A value holding several rows stays as text, for the view to loop over with next_row.

view() {
  local __view=$1 __pair __key __value __file
  shift
  __file="resources/views/${__view//.//}.blade.sh"
  if [[ ! -f $__file ]]; then
    echo "View [$__view] not found." >&2
    return 1
  fi

  for __pair in "$@"; do
    __key=${__pair%%=*} __value=${__pair#*=}
    if [[ $__value == *$'\t'* && $(wc -l <<< "$__value") -eq 2 ]]; then
      local -A "$__key"
      record "$__key" <<< "$__value"
    else
      local "$__key=$__value"
    fi
  done

  local slot
  # shellcheck disable=SC1090
  slot=$(source "$__file")

  if [[ $__view == layouts.* || $__view == partials.* || ${LAYOUT:-app} == none ]]; then
    printf '%s\n' "$slot"
  else
    # shellcheck disable=SC1090
    source "resources/views/layouts/${LAYOUT:-app}.blade.sh"
  fi
}

# {{ $value }}: escape HTML with parameter expansion. No sed, so no fork.
# The replacements are quoted because, since Bash 5.2, an unquoted & in a replacement
# means "the text that matched" (shopt patsub_replacement), just like in sed.
e() {
  local s=${1-}
  s=${s//&/"&amp;"}
  s=${s//</"&lt;"}
  s=${s//>/"&gt;"}
  s=${s//\"/"&quot;"}
  s=${s//\'/"&#39;"}
  printf '%s' "$s"
}

# @error('title')
error() {
  [[ -n ${ERRORS[$1]-} ]] || return 0
  printf '<p class="error">%s</p>' "$(e "${ERRORS[$1]}")"
}

# Split a tab-separated line into fields. IFS=$'\t' would collapse empty fields, because tab counts
# as whitespace, so we swap tabs for ASCII 0x1F (the unit separator), which IFS treats literally.
fields() {
  local -n __fields_out=$1
  IFS=$'\x1f' read -r -a __fields_out <<< "${2//$'\t'/$'\x1f'}"
}

# Read a header line and one data line from stdin into the associative array named $1.
record() {
  local -n __record=$1
  local __header __line __i
  local -a __cols __vals
  IFS= read -r __header || return 1
  IFS= read -r __line || return 1
  fields __cols "$__header"
  fields __vals "$__line"
  __record=()
  for __i in "${!__cols[@]}"; do
    # shellcheck disable=SC2004 # an associative array key, not arithmetic
    __record[${__cols[__i]}]=${__vals[__i]-}
  done
}

# while next_row post; do ...; done <<< "$posts"
# The first call reads the header; each call after that fills the associative array named $1.
next_row() {
  local -n __row=$1
  local __line __i
  local -a __vals
  if [[ -z ${__NEXT_ROW_COLS+set} ]]; then
    IFS= read -r __line || return 1
    fields __NEXT_ROW_COLS "$__line"
  fi
  if ! IFS= read -r __line || [[ -z $__line ]]; then
    unset __NEXT_ROW_COLS
    return 1
  fi
  fields __vals "$__line"
  __row=()
  for __i in "${!__NEXT_ROW_COLS[@]}"; do
    # shellcheck disable=SC2004 # an associative array key, not arithmetic
    __row[${__NEXT_ROW_COLS[__i]}]=${__vals[__i]-}
  done
}
