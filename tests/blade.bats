#!/usr/bin/env bats
load test_helper

@test "e escapes HTML" {
  run e "<a href=\"x\">Tom & Jerry's</a>"
  [[ $output == '&lt;a href=&quot;x&quot;&gt;Tom &amp; Jerry&#39;s&lt;/a&gt;' ]]
}

@test "an unquoted & in a replacement means the match, since Bash 5.2" {
  s='<'
  [[ ${s//</&lt;} == '<lt;' ]]
  [[ ${s//</"&lt;"} == '&lt;' ]]
}

@test "views get one-row results as associative arrays" {
  migrate_and_seed
  run view posts.show post="$(Post::find 1)" comments=""
  [[ $output == *"<h1>Introducing Laravel Bash</h1>"* ]]
}
