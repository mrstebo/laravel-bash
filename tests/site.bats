#!/usr/bin/env bats
load test_helper

@test "the home page uses the site layout and counts its numbers live" {
  run http GET /
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *"The shell framework for <em>web artisans</em>"* ]]
  [[ $output == *'<span class="pill">Alpha</span>'* ]]
  [[ $output == *"<b>0</b><span>lines of PHP</span>"* ]]
  [[ $output == *"<b>${#ROUTE_URIS[@]}</b><span>routes</span>"* ]]
}

@test "the examples page links to every example" {
  run http GET /examples
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  for url in /posts /posts/create /whoops /dashboard /queues /orders /artisan /pulse /docs/queues; do
    [[ $output == *"href=\"$url\""* ]]
  done
}

@test "artisan --version says Alpha" {
  run "$BASE_PATH/artisan" --version
  [[ $output == "Laravel Bash Alpha" ]]
}
