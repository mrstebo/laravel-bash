# shellcheck shell=bash
# Routing. A route is a method, a pattern and a function. {params} become regex capture groups.

declare -ga ROUTE_METHODS=() ROUTE_URIS=() ROUTE_REGEXES=() ROUTE_ACTIONS=()

route() {
  local method=$1 uri=$2 action=$3 regex
  regex=$uri
  while [[ $regex =~ \{[a-z_]+\} ]]; do
    regex=${regex/"${BASH_REMATCH[0]}"/([^/]+)}
  done
  ROUTE_METHODS+=("$method")
  ROUTE_URIS+=("$uri")
  ROUTE_REGEXES+=("^${regex}$")
  ROUTE_ACTIONS+=("$action")
}

router::dispatch() {
  local i path_matched=0
  for i in "${!ROUTE_URIS[@]}"; do
    if [[ $REQUEST_PATH =~ ${ROUTE_REGEXES[i]} ]]; then
      path_matched=1
      [[ ${ROUTE_METHODS[i]} == "$REQUEST_METHOD" ]] || continue
      "${ROUTE_ACTIONS[i]}" "${BASH_REMATCH[@]:1}"
      return
    fi
  done
  (( path_matched )) && abort 405
  abort 404
}

router::list() {
  local i uri dots
  for i in "${!ROUTE_URIS[@]}"; do
    uri=${ROUTE_URIS[i]}
    printf -v dots '%*s' $(( 44 - ${#uri} )) ''
    printf '  \e[33m%-6s\e[0m %s %s %s\n' "${ROUTE_METHODS[i]}" "$uri" "${dots// /.}" "${ROUTE_ACTIONS[i]}"
  done
  printf '\n  Showing [%d] routes\n' "${#ROUTE_URIS[@]}"
}
