#!/usr/bin/env bats
load test_helper

@test "DatabaseSeeder calls the other seeders, in order" {
  artisan::migrate > /dev/null
  run artisan::db_seed
  (( status == 0 ))
  plain=$(artisan::plain <<< "$output" | grep -o '^  [A-Za-z]*Seeder .* [A-Z]*$' | awk '{print $1, $NF}' | paste -sd ' ')
  [[ $plain == "PostSeeder RUNNING PostSeeder DONE CommentSeeder RUNNING CommentSeeder DONE" ]]
  [[ $(Post::count) == 8 && $(Comment::count) == 10 ]]
}

@test "db:seed --class runs just one seeder" {
  artisan::migrate > /dev/null
  run artisan::db_seed --class=PostSeeder
  (( status == 0 ))
  [[ $(Post::count) == 8 && $(Comment::count) == 0 ]]
}

@test "a seeder that doesn't exist is an error" {
  run artisan::db_seed --class=NopeSeeder
  (( status == 1 ))
  [[ $output == *"Seeder [NopeSeeder] not found"* ]]
}
