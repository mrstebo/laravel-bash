# shellcheck shell=bash
# Events. Listeners run in a long-lived process (./artisan event:listen), and events reach it as signals.
#
# Signals are a doorbell, not a letterbox: there are only two for our own use (USR1 and USR2),
# they carry no data, and two that arrive close together can be merged into one. So `event` writes
# the payload to a log file first, then rings the doorbell, and the listener reads everything new.

EVENT_LOG=storage/events/events.log
declare -gA LISTENERS=()

# listen OrderShipped SendShipmentNotification
listen() {
  LISTENERS[$1]+="$2 "
}

# event OrderShipped order_id=1
event() {
  local name=$1 payload
  shift
  payload=$(event::payload "$@")
  printf '%s\t%s\n' "$name" "$payload" >> "$EVENT_LOG"

  # Events that implement ShouldBroadcast define a broadcastOn function.
  if declare -F "$name::broadcastOn" > /dev/null; then
    broadcast "$("$name::broadcastOn" "$@")" "$name" "$payload"
  fi

  if ! pkill -USR1 -f 'artisan event:listen'; then
    Log::warning "No event listener is running. [$name] will be handled when one starts."
  fi
}

# key=value pairs to a JSON object, with jq doing the quoting.
event::payload() {
  local pair
  local -a args=()
  for pair in "$@"; do
    args+=(--arg "${pair%%=*}" "${pair#*=}")
  done
  jq -cn '$ARGS.named' "${args[@]}"
}

event::drain() {
  local line name payload listener
  local -a lines
  mapfile -t -s "$EVENT_OFFSET" lines < "$EVENT_LOG"   # everything after what we've already seen
  EVENT_OFFSET=$(( EVENT_OFFSET + ${#lines[@]} ))
  for line in "${lines[@]}"; do
    IFS=$'\t' read -r name payload <<< "$line"
    for listener in ${LISTENERS[$name]-}; do
      "$listener::handle" "$payload" || Log::error "Listener [$listener] failed for [$name]"
    done
  done
}

artisan::event_listen() {
  touch "$EVENT_LOG"
  EVENT_OFFSET=$(wc -l < "$EVENT_LOG")   # only new events
  trap event::drain USR1
  trap 'exit 0' INT TERM
  artisan::info "Listening for events (PID $$). Send one with: kill -USR1 $$"
  while :; do
    # A trap only runs when the current command finishes. `sleep 60` would make us wait up
    # to a minute, but `wait` is interrupted by signals, so sleep in the background and wait.
    sleep 60 &
    wait $! || true
    kill $! 2> /dev/null || true
  done
}
