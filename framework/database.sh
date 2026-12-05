# shellcheck shell=bash
# The database layer. Both drivers print tab-separated text with a header row,
# which is the only thing the rest of Eloquent needs to agree on.

# The program the connection runs every query through: sqlite3 or psql.
DB::client() {
  case $DB_CONNECTION in
    pgsql) printf psql ;;
    *)     printf sqlite3 ;;
  esac
}

DB::sqlite_path() { printf '%s' "${DB_SQLITE_PATH:-database/database.sqlite}"; }

DB::cli() {
  local header=$1 sql=$2
  case $DB_CONNECTION in
    sqlite)
      local -a args=(-bail -separator $'\t' -cmd '.timeout 5000')
      [[ $header == 1 ]] && args+=(-header)
      sqlite3 "${args[@]}" "$(DB::sqlite_path)" "$sql"
      ;;
    pgsql)
      local -a args=(-X -q -v ON_ERROR_STOP=1 --no-align --field-separator=$'\t' --pset=footer=off
                     -h "$DB_HOST" -p "${DB_PORT:-5432}" -U "$DB_USERNAME" -d "$DB_DATABASE")
      [[ $header == 1 ]] || args+=(--tuples-only)
      PGPASSWORD=$DB_PASSWORD psql "${args[@]}" -c "$sql"
      ;;
    *)
      echo "Unsupported database driver [$DB_CONNECTION]." >&2
      return 1
      ;;
  esac
}

# Rows, with a header line.
DB::select() { DB::cli 1 "$1"; }

# No header: for statements and single values.
DB::statement() { DB::cli 0 "$1"; }

# 'O''Brien'. Tabs and newlines are our field and row separators, so they become spaces.
DB::quote() {
  local v=${1//$'\t'/ }
  v=${v//$'\r'/}
  v=${v//$'\n'/ }
  printf "'%s'" "${v//\'/\'\'}"
}

# DB::insert posts title="Hello" body="World"  -> prints the new id
DB::insert() {
  local table=$1 pair cols='' vals=''
  shift
  for pair in "$@"; do
    cols+="${cols:+, }${pair%%=*}"
    vals+="${vals:+, }$(DB::quote "${pair#*=}")"
  done
  DB::statement "INSERT INTO $table ($cols) VALUES ($vals) RETURNING id"
}

# The schema grammar: the few places where SQLite and Postgres disagree.
DB::grammar() {
  case $DB_CONNECTION in
    sqlite) sed -e 's/{{increments}}/INTEGER PRIMARY KEY AUTOINCREMENT/g' \
                -e 's/{{timestamp}}/TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP/g' ;;
    pgsql)  sed -e 's/{{increments}}/BIGSERIAL PRIMARY KEY/g' \
                -e 's/{{timestamp}}/TIMESTAMP(0) NOT NULL DEFAULT CURRENT_TIMESTAMP/g' ;;
  esac
}

DB::wipe() {
  case $DB_CONNECTION in
    sqlite) rm -f "$(DB::sqlite_path)" ;;
    pgsql)  DB::statement "SET client_min_messages TO WARNING; DROP SCHEMA public CASCADE; CREATE SCHEMA public;" > /dev/null ;;
  esac
}

artisan::migrate() {
  local file name ran=0 seed=0
  [[ ${1:-} == --seed ]] && seed=1
  DB::statement "CREATE TABLE IF NOT EXISTS migrations (id $(echo '{{increments}}' | DB::grammar), migration VARCHAR(255) NOT NULL)" > /dev/null
  printf '\n   \e[30;46m INFO \e[0m Running migrations on \e[1m%s\e[0m.\n\n' "$DB_CONNECTION"
  for file in database/migrations/*.sql; do
    name=$(basename "$file" .sql)
    [[ -n $(DB::statement "SELECT 1 FROM migrations WHERE migration = $(DB::quote "$name")") ]] && continue
    local started=$EPOCHREALTIME
    DB::statement "$(DB::grammar < "$file")" > /dev/null
    DB::statement "INSERT INTO migrations (migration) VALUES ($(DB::quote "$name"))" > /dev/null
    artisan::line "$name" "$(( (${EPOCHREALTIME/./} - ${started/./}) / 1000 ))ms DONE"
    ran=1
  done
  (( ran )) || printf '   Nothing to migrate.\n'
  echo
  (( seed )) && artisan::db_seed --class=DatabaseSeeder
  return 0
}

artisan::migrate_fresh() {
  printf '\n   Dropping all tables ... '
  DB::wipe
  printf 'DONE\n'
  artisan::migrate "$@"
}

# Seeders. Each one is a function called <Name>::run, in database/seeders/<Name>.sh, which
# bootstrap/app.sh has already sourced. DatabaseSeeder lists the others with call, in order:
#
#   DatabaseSeeder::run() {
#     call PostSeeder CommentSeeder
#   }
#
# Laravel resolves seeder classes from its service container. Bash has no classes and no container,
# but it does look functions up by name when they're called, so a name is all a seeder needs.
seeder::exists() {
  declare -F "$1::run" > /dev/null && return 0
  artisan::error "Seeder [$1] not found. It should be a $1::run function in database/seeders/$1.sh."
  return 1
}

call() {
  local seeder started
  for seeder in "$@"; do
    seeder::exists "$seeder" || return 1
    artisan::line "$seeder" "RUNNING"
    started=$EPOCHREALTIME
    "$seeder::run"
    artisan::line "$seeder" "$(( (${EPOCHREALTIME/./} - ${started/./}) / 1000 ))ms DONE"
  done
}

# ./artisan db:seed, or ./artisan db:seed --class=PostSeeder for just one.
artisan::db_seed() {
  local seeder=DatabaseSeeder
  [[ ${1:-} == --class=* ]] && seeder=${1#--class=}
  seeder::exists "$seeder" || return 1
  printf '   \e[30;46m INFO \e[0m Seeding database.\n\n'
  "$seeder::run"
  echo
}
