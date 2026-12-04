# shellcheck shell=bash
# Logging. The timestamp comes from printf's %(...)T, a builtin, so logging never forks `date`.

Log::write() {
  local level=$1; shift
  printf '[%(%F %T)T] %s.%s: %s\n' -1 "$APP_ENV" "$level" "$*" >> storage/logs/laravel.log
}

Log::debug()   { Log::write DEBUG "$@"; }
Log::info()    { Log::write INFO "$@"; }
Log::warning() { Log::write WARNING "$@"; }
Log::error()   { Log::write ERROR "$@"; }
