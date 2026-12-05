# shellcheck shell=bash
# Middleware. A route lists it after its action, as name:arguments, and it runs before the action:
#
#   route POST /posts PostController::store throttle:20,1
#
# Each one is a function called middleware::<name>. To stop the request, it calls abort.

THROTTLE_PATH=${THROTTLE_PATH:-storage/framework/throttle}

middleware::run() {
  local item name
  for item in "$@"; do
    name=${item%%:*}
    declare -F "middleware::$name" > /dev/null || { Log::error "Middleware [$name] is not defined."; abort 500; }
    if [[ $item == *:* ]]; then "middleware::$name" "${item#*:}"; else "middleware::$name"; fi
  done
}

# The client's address. Behind a proxy, socat's peer is the proxy, so every visitor would share one
# address. TRUSTED_PROXY_HEADER names a header the proxy sets to the real client address. Only set it
# when a proxy you trust replaces that header, or visitors can send their own and pick any address.
http::client_ip() {
  local header=${TRUSTED_PROXY_HEADER:-} ip=''
  [[ -n $header ]] && ip=${REQUEST_HEADERS[${header,,}]:-}
  printf '%s' "${ip:-${SOCAT_PEERADDR:-unknown}}"
}

# throttle:<max>,<minutes>: at most <max> requests per client every <minutes> minutes, then 429.
#
# Each request appends one byte to a file for the client and the current window, and the file's size
# is the count. A write of one byte with O_APPEND (>>) is atomic, so two requests at once can't both
# read 19 and both write 20, and there's no lock to take.
middleware::throttle() {
  local max=${1%%,*} minutes=${1#*,} seconds window client prefix count
  seconds=$(( minutes * 60 ))
  window=$(( EPOCHSECONDS / seconds ))
  client=$(http::client_ip)
  prefix="$THROTTLE_PATH/${client//[^[:alnum:].:]/_}-$max-$minutes"
  mkdir -p "$THROTTLE_PATH"
  rm -f "$prefix-$(( window - 1 ))"   # the last window's count is finished with
  printf . >> "$prefix-$window"
  count=$(stat -c %s "$prefix-$window")
  header X-RateLimit-Limit "$max"
  header X-RateLimit-Remaining $(( count < max ? max - count : 0 ))
  if (( count > max )); then
    header Retry-After $(( (window + 1) * seconds - EPOCHSECONDS ))
    abort 429
  fi
}
