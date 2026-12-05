# shellcheck shell=bash
# The HTTP kernel. socat gives every connection its own process, with the socket on stdin and stdout.
# We read the request from stdin, run the route with stdout pointed at a temporary file,
# and send the response when the process exits.

# shellcheck disable=SC2034 # used by the router, views and validation
declare -gA REQUEST=() REQUEST_HEADERS=() RESPONSE_HEADERS=() ERRORS=()
# shellcheck disable=SC2034
declare -g REQUEST_METHOD='' REQUEST_TARGET='' REQUEST_PATH='' REQUEST_QUERY='' REQUEST_BODY=''
declare -g RESPONSE_STATUS=200 RESPONSE_STREAMED=0 BODY_FILE='' REQUEST_STARTED=''

declare -gA HTTP_REASONS=(
  [200]=OK [201]=Created [204]="No Content" [302]=Found [404]="Not Found" [405]="Method Not Allowed"
  [422]="Unprocessable Content" [429]="Too Many Requests" [500]="Internal Server Error" [503]="Service Unavailable"
)

http::read_request() {
  local line key value
  IFS= read -r line || return 1
  line=${line%$'\r'}
  read -r REQUEST_METHOD REQUEST_TARGET _ <<< "$line"
  REQUEST_PATH=${REQUEST_TARGET%%\?*}
  [[ $REQUEST_TARGET == *\?* ]] && REQUEST_QUERY=${REQUEST_TARGET#*\?}

  while IFS= read -r line; do
    line=${line%$'\r'}                  # HTTP lines end in \r\n
    [[ -z $line ]] && break             # a blank line ends the headers
    key=${line%%:*} value=${line#*:}
    REQUEST_HEADERS[${key,,}]=${value# }
  done

  local length=${REQUEST_HEADERS[content-length]:-0}
  if (( length > 0 )); then
    # read -N counts characters, but Content-Length counts bytes, so read in the C locale.
    LC_ALL=C IFS= read -r -N "$length" REQUEST_BODY || true
  fi

  http::parse_params "$REQUEST_QUERY"
  if [[ ${REQUEST_HEADERS[content-type]:-} == application/x-www-form-urlencoded* ]]; then
    http::parse_params "$REQUEST_BODY"
  fi
}

http::urldecode() {
  local s=${1//+/ }
  printf '%b' "${s//%/\\x}"
}

http::parse_params() {
  local pair key value
  local -a pairs
  [[ -n $1 ]] || return 0
  IFS='&' read -r -a pairs <<< "$1"
  for pair in "${pairs[@]}"; do
    key=$(http::urldecode "${pair%%=*}")
    value=$(http::urldecode "${pair#*=}")
    REQUEST[$key]=$value
  done
}

request() { printf '%s' "${REQUEST[$1]-${2-}}"; }
old()     { e "${REQUEST[$1]-}"; }

status() { RESPONSE_STATUS=$1; }
header() { RESPONSE_HEADERS[${1,,}]=$2; }

redirect() {
  status "${2:-302}"
  header Location "$1"
  : > "$BODY_FILE"
}

# Stop the request here. exit runs the EXIT trap, which sends the response.
abort() {
  status "$1"
  : > "$BODY_FILE"
  if [[ -f resources/views/errors/$1.blade.sh ]]; then
    view "errors.$1"
  else
    printf '%s %s\n' "$1" "${HTTP_REASONS[$1]:-Error}"
  fi
  exit 0
}

# For responses that can't be buffered (Server-Sent Events): write the headers straight to the socket on fd 3.
http::stream() {
  RESPONSE_STREAMED=1
  printf 'HTTP/1.1 200 OK\r\nContent-Type: %s\r\nCache-Control: no-cache\r\nConnection: keep-alive\r\n\r\n' "$1" >&3
  http::access_log 200
}

http::send() {
  local code=$?
  # The request is over. If the visitor has gone, the writes below fail, and that's not an exception.
  trap - ERR
  (( RESPONSE_STREAMED )) && { rm -f "$BODY_FILE"; return; }
  exec 1>&3   # stdout is the socket again
  local length name
  length=$(stat -c %s "$BODY_FILE")
  printf 'HTTP/1.1 %s %s\r\n' "$RESPONSE_STATUS" "${HTTP_REASONS[$RESPONSE_STATUS]:-Unknown}"
  for name in "${!RESPONSE_HEADERS[@]}"; do
    printf '%s: %s\r\n' "$name" "${RESPONSE_HEADERS[$name]}"
  done
  printf 'content-length: %s\r\nconnection: close\r\n\r\n' "$length"
  [[ $REQUEST_METHOD == HEAD ]] || cat "$BODY_FILE"
  rm -f "$BODY_FILE"
  http::access_log "$RESPONSE_STATUS"
  return "$code"
}

http::access_log() {
  local ms=$(( (${EPOCHREALTIME/./} - ${REQUEST_STARTED/./}) / 1000 ))
  printf '  %(%F %T)T %-6s %-28s %s  %sms\n' -1 "$REQUEST_METHOD" "$REQUEST_TARGET" "$1" "$ms" >&4
  broadcast requests RequestHandled "$(json method="$REQUEST_METHOD" path="$REQUEST_TARGET" status="$1" ms="$ms" pid="$$")"
}

# The exception handler. With set -E, this runs for any failing command in any function.
http::exception() {
  local code=$1 command=$2 line=$3 frame=0 trace=''
  trap - ERR
  while caller "$frame" > /dev/null; do
    trace+="$(caller "$frame")"$'\n'
    frame=$((frame + 1))
  done
  Log::error "Command [$command] failed with exit code $code at line $line"
  RESPONSE_STATUS=500
  : > "$BODY_FILE"
  view errors.500 command="$command" code="$code" trace="$trace" 2>/dev/null || echo "500 Server Error"
}

http::handle() {
  REQUEST_STARTED=$EPOCHREALTIME
  exec 3>&1 4>&2   # keep the socket on fd 3, and the server log on fd 4
  http::read_request || return 0
  RESPONSE_HEADERS[content-type]="text/html; charset=utf-8"
  RESPONSE_HEADERS[x-powered-by]="Laravel Bash"
  BODY_FILE=$(mktemp)
  trap http::send EXIT
  trap 'http::exception $? "$BASH_COMMAND" $LINENO' ERR
  exec 1>"$BODY_FILE"   # from here on, anything printed is the response body
  router::dispatch
}
