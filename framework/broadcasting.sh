# shellcheck shell=bash
# Broadcasting, over Server-Sent Events. `broadcast` appends a line to a log file; each
# /broadcasting/{channel} request follows that file with tail -F and streams matching lines.

BROADCAST_LOG=storage/broadcasts/broadcasts.log

# broadcast orders OrderShipped '{"order_id":"1"}'
broadcast() {
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$BROADCAST_LOG"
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
  tail -n 0 -F "$BROADCAST_LOG" 2> /dev/null \
    | grep --line-buffered "^${channel}"$'\t' \
    | while IFS=$'\t' read -r _ event data; do
        printf 'event: %s\ndata: %s\n\n' "$event" "$data"
      done >&3
}
