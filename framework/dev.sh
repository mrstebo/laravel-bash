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

# In production, storage/ may be a new, empty volume that hides the folders the image came with.
# Make them again. Then wait for the database, which may still be starting, and migrate and seed it
# if it has never been migrated.
dev::prepare() {
  local tries=0
  mkdir -p storage/{logs,events,broadcasts,framework/throttle} "$QUEUE_PATH"/{pending,processing,failed}
  [[ $DB_CONNECTION != sqlite ]] || mkdir -p "$(dirname "$(DB::sqlite_path)")"
  until DB::statement 'SELECT 1' > /dev/null 2>&1; do
    (( ++tries < 30 )) || { artisan::error "The $DB_CONNECTION database isn't answering."; return 1; }
    (( tries > 1 )) || artisan::info "Waiting for the $DB_CONNECTION database."
    sleep 2
  done
  DB::statement 'SELECT 1 FROM migrations LIMIT 1' > /dev/null 2>&1 && return 0
  artisan::info "The $DB_CONNECTION database has never been migrated. Migrating and seeding it."
  ./artisan migrate --seed
}

artisan::dev() {
  local pid code
  dev::prepare
  artisan::info "Starting the server, 4 queue workers, the event listener, the scheduler and the log."
  touch "$LOG_PATH"
  trap 'dev::stop; exit 0' INT TERM

  dev::start server   35 ./artisan serve
  dev::start queue    36 ./artisan queue:work --workers=4
  dev::start events   33 ./artisan event:listen
  dev::start schedule 32 ./artisan schedule:work
  dev::start log      90 tail -n 0 -F "$LOG_PATH"   # Laravel Pail is tail -F

  # Like concurrently --kill-others: when any of them stops, stop the rest.
  wait -n -p pid || code=$?
  printf '\n  [%s] exited with code %s. Stopping the others.\n' "${DEV_PROCESSES[${pid:-}]:-?}" "${code:-0}"
  dev::stop
  return "${code:-1}"
}
