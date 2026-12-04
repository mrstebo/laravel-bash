# shellcheck shell=bash

# Each of these pretends to be slow, like a real API call would be.
count_posts()    { sleep 1; Post::count; }
count_comments() { sleep 1; Comment::count; }
fetch_weather()  { sleep 1; echo "Drizzle, 7°C"; }

DashboardController::index() {
  local started=$EPOCHREALTIME
  local -a results
  mapfile -d '' -t results < <(
    Concurrency::run count_posts count_comments fetch_weather
  )
  local took=$(( (${EPOCHREALTIME/./} - ${started/./}) / 1000 ))
  view dashboard posts="${results[0]}" comments="${results[1]}" weather="${results[2]}" took="$took" title="Dashboard"
}
