# shellcheck shell=bash
# Routing. A route is a method, a pattern, a function and, optionally, middleware.
# {params} become regex capture groups.
#
#   route POST /posts PostController::store throttle:20,1

declare -ga ROUTE_METHODS=() ROUTE_URIS=() ROUTE_REGEXES=() ROUTE_ACTIONS=() ROUTE_MIDDLEWARE=()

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
  ROUTE_MIDDLEWARE+=("${*:4}")
}

router::dispatch() {
  local i path_matched=0
  for i in "${!ROUTE_URIS[@]}"; do
    if [[ $REQUEST_PATH =~ ${ROUTE_REGEXES[i]} ]]; then
      path_matched=1
      # HEAD is GET without the body, which http::send leaves out.
      [[ ${ROUTE_METHODS[i]} == "$REQUEST_METHOD" || ($REQUEST_METHOD == HEAD && ${ROUTE_METHODS[i]} == GET) ]] || continue
      local -a params=("${BASH_REMATCH[@]:1}") middleware
      read -r -a middleware <<< "${ROUTE_MIDDLEWARE[i]}"
      middleware::run "${middleware[@]}"
      "${ROUTE_ACTIONS[i]}" "${params[@]}"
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
    printf '  \e[33m%-6s\e[0m %s %s %s' "${ROUTE_METHODS[i]}" "$uri" "${dots// /.}" "${ROUTE_ACTIONS[i]}"
    [[ -n ${ROUTE_MIDDLEWARE[i]} ]] && printf ' \e[90m%s\e[0m' "${ROUTE_MIDDLEWARE[i]}"
    printf '\n'
  done
  printf '\n  Showing [%d] routes\n' "${#ROUTE_URIS[@]}"
}
