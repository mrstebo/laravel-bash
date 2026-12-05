#!/usr/bin/env bats
load test_helper

post() {
  printf 'POST %s HTTP/1.1\r\nHost: localhost\r\n\r\n' "$1" | "$BASE_PATH/bootstrap/handle" 2> /dev/null
}

@test "dispatching a job broadcasts it on the queue channel" {
  run post /queues/podcast
  [[ ${lines[0]} == $'HTTP/1.1 204 No Content\r' ]]
  [[ $(cut -f 1,2 "$BROADCAST_LOG") == *$'queue\tJobQueued'* ]]
  [[ $(ls "$QUEUE_PATH/pending") == *.job ]]
}

@test "every request is broadcast for Pulse" {
  http GET /pulse > /dev/null
  grep -q $'^requests\tRequestHandled\t{"method":"GET","path":"/pulse","status":"200"' "$BROADCAST_LOG"
}

@test "the artisan playground runs a listed command and broadcasts its output" {
  run post /artisan/inspire
  [[ ${lines[0]} == $'HTTP/1.1 204 No Content\r' ]]
  line=$(grep $'^artisan\tCommandFinished' "$BROADCAST_LOG" | cut -f 3)
  [[ $(jq -r .command <<< "$line") == inspire ]]
  [[ $(jq -r .output <<< "$line") == *"“"* ]]
}

@test "the artisan playground refuses anything else" {
  run post /artisan/migrate:fresh
  [[ ${lines[0]} == $'HTTP/1.1 404 Not Found\r' ]]
  run grep -q CommandFinished "$BROADCAST_LOG"
  (( status != 0 ))
}
