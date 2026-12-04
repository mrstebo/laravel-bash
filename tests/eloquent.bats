#!/usr/bin/env bats
load test_helper

@test "where, orderBy and take" {
  migrate_and_seed
  run bash -c 'source "$BASE_PATH/bootstrap/app.sh"; Post::all | where status = published | orderBy votes desc | take 3 | pluck title'
  [[ $output == $'Queues with mv\nIntroducing Laravel Bash\nEloquent is a pipeline' ]]
}

@test "withCount joins comment counts onto posts" {
  migrate_and_seed
  run bash -c 'source "$BASE_PATH/bootstrap/app.sh"; Post::all | withCount comments | orderBy id | pluck comments_count | paste -sd " "'
  [[ $output == "3 0 2 3 1 0 1 0" ]]
}

@test "find returns one row, or fails" {
  migrate_and_seed
  run Post::find 2
  [[ ${#lines[@]} -eq 2 ]]
  run Post::find 999
  [[ $status -eq 1 ]]
}

@test "quotes are escaped, and tabs and newlines become spaces" {
  migrate_and_seed
  id=$(Post::create title="O'Brien's	post" body=$'line one\nline two' status=draft)
  declare -A post
  record post < <(Post::find "$id")
  [[ ${post[title]} == "O'Brien's post" ]]
  [[ ${post[body]} == "line one line two" ]]
}

@test "empty fields survive splitting (the 0x1F trick)" {
  local -a f
  fields f $'a\t\tc'
  [[ ${#f[@]} -eq 3 && -z ${f[1]} && ${f[2]} == c ]]
}

@test "take stops the query early: upstream gets SIGPIPE" {
  run bash -c 'seq 1 1000000 | head -n 3 > /dev/null; echo "${PIPESTATUS[0]}"'
  [[ $output == 141 ]]   # 128 + 13 (SIGPIPE)
}

@test "only keeps the columns you ask for, in that order" {
  migrate_and_seed
  run bash -c 'source "$BASE_PATH/bootstrap/app.sh"; Post::find 1 | only votes id'
  [[ $output == $'votes\tid\n342\t1' ]]
}
