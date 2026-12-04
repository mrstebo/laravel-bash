# shellcheck shell=bash
# Boots the framework: strict mode, .env, the framework, the app and its routes.

if (( BASH_VERSINFO[0] < 5 )); then
  echo "Laravel Bash requires Bash 5 (you have $BASH_VERSION). Use ./sail." >&2
  exit 1
fi

set -Eeuo pipefail
shopt -s globstar nullglob extglob

BASE_PATH=${BASE_PATH:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
cd "$BASE_PATH"

# shellcheck source=framework/env.sh
source framework/env.sh
env::load .env

for __file in framework/*.sh app/**/*.sh database/seeders/*.sh routes/web.sh routes/console.sh; do
  # shellcheck disable=SC1090
  source "$__file"
done
unset __file
