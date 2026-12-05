# shellcheck shell=bash
# Console output helpers, for artisan commands and anything that runs them.

artisan::info()  { printf '\n   \e[30;46m INFO \e[0m %s\n\n' "$*"; }
artisan::error() { printf '\n   \e[37;41m ERROR \e[0m %s\n\n' "$*" >&2; }

# "  Label ........................ value"
artisan::line() {
  local dots
  printf -v dots '%*s' $(( 64 - ${#1} - ${#2} )) ''
  printf '  %s \e[90m%s\e[0m %s\n' "$1" "${dots// /.}" "$2"
}

# Strip the colours, for output that's going to a browser.
artisan::plain() {
  sed 's/\x1b\[[0-9;]*m//g'
}
