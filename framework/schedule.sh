# shellcheck shell=bash
# Task scheduling. The crontab line from Laravel's docs works as it is:
#
#   * * * * * cd /var/www/html && ./artisan schedule:run >> /dev/null 2>&1

declare -ga SCHEDULE_COMMANDS=() SCHEDULE_FREQUENCIES=()

# schedule inspire everyMinute
schedule() {
  SCHEDULE_COMMANDS+=("$1")
  SCHEDULE_FREQUENCIES+=("$2")
}

schedule::due() {
  local minute hour
  printf -v minute '%(%M)T' -1
  printf -v hour '%(%H)T' -1
  # 10# forces base 10. Without it, Bash reads "08" and "09" as invalid octal numbers.
  minute=$((10#$minute)) hour=$((10#$hour))
  case $1 in
    everyMinute)      return 0 ;;
    everyFiveMinutes) (( minute % 5 == 0 )) ;;
    hourly)           (( minute == 0 )) ;;
    daily)            (( hour == 0 && minute == 0 )) ;;
    *) echo "Unknown frequency [$1]." >&2; return 1 ;;
  esac
}

artisan::schedule_run() {
  local i command lock output ran=0
  for i in "${!SCHEDULE_COMMANDS[@]}"; do
    schedule::due "${SCHEDULE_FREQUENCIES[i]}" || continue
    command=${SCHEDULE_COMMANDS[i]}
    lock="storage/framework/schedule-${command//[^a-z0-9]/-}.lock"
    printf '  %(%F %T)T Running [./artisan %s]\n' -1 "$command"
    # withoutOverlapping(): flock -n takes the lock, or gives up at once if a previous run still holds it.
    # shellcheck disable=SC2086
    if output=$(flock -n "$lock" ./artisan $command 2>&1); then
      printf '%s\n' "$output"
      broadcast artisan CommandFinished "$(json command="$command" source=schedule exit=0 output="$(artisan::plain <<< "$output")")"
    else
      printf '  Skipped [%s]: still running, or failed\n' "$command"
    fi
    ran=1
  done
  (( ran )) || printf '  No scheduled commands are ready to run.\n'
}

artisan::schedule_work() {
  artisan::info "Running scheduled tasks every minute."
  trap 'exit 0' INT TERM
  while :; do
    # Sleep until the start of the next minute, rather than `sleep 60`, which would drift
    # by however long the tasks took.
    sleep $(( 60 - $(printf '%(%s)T' -1) % 60 )) &
    wait $! || true
    artisan::schedule_run
  done
}

artisan::schedule_list() {
  local i
  echo
  for i in "${!SCHEDULE_COMMANDS[@]}"; do
    artisan::line "./artisan ${SCHEDULE_COMMANDS[i]}" "${SCHEDULE_FREQUENCIES[i]}"
  done
  echo
}
