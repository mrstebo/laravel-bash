# shellcheck shell=bash
# ./artisan dev: Laravel's `composer run dev` starts the server, a queue worker, Pail and Vite
# together with the concurrently npm package. Ours starts the server, the queue workers, the event
# listener, the scheduler and the log, with &.
#
# Each one is a real ./artisan process, not a function in this one, so `pkill -f 'artisan event:listen'`
# can still find the listener. Its output goes through a process substitution that adds a coloured
# prefix, so $! is the artisan process itself, not the prefixer.

declare -gA DEV_PROCESSES=()

dev::prefix() {
  local name=$1 colour=$2 line
  while IFS= read -r line; do
    printf '\e[%sm%8s\e[0m \e[90m│\e[0m %s\n' "$colour" "$name" "$line"
  done
}

dev::start() {
  local name=$1 colour=$2
  shift 2
  # 3>&- closes fd 3 for the child, in case whoever started us is waiting on it (bats does).
  "$@" > >(dev::prefix "$name" "$colour") 2>&1 3>&- &
  DEV_PROCESSES[$!]=$name
}

dev::stop() {
  trap - INT TERM
  kill "${!DEV_PROCESSES[@]}" 2> /dev/null
  wait
}

artisan::dev() {
  local pid code
  artisan::info "Starting the server, 4 queue workers, the event listener, the scheduler and the log."
  touch storage/logs/laravel.log
  trap 'dev::stop; exit 0' INT TERM

  dev::start server   35 ./artisan serve
  dev::start queue    36 ./artisan queue:work --workers=4
  dev::start events   33 ./artisan event:listen
  dev::start schedule 32 ./artisan schedule:work
  dev::start log      90 tail -n 0 -F storage/logs/laravel.log   # Laravel Pail is tail -F

  # Like concurrently --kill-others: when any of them stops, stop the rest.
  wait -n -p pid || code=$?
  printf '\n  [%s] exited with code %s. Stopping the others.\n' "${DEV_PROCESSES[${pid:-}]:-?}" "${code:-0}"
  dev::stop
  return "${code:-1}"
}
