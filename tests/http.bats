#!/usr/bin/env bats
load test_helper

@test "a request is just stdin: GET /posts/1 is 200" {
  migrate_and_seed
  run http GET /posts/1
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *"Introducing Laravel Bash"* ]]
}

@test "an unknown route is 404" {
  run http GET /nope
  [[ ${lines[0]} == $'HTTP/1.1 404 Not Found\r' ]]
}

@test "the wrong method is 405" {
  run http DELETE /posts
  [[ ${lines[0]} == $'HTTP/1.1 405 Method Not Allowed\r' ]]
}

@test "a missing model is 404" {
  migrate_and_seed
  run http GET /posts/999
  [[ ${lines[0]} == $'HTTP/1.1 404 Not Found\r' ]]
}

@test "a failing command is a 500 with a stack trace" {
  migrate_and_seed
  run http GET /whoops
  [[ ${lines[0]} == $'HTTP/1.1 500 Internal Server Error\r' ]]
  [[ $output == *"whoops routes/web.sh"* ]]
}

@test "form posts are validated, then redirect" {
  migrate_and_seed
  body='title=Hi&body=short&status=published'
  run bash -c "printf 'POST /posts HTTP/1.1\r\nContent-Type: application/x-www-form-urlencoded\r\nContent-Length: ${#body}\r\n\r\n%s' '$body' | '$BASE_PATH/bootstrap/handle' 2> /dev/null"
  [[ ${lines[0]} == $'HTTP/1.1 422 Unprocessable Content\r' ]]
  [[ $output == *"The title field must be at least 3 characters."* ]]

  body='title=Hello+world&body=A+body+that+is+long+enough.&status=draft'
  run bash -c "printf 'POST /posts HTTP/1.1\r\nContent-Type: application/x-www-form-urlencoded\r\nContent-Length: ${#body}\r\n\r\n%s' '$body' | '$BASE_PATH/bootstrap/handle' 2> /dev/null"
  [[ ${lines[0]} == $'HTTP/1.1 302 Found\r' ]]
  [[ $output == *$'location: /posts/9\r'* ]]
}

@test "HEAD answers like GET, without the body" {
  migrate_and_seed
  run http HEAD /up
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *$'content-length: 15\r'* ]]
  [[ $output != *"Application up"* ]]
}
