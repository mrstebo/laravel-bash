# shellcheck shell=bash disable=SC2154
cat <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>$(e "${title:-$APP_NAME}")</title>
$(seo::head)
$(analytics::head)
  <style>
    :root { color-scheme: dark; --bg:#0a0a0f; --panel:#15101f; --line:#2a2140; --text:#ece8f5; --muted:#9a90b5; --pink:#ff00ff; --cyan:#00ffff; --red:#ff2a6d; --green:#39ff88; }
    * { box-sizing: border-box; }
    body { margin: 0; background: var(--bg); color: var(--text); font: 16px/1.6 ui-sans-serif, system-ui, sans-serif; }
    header { display: flex; gap: 1.5rem; align-items: center; padding: 1rem 2rem; border-bottom: 1px solid var(--line); background: var(--panel); }
    header .logo { font: 800 1.4rem ui-monospace, Menlo, monospace; color: var(--pink); text-decoration: none; text-shadow: 0 0 12px rgb(255 0 255 / .6); }
    nav a { color: var(--cyan); text-decoration: none; margin-right: 1rem; }
    main { max-width: 56rem; margin: 0 auto; padding: 2rem; }
    h1 { color: var(--pink); text-shadow: 0 0 12px rgb(255 0 255 / .4); }
    h2 { color: var(--cyan); }
    a { color: var(--cyan); }
    code, pre { font-family: ui-monospace, Menlo, monospace; }
    code { color: var(--pink); }
    pre { background: var(--panel); border: 1px solid var(--line); border-radius: 8px; padding: 1rem; overflow-x: auto; }
    .card { background: var(--panel); border: 1px solid var(--line); border-radius: 12px; padding: 1rem 1.25rem; margin: 1rem 0; }
    .muted { color: var(--muted); }
    .badge { display: inline-block; padding: 0 .5em; border: 1px solid currentcolor; border-radius: 999px; font-size: .8em; }
    .published { color: var(--green); } .draft { color: var(--muted); }
    table { width: 100%; border-collapse: collapse; }
    th, td { text-align: left; padding: .4rem .6rem; border-bottom: 1px solid var(--line); }
    th { color: var(--muted); }
    label { display: block; font-weight: 600; margin-top: 1rem; }
    input, textarea, select { width: 100%; font: inherit; color: var(--text); background: var(--bg); border: 1px solid var(--line); border-radius: 8px; padding: .5rem .75rem; }
    button { font: inherit; cursor: pointer; color: var(--bg); background: var(--cyan); border: 0; border-radius: 8px; padding: .5rem 1rem; margin-top: 1rem; }
    .error { color: var(--red); margin: .25rem 0 0; font-size: .9rem; }
    .stats { display: grid; grid-template-columns: repeat(3, 1fr); gap: 1rem; }
    .stat { font-size: 2rem; color: var(--cyan); }
    .actions { display: flex; flex-wrap: wrap; gap: .5rem; }
    .actions form { margin: 0; } .actions button { margin: 0; }
    button.ghost { color: var(--cyan); background: transparent; border: 1px solid var(--cyan); }
    .stats.four { grid-template-columns: repeat(4, 1fr); }
    .tip { border-left: 3px solid var(--pink); padding: .25rem 1rem; color: var(--muted); }
    .live td, .live th { font: 14px/1.5 ui-monospace, Menlo, monospace; }
    .live tr.fresh td { animation: fresh 1.2s ease-out; }
    @keyframes fresh { from { background: rgb(0 255 255 / .18); } to { background: transparent; } }
    .s-queued { color: var(--muted); } .s-running { color: #ffd319; } .s-done { color: var(--green); } .s-failed { color: var(--red); }
    td.chan { width: 7em; }
    .c-requests { color: var(--cyan); } .c-queue { color: #ffd319; } .c-events { color: var(--pink); } .c-artisan { color: var(--green); } .c-orders { color: #ff8c42; }
    pre.terminal { min-height: 12rem; max-height: 32rem; white-space: pre-wrap; }
    pre.terminal .cmd { color: var(--pink); } pre.terminal .meta { color: var(--muted); }
    .pill { font: 600 .7rem ui-monospace, Menlo, monospace; letter-spacing: .08em; text-transform: uppercase; color: #ffd319; border: 1px solid currentcolor; border-radius: 999px; padding: .1rem .6rem; margin-left: -.75rem; }
    nav .sep { color: var(--line); margin-right: 1rem; }
    footer { text-align: center; color: var(--muted); font-size: .85rem; padding: 2rem; }
  </style>
</head>
<body>
  <header>
    <a class="logo" href="/">\$ laravel-bash_</a>
    <span class="pill">Alpha</span>
    <nav>
      <a href="/examples">Examples</a>
      <span class="sep">/</span>
      <a href="/posts">Posts</a>
      <a href="/dashboard">Dashboard</a>
      <a href="/orders">Orders</a>
      <a href="/queues">Queues</a>
      <a href="/artisan">Artisan</a>
      <a href="/pulse">Pulse</a>
      <a href="/docs">Docs</a>
    </nav>
  </header>
  <main>
${slot}
  </main>
  <footer>Laravel Bash Alpha on Bash ${BASH_VERSION%%(*} &middot; ${DB_CONNECTION} &middot; PID $$ &middot; Not affiliated with Laravel.</footer>
</body>
</html>
HTML
