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
  printf ': connected to %s\n\n' "$channel" >&3

  # tail -F keeps following the file even if it's rotated or recreated.
  # grep --line-buffered sends each line on at once; without it, grep saves its output up in
  # 4 KB blocks because it's writing to a pipe, and the events arrive late, all together.
  local pattern="^${channel}"$'\t'
  [[ $channel == pulse ]] && pattern='.'
  tail -n 0 -F "$BROADCAST_LOG" 2> /dev/null \
    | grep --line-buffered -- "$pattern" \
    | while :; do
        if IFS=$'\t' read -r -t "$BROADCAST_HEARTBEAT" from event data; then
          if [[ $channel == pulse ]]; then
            printf 'event: pulse\ndata: {"channel":"%s","event":"%s","data":%s}\n\n' "$from" "$event" "$data"
          else
            printf 'event: %s\ndata: %s\n\n' "$event" "$data"
          fi
        elif (( $? > 128 )); then
          # read -t timed out. A comment line keeps proxies from closing a quiet connection, and if
          # the visitor has gone, writing to the closed socket ends this process now, not at the next event.
          printf ': ping\n\n'
        else
          break   # tail stopped
        fi
      done >&3
}
