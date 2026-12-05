# shellcheck shell=bash
# Scheduled commands, run by ./artisan schedule:run (cron) or ./artisan schedule:work.

schedule inspire everyMinute
schedule queue:retry hourly

# The public demo starts again every hour. Set APP_DEMO=true to schedule it.
if [[ ${APP_DEMO:-false} == true ]]; then
  schedule demo:reset hourly
fi

# Commands can be defined here too, like Artisan::command in routes/console.php.
#
# demo:reset seeds a new database beside the old one, then renames it over the top. rename() is
# atomic, so a request opens either the old database or the new one, never a missing or half-seeded
# one. Requests already running keep the old file open until they finish.
artisan::demo_reset() {
  local database fresh
  if [[ $DB_CONNECTION == sqlite ]]; then
    database=$(DB::sqlite_path)
    fresh="$database.fresh"
    rm -f "$fresh"
    DB_SQLITE_PATH=$fresh ./artisan migrate --seed > /dev/null
    mv "$fresh" "$database"
  else
    artisan::migrate_fresh --seed > /dev/null
  fi
  rm -f "$QUEUE_PATH"/failed/*.job "$THROTTLE_PATH"/*
  : > "$BROADCAST_LOG"; : > "$EVENT_LOG"; : > "$LOG_PATH"   # tail -F notices, and carries on from the start
  artisan::info "The demo has been reset."
}
