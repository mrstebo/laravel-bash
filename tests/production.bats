#!/usr/bin/env bats
load test_helper

# POST with an optional extra header line, the way socat would hand it over.
post() {
  printf 'POST %s HTTP/1.1\r\nHost: localhost\r\n%s\r\n' "$1" "${2:+$2$'\r\n'}" | "$BASE_PATH/bootstrap/handle" 2> /dev/null
}

@test "/up answers 200 when the database does" {
  migrate_and_seed
  run http GET /up
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *"Application up"* ]]
}

@test "/up answers 500 when the database doesn't" {
  export DB_SQLITE_PATH=/nonexistent/database.sqlite
  run http GET /up
  [[ ${lines[0]} == $'HTTP/1.1 500 Internal Server Error\r' ]]
}

@test "throttle allows the limit, then answers 429 with Retry-After" {
  migrate_and_seed
  for _ in {1..10}; do
    run post /posts
    [[ ${lines[0]} != *429* ]]
  done
  run post /posts
  [[ ${lines[0]} == $'HTTP/1.1 429 Too Many Requests\r' ]]
  [[ $output == *$'retry-after: '* ]]
  [[ $output == *"x-ratelimit-remaining: 0"* ]]
}

@test "throttle counts each client behind a trusted proxy on its own" {
  migrate_and_seed
  export TRUSTED_PROXY_HEADER=X-Envoy-External-Address
  for _ in {1..10}; do post /posts 'X-Envoy-External-Address: 203.0.113.1' > /dev/null; done
  run post /posts 'X-Envoy-External-Address: 203.0.113.1'
  [[ ${lines[0]} == *429* ]]
  run post /posts 'X-Envoy-External-Address: 203.0.113.2'
  [[ ${lines[0]} != *429* ]]
}

@test "throttle ignores the header when no proxy is trusted" {
  migrate_and_seed
  for i in {1..10}; do post /posts "X-Envoy-External-Address: 203.0.113.$i" > /dev/null; done
  run post /posts 'X-Envoy-External-Address: 203.0.113.99'
  [[ ${lines[0]} == *429* ]]
}

@test "route:list shows middleware" {
  run router::list
  [[ $output == *"PostController::store"*"throttle:10,1"* ]]
}

@test "with APP_DEBUG off, the error page has no stack trace" {
  migrate_and_seed
  export APP_DEBUG=false
  run http GET /whoops
  [[ ${lines[0]} == $'HTTP/1.1 500 Internal Server Error\r' ]]
  [[ $output != *"Stack trace"* ]]
  [[ $output != *"nonexistent"* ]]
}

@test "a quiet event stream sends a ping" {
  export BROADCAST_HEARTBEAT=1
  run timeout 2.5 "$BASE_PATH/bootstrap/handle" < <(printf 'GET /broadcasting/orders HTTP/1.1\r\n\r\n') 2> /dev/null
  [[ $output == *": connected to orders"* ]]
  [[ $output == *": ping"* ]]
}

@test "demo:reset starts the database again and clears failed jobs" {
  migrate_and_seed
  local seeded
  seeded=$(DB::statement 'SELECT COUNT(*) FROM posts')
  DB::insert posts title=Extra body=Extra status=published votes=0
  touch "$QUEUE_PATH/failed/1.exit-1.job"
  run "$BASE_PATH/artisan" demo:reset
  [[ $status -eq 0 ]]
  [[ $(DB::statement 'SELECT COUNT(*) FROM posts') == "$seeded" ]]
  [[ ! -e $QUEUE_PATH/failed/1.exit-1.job ]]
  [[ ! -e $DB_SQLITE_PATH.fresh ]]
}

@test "dev prepares a missing database before it starts" {
  [[ ! -e $DB_SQLITE_PATH ]]
  run dev::prepare
  [[ $status -eq 0 ]]
  [[ $(DB::statement 'SELECT COUNT(*) FROM posts') -gt 0 ]]
  run dev::prepare
  [[ $output != *"Migrating"* ]]
}

@test "with no .env, the defaults still apply" {
  run env -i PATH="$PATH" BASE_PATH="$BASE_PATH" bash -c 'cd /tmp && source "$BASE_PATH/framework/env.sh" && env::load /nonexistent/.env && echo "$APP_ENV $APP_DEBUG $DB_CONNECTION"'
  [[ $output == "production false sqlite" ]]
}

@test "a stream stops, and stops tail, when the visitor goes" {
  export BROADCAST_HEARTBEAT=1
  # head reads up to ": connected" and exits, like a closed tab. The next ping fails, and the stream
  # ends. SIGPIPE is ignored, as it is under socat, so a write fails with EPIPE instead of killing us.
  run timeout 5 bash -c "trap '' PIPE; '$BASE_PATH/bootstrap/handle' < <(printf 'GET /broadcasting/quiet HTTP/1.1\r\n\r\n') 2> /dev/null | head -n 7"
  [[ $status -eq 0 ]]
  run pgrep -f "tail .*$BROADCAST_LOG"
  [[ $status -eq 1 ]]
  run grep ERROR "$LOG_PATH"
  [[ $status -ne 0 ]]
}

@test "a stream's tail stops when socat ends the request with SIGTERM" {
  "$BASE_PATH/bootstrap/handle" < <(printf 'GET /broadcasting/quiet HTTP/1.1\r\n\r\n'; sleep 10) > /dev/null 2>&1 3>&- &
  local pid=$!
  sleep 1
  run pgrep -f "tail .*$BROADCAST_LOG"
  [[ $status -eq 0 ]]
  kill -TERM "$pid"
  sleep 2
  run pgrep -f "tail .*$BROADCAST_LOG"
  [[ $status -eq 1 ]]
}

@test "a form with errors logs no exceptions" {
  migrate_and_seed
  run post /posts
  [[ ${lines[0]} == $'HTTP/1.1 422 Unprocessable Content\r' ]]
  run grep ERROR "$LOG_PATH"
  [[ $status -ne 0 ]]
}

@test "a visitor who leaves before the response is sent isn't an exception" {
  migrate_and_seed
  run timeout 5 bash -c "trap '' PIPE; '$BASE_PATH/bootstrap/handle' < <(printf 'GET /posts HTTP/1.1\r\n\r\n') 2> /dev/null | head -c 1"
  run grep ERROR "$LOG_PATH"
  [[ $status -ne 0 ]]
}
