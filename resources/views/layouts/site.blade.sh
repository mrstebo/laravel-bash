# shellcheck shell=bash disable=SC2154
# The marketing layout, after laravel.com: a sticky bar, the page, and a big footer.
# The home page and /examples use it, with LAYOUT=site view …

cat <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>$(e "${title:-Laravel Bash}")</title>
$(seo::head)
$(analytics::head)
  <style>
    :root {
      color-scheme: dark;
      --bg: #0a0a0f; --panel: #14141f; --raised: #1b1b29; --line: #2a2a3c;
      --text: #e8e8f0; --soft: #b4b4c8; --muted: #7a7a94;
      --pink: #ff00ff; --cyan: #00ffff; --yellow: #ffd319; --red: #ff2a6d; --green: #39ff88; --orange: #ff8c42; --purple: #b967ff;
      --mono: 'Geist Mono', ui-monospace, Menlo, Consolas, monospace;
      --sans: Geist, ui-sans-serif, system-ui, -apple-system, 'Segoe UI', sans-serif;
    }
    * { box-sizing: border-box; }
    body { margin: 0; background: var(--bg); color: var(--text); font: 17px/1.65 var(--sans); }
    a { color: var(--cyan); text-decoration: none; }
    code { font: .9em var(--mono); color: var(--pink); }

    .top { position: sticky; top: 0; z-index: 10; background: rgb(10 10 15 / .85); backdrop-filter: blur(10px); border-bottom: 1px solid var(--line); }
    .bar { display: flex; align-items: center; gap: 1rem; max-width: 76rem; margin: 0 auto; padding: .9rem 2rem; }
    .logo { font: 800 1.25rem var(--mono); color: var(--pink); text-shadow: 0 0 12px rgb(255 0 255 / .6); }
    .pill { font: 600 .7rem var(--mono); letter-spacing: .08em; text-transform: uppercase; color: var(--yellow); border: 1px solid currentcolor; border-radius: 999px; padding: .1rem .6rem; }
    .bar nav { display: flex; gap: 1.75rem; margin-left: auto; font-size: .95rem; }
    .bar nav a { color: var(--soft); }
    .bar nav a:hover, .bar nav a.here { color: var(--text); }

    .wrap { max-width: 76rem; margin: 0 auto; padding: 0 2rem; }
    section { padding: 6rem 0; }
    section + section { border-top: 1px solid var(--line); }
    .eyebrow { margin: 0 0 1rem; font: 600 .78rem var(--mono); letter-spacing: .16em; text-transform: uppercase; color: var(--cyan); }
    h1, h2, h3 { letter-spacing: -.02em; line-height: 1.12; }
    h2 { margin: 0 0 1rem; font-size: clamp(2rem, 4vw, 2.9rem); }
    h3 { margin: 0 0 .4rem; font-size: 1.15rem; }
    .lede { max-width: 42rem; color: var(--soft); font-size: 1.15rem; }

    .button { display: inline-flex; align-items: center; gap: .5rem; padding: .75rem 1.4rem; border-radius: 10px; font-weight: 600; border: 1px solid transparent; }
    .button.primary { color: var(--bg); background: var(--pink); box-shadow: 0 0 24px rgb(255 0 255 / .45); }
    .button.secondary { color: var(--text); border-color: var(--line); background: var(--panel); }
    .button:hover { filter: brightness(1.15); }

    .grid { display: grid; gap: 1.25rem; }
    .grid.three { grid-template-columns: repeat(3, 1fr); }
    .grid.two { grid-template-columns: repeat(2, 1fr); }
    .card { position: relative; display: block; background: var(--panel); border: 1px solid var(--line); border-radius: 14px; padding: 1.5rem; color: var(--text); transition: border-color .2s, transform .2s; }
    a.card:hover { border-color: var(--pink); transform: translateY(-2px); }
    .card p { margin: 0; color: var(--soft); font-size: .95rem; }
    .chips { display: flex; flex-wrap: wrap; gap: .35rem; margin-top: 1rem; }
    .chips span { font: .75rem var(--mono); color: var(--muted); border: 1px solid var(--line); border-radius: 6px; padding: .05rem .45rem; }

    .window { background: var(--panel); border: 1px solid var(--line); border-radius: 14px; overflow: hidden; box-shadow: 0 30px 80px rgb(255 0 255 / .12); }
    .window .dots { display: flex; gap: .4rem; padding: .8rem 1rem; border-bottom: 1px solid var(--line); }
    .window .dots i { width: .7rem; height: .7rem; border-radius: 50%; background: var(--line); }
    .window pre { margin: 0; padding: 1.25rem 1.5rem; overflow-x: auto; font: .88rem/1.7 var(--mono); color: var(--soft); }
    .window .c { color: var(--muted); font-style: italic; }
    .window .k { color: var(--pink); }
    .window .s { color: var(--yellow); }
    .window .f { color: var(--cyan); }

    footer.site { border-top: 1px solid var(--line); padding: 4rem 0 3rem; color: var(--muted); font-size: .9rem; }
    footer.site .cols { display: grid; grid-template-columns: 2fr 1fr 1fr 1fr; gap: 2rem; }
    footer.site h4 { margin: 0 0 .75rem; color: var(--text); font-size: .9rem; }
    footer.site ul { list-style: none; margin: 0; padding: 0; }
    footer.site li { margin: .3rem 0; }
    footer.site li a { color: var(--muted); }
    footer.site li a:hover { color: var(--text); }
    footer.site .small { margin-top: 3rem; padding-top: 1.5rem; border-top: 1px solid var(--line); font-size: .8rem; }

    @media (max-width: 900px) {
      .grid.three, .grid.two, footer.site .cols { grid-template-columns: 1fr; }
      .bar nav { gap: 1rem; }
      section { padding: 4rem 0; }
    }
  </style>
</head>
<body>
  <header class="top">
    <div class="bar">
      <a class="logo" href="/">\$ laravel-bash_</a>
      <span class="pill">Alpha</span>
      <nav>
        <a href="/docs">Docs</a>
        <a href="/examples"$( [[ $REQUEST_PATH == /examples ]] && printf ' class="here"' )>Examples</a>
        <a href="https://github.com/mrstebo/laravel-bash" target="_blank" rel="noopener">GitHub</a>
      </nav>
    </div>
  </header>

${slot}

  <footer class="site">
    <div class="wrap">
      <div class="cols">
        <div>
          <a class="logo" href="/">\$ laravel-bash_</a>
          <p>The shell framework for web artisans. Rendered by process $$, which has exited by now.</p>
        </div>
        <div>
          <h4>Docs</h4>
          <ul>
            <li><a href="/docs/installation">Installation</a></li>
            <li><a href="/docs/lifecycle">Request Lifecycle</a></li>
            <li><a href="/docs/binaries">The Binaries</a></li>
            <li><a href="/docs/releases">Release Notes</a></li>
          </ul>
        </div>
        <div>
          <h4>Examples</h4>
          <ul>
            <li><a href="/posts">Posts</a></li>
            <li><a href="/queues">Queues</a></li>
            <li><a href="/pulse">Pulse</a></li>
            <li><a href="/examples">All examples</a></li>
          </ul>
        </div>
        <div>
          <h4>Elsewhere</h4>
          <ul>
            <li><a href="https://github.com/mrstebo/laravel-bash" target="_blank" rel="noopener">GitHub</a></li>
            <li><a href="https://laravel.com" target="_blank" rel="noopener">Laravel</a></li>
            <li><a href="/llms.txt">llms.txt</a></li>
            <li><a href="/llms-full.txt">llms-full.txt</a></li>
          </ul>
        </div>
      </div>
      <p class="small">Laravel Bash Alpha on Bash ${BASH_VERSION%%(*}. Not affiliated with or endorsed by Laravel.</p>
    </div>
  </footer>
</body>
</html>
HTML
