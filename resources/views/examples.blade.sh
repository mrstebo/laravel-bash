# shellcheck shell=bash disable=SC2016
# (SC2016: '${#value}' is a label, meant to be shown as it is.)
# /examples: every demo in the app, and which programs it's made of.

# example <url> <title> <docs page> <description> <program>...
example() {
  local url=$1 name=$2 docs=$3 about=$4 chip
  shift 4
  printf '<div class="card example"><h3>%s</h3><p>%s</p><div class="chips">' "$name" "$about"
  for chip in "$@"; do printf '<span>%s</span>' "$(e "$chip")"; done
  printf '</div><div class="links"><a class="button primary" href="%s">Open</a><a href="/docs/%s">How it works &rarr;</a></div></div>\n' "$url" "$docs"
}

cat <<'HTML'
<style>
  .intro { padding: 5rem 0 3rem; }
  .intro h1 { margin: 0 0 1rem; font-size: clamp(2.4rem, 5vw, 3.6rem); letter-spacing: -.03em; line-height: 1.05; }
  .example { display: flex; flex-direction: column; }
  .example .chips { margin-bottom: 1.25rem; }
  .example .links { display: flex; align-items: center; gap: 1.25rem; margin-top: auto; font-size: .9rem; }
  .example .button { padding: .45rem 1rem; font-size: .9rem; }
  .group { margin: 3.5rem 0 1.25rem; font: 600 .78rem var(--mono); letter-spacing: .16em; text-transform: uppercase; color: var(--cyan); }
  .note { margin: 4rem 0 6rem; padding: 1.25rem 1.5rem; border: 1px solid rgb(255 0 255 / .4); background: rgb(255 0 255 / .06); border-radius: 14px; color: var(--soft); }
  .note b { color: var(--pink); font: 700 .75rem var(--mono); letter-spacing: .14em; text-transform: uppercase; display: block; margin-bottom: .3rem; }
</style>
<div class="wrap">
  <div class="intro">
    <p class="eyebrow">Examples</p>
    <h1>See what it can do.</h1>
    <p class="lede">Everything below runs in the app you're using now. Each page was rendered by a new process, which exited before your browser finished drawing it. The live pages stream over Server-Sent Events, so open them in two tabs and watch them both.</p>
  </div>
  <p class="group">The basics</p>
  <div class="grid three">
HTML

example /posts "Posts" eloquent \
  "A blog, with published posts sorted by votes and comment counts joined in. The query is a pipeline." \
  "$(DB::client)" awk sort join
example /posts/create "New post" validation \
  "A form with Laravel's validation rules, error messages and old input. Submit it empty to see them." \
  '[[ =~ ]]' '${#value}'
example /whoops "Error page" errors \
  "A route that fails on purpose. The exception handler is a trap, and the stack trace comes from caller." \
  'trap ERR' caller 'set -euo pipefail'

cat <<'HTML'
  </div>
  <p class="group">Processes and messages</p>
  <div class="grid three">
HTML

example /dashboard "Dashboard" concurrency \
  "Three slow queries at once. Each takes a second, and so does the page." \
  '&' wait mktemp
example /queues "Queues" queues \
  "Dispatch jobs and watch four workers race to claim them. Every seventh podcast fails, so you can retry it." \
  mv timeout pgrep
example /orders "Orders" events \
  "Ship an order: the event wakes a listener with a signal, and the broadcast reaches every open tab." \
  'kill -USR1' trap 'tail -F'
example /artisan "Artisan" artisan \
  "Run Artisan commands from the browser and see their output in every tab. The scheduler posts here every minute." \
  sed flock 'printf %(%s)T'
example /pulse "Pulse" pulse \
  "Every request, job, event and command, live, in one feed." \
  'tail -F' jq 'text/event-stream'

cat <<'HTML'
  </div>
  <p class="group">The docs</p>
  <div class="grid three">
HTML

example /docs/queues "Docs" binaries \
  "Twenty-six pages of Markdown, rendered on every request by an awk script." \
  awk
example "/docs/search?q=signal" "Search" binaries \
  "Full-text search over the docs, with matches highlighted." \
  'grep -c -i -F' 'grep --color'
example /docs/queues.md "View as Markdown" binaries \
  "The source of any docs page, served as it is." \
  cat

cat <<'HTML'
  </div>
  <div class="note"><b>Six tabs at most, locally</b>Each live page holds a connection open, and browsers allow six connections to one site over HTTP/1.1, which is what socat speaks. With six live tabs open, the seventh tab's requests wait for a free connection, so its buttons seem to do nothing. Close a tab and they go through. Behind a proxy that speaks HTTP/2, like the public demo's, every tab shares one connection and the limit goes away.</div>
</div>
HTML
