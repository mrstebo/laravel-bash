# shellcheck shell=bash
# Broadcasting, over Server-Sent Events. `broadcast` appends a line to a log file; each
# /broadcasting/{channel} request follows that file with tail -F and streams matching lines.
#
# The pulse channel is special: it streams every channel, for the Pulse page.

BROADCAST_LOG=${BROADCAST_LOG:-storage/broadcasts/broadcasts.log}
BROADCAST_HEARTBEAT=${BROADCAST_HEARTBEAT:-15}   # seconds of quiet before a stream sends a ping

# broadcast orders OrderShipped '{"order_id":"1"}'
# The data must be JSON on one line. Use json to build it.
broadcast() {
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$BROADCAST_LOG"
}

# json id=42 job=ProcessPodcast: key=value pairs to a JSON object, with jq doing the quoting.
json() {
  local pair
  local -a args=()
  for pair in "$@"; do
    args+=(--arg "${pair%%=*}" "${pair#*=}")
  done
  jq -cn '$ARGS.named' "${args[@]}"
}

broadcast::stream() {
  local channel=$1
  [[ $channel =~ ^[a-z0-9._-]+$ ]] || abort 404
  touch "$BROADCAST_LOG"

  # A stream can't be buffered to work out Content-Length, so write straight to the socket on fd 3.
  http::stream text/event-stream
  printf ': connected to %s\n\n' "$channel" >&3 2> /dev/null || return 0

  # tail -F keeps following the file even if it's rotated or recreated.
  # grep --line-buffered sends each line on at once; without it, grep saves its output up in
  # 4 KB blocks because it's writing to a pipe, and the events arrive late, all together.
  # They run in a process substitution, so the loop below runs in this shell and can stop them.
  # 3>&- : they don't get the socket, so they can't hold it open after this process has gone.
  # trap - ERR : stopping them below isn't an error.
  # --pid=$$ : tail exits by itself once this process has gone, however it went. When the visitor
  # leaves, socat ends this process with SIGTERM before it can stop them, and then grep and the
  # subshell would live on with nobody to read from them.
  local pattern="^${channel}"$'\t' feed line
  [[ $channel == pulse ]] && pattern='.'
  exec {feed}< <(trap - ERR; tail -n 0 -F --pid=$$ "$BROADCAST_LOG" 2> /dev/null 3>&- | grep --line-buffered -- "$pattern" 3>&-)
  local feed_pid=$!

  # A write to a socket the visitor has closed fails with EPIPE, rather than killing us with SIGPIPE,
  # so the loop can tidy up after itself.
  trap '' PIPE
  while :; do
    if IFS= read -r -t "$BROADCAST_HEARTBEAT" -u "$feed" line; then
      broadcast::event "$channel" "$line" >&3 2> /dev/null || break
    elif (( $? > 128 )); then
      # read -t timed out. A comment line keeps proxies from closing a quiet connection, and if
      # the visitor has gone, the write fails and the stream ends now, not at the next event.
      printf ': ping\n\n' >&3 2> /dev/null || break
    else
      break   # tail stopped
    fi
  done
  pkill -P "$feed_pid" 2> /dev/null || true   # tail and grep
  exec {feed}<&-
}

broadcast::event() {
  local from event data
  IFS=$'\t' read -r from event data <<< "$2"
  if [[ $1 == pulse ]]; then
    printf 'event: pulse\ndata: {"channel":"%s","event":"%s","data":%s}\n\n' "$from" "$event" "$data"
  else
    printf 'event: %s\ndata: %s\n\n' "$event" "$data"
  fi
}
