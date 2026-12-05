# shellcheck shell=bash
# Logging. The timestamp comes from printf's %(...)T, a builtin, so logging never forks `date`.

LOG_PATH=${LOG_PATH:-storage/logs/laravel.log}

Log::write() {
  local level=$1; shift
  printf '[%(%F %T)T] %s.%s: %s\n' -1 "$APP_ENV" "$level" "$*" >> "$LOG_PATH"
}

Log::debug()   { Log::write DEBUG "$@"; }
Log::info()    { Log::write INFO "$@"; }
Log::warning() { Log::write WARNING "$@"; }
Log::error()   { Log::write ERROR "$@"; }
