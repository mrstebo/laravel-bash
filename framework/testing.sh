# shellcheck shell=bash
# ./artisan test: shellcheck is our Larastan, and bats is our Pest.

artisan::test() {
  local -a scripts
  scripts=(artisan sail bootstrap/handle bootstrap/app.sh framework/*.sh app/**/*.sh routes/*.sh database/seeders/*.sh resources/**/*.sh tests/fixtures/*.sh)
  printf '\n   \e[30;46m INFO \e[0m Running shellcheck on %d files.\n\n' "${#scripts[@]}"
  shellcheck --external-sources "${scripts[@]}" || return
  printf '   \e[32mPASS\e[0m shellcheck\n\n'
  APP_ENV=testing bats "${@:-tests}"
}
