# shellcheck shell=bash
# .env loading.
#
# The obvious version is `set -a; source .env; set +a`, but that runs your .env as code
# and lets it override real environment variables. phpdotenv does neither, so neither do we.

env::load() {
  local file=$1 key value
  # In production there's often no .env, only real environment variables. The defaults still apply.
  [[ -f $file ]] || file=/dev/null
  while IFS= read -r line || [[ -n $line ]]; do
    [[ $line =~ ^[[:space:]]*([A-Z_][A-Z0-9_]*)=(.*)$ ]] || continue
    key=${BASH_REMATCH[1]} value=${BASH_REMATCH[2]}
    value=${value%%+([[:space:]])#*}   # strip trailing comments
    if [[ $value =~ ^\"(.*)\"$ || $value =~ ^\'(.*)\'$ ]]; then
      value=${BASH_REMATCH[1]}
    fi
    [[ -v $key ]] || export "$key=$value"   # real environment variables win
  done < "$file"

  : "${APP_NAME:=Laravel Bash}" "${APP_ENV:=production}" "${APP_DEBUG:=false}" "${APP_URL:=http://localhost:8000}" "${DB_CONNECTION:=sqlite}"
  export APP_NAME APP_ENV APP_DEBUG APP_URL DB_CONNECTION
}

config() {
  printf '%s' "${!1-${2-}}"
}
