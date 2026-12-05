# shellcheck shell=bash
# Every test gets its own SQLite database and queue folders, in bats's temporary directory.

setup() {
  export BASE_PATH
  BASE_PATH=$(cd "$BATS_TEST_DIRNAME/.." && pwd)
  export DB_CONNECTION=sqlite
  export DB_SQLITE_PATH="$BATS_TEST_TMPDIR/database.sqlite"
  export QUEUE_PATH="$BATS_TEST_TMPDIR/queue"
  export BROADCAST_LOG="$BATS_TEST_TMPDIR/broadcasts.log" EVENT_LOG="$BATS_TEST_TMPDIR/events.log"
  export LOG_PATH="$BATS_TEST_TMPDIR/laravel.log" THROTTLE_PATH="$BATS_TEST_TMPDIR/throttle"
  export APP_DEBUG=true APP_ENV=testing
  mkdir -p "$QUEUE_PATH"/{pending,processing,failed}

  # shellcheck source=bootstrap/app.sh
  source "$BASE_PATH/bootstrap/app.sh"
  # bootstrap/app.sh switched on set -u. bats needs set -e and its own ERR trap to notice a failing
  # assertion, so leave those alone.
  set +u
}

migrate_and_seed() {
  artisan::migrate --seed > /dev/null
}

# Send a raw HTTP request to the kernel, the same way socat would: on stdin.
http() {
  printf '%s %s HTTP/1.1\r\nHost: localhost\r\n\r\n' "$1" "$2" | "$BASE_PATH/bootstrap/handle" 2> /dev/null
}
