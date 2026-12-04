#!/usr/bin/env bats
load test_helper

slow_a() { sleep 1; echo a; }
slow_b() { sleep 1; echo b; }
slow_c() { sleep 1; echo c; }
broken() { return 3; }

@test "three one-second tasks take about a second, and keep their order" {
  local -a results
  started=$SECONDS
  mapfile -d '' -t results < <(Concurrency::run slow_a slow_b slow_c)
  (( SECONDS - started < 2 ))
  [[ ${results[*]} == $'a\n b\n c\n' ]]
}

@test "a failing task fails the whole run" {
  run Concurrency::run slow_a broken
  [[ $status -ne 0 ]]
}
