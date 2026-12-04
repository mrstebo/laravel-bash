#!/usr/bin/env bash
# Laravel Bash Sail: a thin wrapper around docker compose.
# This is the only file that has to run on the Bash 3.2 that ships with macOS,
# so it avoids anything newer (no associative arrays, no ${var,,}, no mapfile).

set -euo pipefail
cd "$(dirname "$0")"

if [ ! -f .env ]; then
  echo "No .env file found. Run: cp .env.example .env" >&2
  exit 1
fi

# Pass DB_CONNECTION through when it is set on the host, so you can try another driver for one command.
env_args=()
if [ -n "${DB_CONNECTION:-}" ]; then
  env_args=(-e "DB_CONNECTION=$DB_CONNECTION")
fi

# docker compose exec needs -T when stdin is not a terminal (in CI, or when piping into ./sail).
tty_args=()
if [ ! -t 0 ]; then
  tty_args=(-T)
fi

case "${1:-}" in
  ""|help|--help)
    echo "Usage: ./sail <up|down|build|ps|logs|artisan|art|test|shell|psql|sqlite|...>"
    ;;
  up|down|build|ps|logs|restart|stop|start|pull)
    docker compose "$@"
    ;;
  artisan|art)
    shift
    docker compose exec ${tty_args[@]+"${tty_args[@]}"} ${env_args[@]+"${env_args[@]}"} app ./artisan "$@"
    ;;
  test)
    shift
    docker compose exec ${tty_args[@]+"${tty_args[@]}"} app ./artisan test "$@"
    ;;
  shell|bash)
    docker compose exec ${env_args[@]+"${env_args[@]}"} app bash
    ;;
  psql)
    # shellcheck disable=SC1091
    . ./.env
    docker compose exec ${tty_args[@]+"${tty_args[@]}"} pgsql psql -U "${DB_USERNAME:-sail}" "${DB_DATABASE:-laravel}"
    ;;
  sqlite)
    docker compose exec ${tty_args[@]+"${tty_args[@]}"} app sqlite3 database/database.sqlite
    ;;
  *)
    docker compose exec ${tty_args[@]+"${tty_args[@]}"} ${env_args[@]+"${env_args[@]}"} app "$@"
    ;;
esac
