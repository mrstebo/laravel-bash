# shellcheck shell=bash
# dd() had to be renamed: dd already exists, and it is far more dangerous.
# ddd is from Laravel 6. It's also the GNU Data Display Debugger. We kept it.

# dump posts title
dump() {
  local name
  for name in "$@"; do
    if [[ -n ${BODY_FILE:-} ]]; then
      printf '<pre class="card">%s</pre>\n' "$(e "$(declare -p "$name" 2>&1)")"
    else
      declare -p "$name" 2>&1
    fi
  done
}

# dump, then die. In a request, exit sends the response through the EXIT trap.
ddd() {
  dump "$@"
  exit 0
}
