#!/usr/bin/env bats
load test_helper

@test "pages have no analytics without a PostHog key" {
  export POSTHOG_KEY=
  run http GET /
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output != *'posthog'* ]]
}

@test "pages load PostHog from the EU host when a key is set" {
  export POSTHOG_KEY=phc_test
  run http GET /
  [[ $output == *"posthog.init('phc_test'"* ]]
  [[ $output == *"api_host: 'https://eu.i.posthog.com'"* ]]
  [[ $output == *'disable_session_recording: true'* ]]

  run http GET /docs/queues
  [[ $output == *"posthog.init('phc_test'"* ]]
}

@test "a custom PostHog host is used" {
  export POSTHOG_KEY=phc_test POSTHOG_HOST=https://us.i.posthog.com/
  run http GET /
  [[ $output == *"api_host: 'https://us.i.posthog.com'"* ]]
}

@test "a PostHog key that could break out of the script is ignored" {
  export POSTHOG_KEY="x');alert(1);//"
  run http GET /
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output != *'posthog'* ]]
}
