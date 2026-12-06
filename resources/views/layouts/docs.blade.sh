# shellcheck shell=bash disable=SC2154
# The docs layout, after laravel.com/docs: a sidebar, the page, and "On this page".
# The controller's local variables (nav, page, eyebrow, title, body, toc, prev, next) are visible
# here, because Bash variables are dynamically scoped: a function sees its caller's locals.

docs::sidebar() {
  local line category name slug open='' last=''
  for line in "${nav[@]}"; do
    IFS=$'\t' read -r category name slug <<< "$line"
    if [[ $category != "$last" ]]; then
      [[ -n $last ]] && printf '</ul></details>\n'
      open=''
      # The current page's section starts open. On the search page, they all do.
      if [[ $category == "$eyebrow" || -z $page ]]; then open=' open'; fi
      printf '<details%s><summary>%s</summary><ul>\n' "$open" "$(e "$category")"
      last=$category
    fi
    if [[ $slug == "$page" ]]; then
      printf '<li><a class="active" href="/docs/%s" aria-current="page">%s</a></li>\n' "$slug" "$(e "$name")"
    else
      printf '<li><a href="/docs/%s">%s</a></li>\n' "$slug" "$(e "$name")"
    fi
  done
  printf '</ul></details>\n'
}

docs::pager() {
  local category name slug
  [[ -n $prev$next ]] || return 0
  printf '<nav class="pager">'
  if [[ -n $prev ]]; then
    IFS=$'\t' read -r category name slug <<< "$prev"
    printf '<a class="prev" href="/docs/%s"><span>← Previous</span>%s</a>' "$slug" "$(e "$name")"
  else
    printf '<span></span>'
  fi
  if [[ -n $next ]]; then
    IFS=$'\t' read -r category name slug <<< "$next"
    printf '<a class="next" href="/docs/%s"><span>Next →</span>%s</a>' "$slug" "$(e "$name")"
  fi
  printf '</nav>\n'
}

seo_title="$title - Laravel Bash"

cat <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>$(e "$seo_title")</title>
$(seo::head)
$(analytics::head)
$(if [[ -n ${page-} ]]; then printf '  <link rel="alternate" type="text/markdown" href="/docs/%s.md">\n' "$page"; fi)
  <style>
    :root {
      color-scheme: dark;
      --bg: #0a0a0f; --panel: #14141f; --raised: #1b1b29; --line: #2a2a3c;
      --text: #e8e8f0; --soft: #b4b4c8; --muted: #7a7a94;
      --pink: #ff00ff; --cyan: #00ffff; --yellow: #ffd319; --red: #ff2a6d;
      --mono: 'Geist Mono', ui-monospace, Menlo, Consolas, monospace;
      --sans: Geist, ui-sans-serif, system-ui, -apple-system, 'Segoe UI', sans-serif;
    }
    * { box-sizing: border-box; }
    html { scroll-padding-top: 8rem; }
    body { margin: 0; background: var(--bg); color: var(--text); font: 16px/1.7 var(--sans); }
    a { color: var(--cyan); text-decoration: none; }
    a:hover { text-decoration: underline; }

    .top { position: sticky; top: 0; z-index: 10; background: rgb(10 10 15 / .92); backdrop-filter: blur(8px); border-bottom: 1px solid var(--line); }
    .bar { display: flex; align-items: center; gap: 2rem; max-width: 92rem; margin: 0 auto; padding: .9rem 2rem; }
    .logo { font: 800 1.25rem var(--mono); color: var(--pink); text-shadow: 0 0 12px rgb(255 0 255 / .6); }
    .logo:hover { text-decoration: none; }
    .bar nav { display: flex; gap: 1.5rem; margin-left: auto; font-size: .95rem; }
    .bar nav a { color: var(--soft); }
    .bar nav a.here { color: var(--text); }
    .pill { font: 600 .7rem var(--mono); letter-spacing: .08em; text-transform: uppercase; color: var(--yellow); border: 1px solid currentcolor; border-radius: 999px; padding: .1rem .6rem; }

    .langbar { display: flex; align-items: center; gap: 1rem; max-width: 92rem; margin: 0 auto; padding: 0 2rem; border-top: 1px solid var(--line); }
    .langs { display: flex; gap: .25rem; }
    .langs a { display: block; padding: .55rem .9rem; color: var(--muted); font-size: .9rem; border-bottom: 2px solid transparent; }
    .langs a:hover { color: var(--soft); text-decoration: none; }
    .langs a.active { color: var(--text); border-bottom-color: var(--pink); }
    .version { position: relative; margin-left: .5rem; font: .8rem var(--mono); }
    .version summary { list-style: none; cursor: pointer; color: var(--soft); border: 1px solid var(--line); border-radius: 6px; padding: .15rem .6rem; }
    .version summary::after { content: ' ▾'; color: var(--muted); }
    .version div { position: absolute; top: 2rem; left: 0; min-width: 12rem; background: var(--panel); border: 1px solid var(--line); border-radius: 8px; padding: .4rem; }
    .version div a, .version div span { display: block; padding: .3rem .6rem; border-radius: 4px; color: var(--soft); }
    .version div span { color: var(--muted); }

    .docs { display: grid; grid-template-columns: 17rem minmax(0, 1fr) 15rem; gap: 3rem; max-width: 92rem; margin: 0 auto; padding: 0 2rem; }
    .sidebar, .toc { position: sticky; top: 7.5rem; align-self: start; max-height: calc(100vh - 8rem); overflow-y: auto; padding: 2rem 0; }

    .search { position: relative; margin-bottom: 1.5rem; }
    .search input { width: 100%; font: inherit; font-size: .9rem; color: var(--text); background: var(--panel); border: 1px solid var(--line); border-radius: 8px; padding: .5rem 3rem .5rem .8rem; }
    .search input:focus { outline: none; border-color: var(--cyan); box-shadow: 0 0 0 3px rgb(0 255 255 / .15); }
    .search kbd { position: absolute; right: .6rem; top: .55rem; font: .7rem var(--mono); color: var(--muted); border: 1px solid var(--line); border-radius: 4px; padding: 0 .35rem; }

    .sidebar details { margin-bottom: .4rem; }
    .sidebar summary { cursor: pointer; list-style: none; font-weight: 600; font-size: .95rem; padding: .3rem 0; color: var(--text); }
    .sidebar summary::before { content: '▸'; display: inline-block; width: 1.1rem; color: var(--muted); }
    .sidebar details[open] summary::before { content: '▾'; }
    .sidebar ul { list-style: none; margin: .1rem 0 .6rem .45rem; padding: 0; border-left: 1px solid var(--line); }
    .sidebar li a { display: block; margin-left: -1px; padding: .2rem 0 .2rem 1rem; font-size: .9rem; color: var(--soft); border-left: 1px solid transparent; }
    .sidebar li a:hover { color: var(--text); border-left-color: var(--muted); text-decoration: none; }
    .sidebar li a.active { color: var(--pink); border-left: 2px solid var(--pink); font-weight: 500; }

    .content { padding: 2.5rem 0 4rem; min-width: 0; }
    .eyebrow { margin: 0; font: 600 .75rem var(--mono); letter-spacing: .14em; text-transform: uppercase; color: var(--cyan); }
    .content h1 { margin: .4rem 0 1.5rem; font-size: 2.6rem; line-height: 1.15; letter-spacing: -.02em; }
    .content h2 { margin: 3rem 0 1rem; padding-top: 1.5rem; border-top: 1px solid var(--line); font-size: 1.6rem; line-height: 1.3; }
    .content h1 + h2 { margin-top: 0; padding-top: 0; border-top: 0; }
    .content h3 { margin: 2rem 0 .75rem; font-size: 1.2rem; }
    .content h2 a.anchor, .content h3 a.anchor { color: inherit; }
    .content h2 a.anchor:hover::after, .content h3 a.anchor:hover::after { content: ' #'; color: var(--pink); }
    .content p, .content li { color: var(--soft); }
    .content strong { color: var(--text); }
    .content :not(pre) > code { font: .88em var(--mono); color: var(--pink); background: var(--panel); border: 1px solid var(--line); border-radius: 4px; padding: .05em .3em; }
    .content a code { color: var(--cyan); }

    .code { position: relative; margin: 1.25rem 0; background: var(--panel); border: 1px solid var(--line); border-radius: 10px; overflow: hidden; }
    .code[data-lang]::before { content: attr(data-lang); position: absolute; top: .45rem; right: .8rem; font: .7rem var(--mono); color: var(--muted); text-transform: uppercase; letter-spacing: .1em; }
    .code pre { margin: 0; padding: 1rem 1rem 1rem 0; overflow-x: auto; font: .85rem/1.65 var(--mono); counter-reset: line; }
    .code .line::before { counter-increment: line; content: counter(line); display: inline-block; width: 3rem; padding-right: 1rem; text-align: right; color: #45455c; user-select: none; }
    .code .c { color: var(--muted); font-style: italic; }

    .callout { margin: 1.5rem 0; padding: .9rem 1.1rem; border-radius: 10px; background: rgb(0 255 255 / .05); border: 1px solid rgb(0 255 255 / .35); }
    .callout p { margin: 0; }
    .callout .callout-title { font: 700 .72rem var(--mono); letter-spacing: .14em; text-transform: uppercase; color: var(--cyan); margin-bottom: .3rem; }
    .callout.warning { background: rgb(255 0 255 / .06); border-color: rgb(255 0 255 / .4); }
    .callout.warning .callout-title { color: var(--pink); }

    .table { overflow-x: auto; margin: 1.25rem 0; border: 1px solid var(--line); border-radius: 10px; }
    table { width: 100%; border-collapse: collapse; font-size: .92rem; }
    th, td { text-align: left; padding: .55rem .8rem; border-bottom: 1px solid var(--line); vertical-align: top; }
    th { color: var(--text); background: var(--panel); }
    tr:last-child td { border-bottom: 0; }
    td { color: var(--soft); }

    .pager { display: grid; grid-template-columns: 1fr 1fr; gap: 1rem; margin-top: 4rem; }
    .pager a { display: block; padding: 1rem 1.25rem; border: 1px solid var(--line); border-radius: 10px; color: var(--text); font-weight: 600; }
    .pager a:hover { border-color: var(--pink); text-decoration: none; }
    .pager a span { display: block; font: .75rem var(--mono); color: var(--muted); font-weight: 400; }
    .pager .next { text-align: right; grid-column: 2; }

    .toc p { margin: 0 0 .75rem; font: 600 .72rem var(--mono); letter-spacing: .14em; text-transform: uppercase; color: var(--muted); }
    .toc ul { list-style: none; margin: 0 0 1.5rem; padding: 0; border-left: 1px solid var(--line); }
    .toc li a { display: block; margin-left: -1px; padding: .2rem 0 .2rem .9rem; font-size: .85rem; line-height: 1.45; color: var(--muted); border-left: 1px solid transparent; }
    .toc li.h3 a { padding-left: 1.8rem; }
    .toc li a:hover { color: var(--text); text-decoration: none; }
    .toc li a.active { color: var(--cyan); border-left-color: var(--cyan); }
    .toc .links a { display: block; font-size: .85rem; color: var(--soft); margin-bottom: .4rem; }

    .result { margin: 2rem 0; }
    .result h3 { margin: .2rem 0 .5rem; }
    .result pre { margin: .3rem 0; padding: .5rem .8rem; white-space: pre-wrap; background: var(--panel); border: 1px solid var(--line); border-radius: 8px; font: .8rem/1.5 var(--mono); color: var(--soft); }
    mark { background: rgb(255 0 255 / .3); color: var(--text); border-radius: 2px; }
    .muted { color: var(--muted); font-weight: 400; font-size: .85rem; }

    footer { max-width: 92rem; margin: 0 auto; padding: 2rem; border-top: 1px solid var(--line); color: var(--muted); font-size: .85rem; }

    @media (max-width: 1100px) { .docs { grid-template-columns: 15rem minmax(0, 1fr); } .toc { display: none; } }
    @media (max-width: 760px) { .docs { grid-template-columns: 1fr; } .sidebar { position: static; max-height: none; padding-bottom: 0; } .bar nav { display: none; } }
  </style>
</head>
<body>
  <header class="top">
    <div class="bar">
      <a class="logo" href="/">\$ laravel-bash_</a>
      <span class="pill">Alpha</span>
      <nav>
        <a class="here" href="/docs">Docs</a>
        <a href="/examples">Examples</a>
        <a href="https://github.com/mrstebo/laravel-bash" target="_blank" rel="noopener">GitHub</a>
      </nav>
    </div>
    <div class="langbar">
      <nav class="langs" aria-label="Language">
        <a href="https://laravel.com/php/docs" target="_blank" rel="noopener">PHP</a>
        <a href="https://laravel.com/rust/docs" target="_blank" rel="noopener">Rust</a>
        <a href="https://laravel.com/go/docs" target="_blank" rel="noopener">Go</a>
        <a class="active" href="/docs" aria-current="true">Bash</a>
      </nav>
      <details class="version">
        <summary>Alpha</summary>
        <div><a href="/docs/releases">Alpha</a><span>Beta: when quoting is solved</span></div>
      </details>
    </div>
  </header>

  <div class="docs">
    <aside class="sidebar">
      <form class="search" action="/docs/search" role="search">
        <input type="search" name="q" value="$(e "${q-}")" placeholder="Search the docs" aria-label="Search the docs">
        <kbd>/</kbd>
      </form>
      <nav aria-label="Documentation">
$(docs::sidebar)
      </nav>
    </aside>

    <main class="content">
      <p class="eyebrow">$(e "$eyebrow")</p>
${body}
$(docs::pager)
    </main>

    <aside class="toc">
HTML

if [[ -n $toc ]]; then
  printf '      <p>On this page</p>\n      <ul>\n%s\n      </ul>\n' "$toc"
fi
if [[ -n $page ]]; then
  cat <<HTML
      <div class="links">
        <a href="/docs/$page.md">View as Markdown</a>
        <a href="https://github.com/mrstebo/laravel-bash/edit/main/docs/$page.md" target="_blank" rel="noopener">Edit this page on GitHub</a>
      </div>
HTML
fi

cat <<'HTML'
    </aside>
  </div>

  <footer>Laravel Bash is not affiliated with or endorsed by Laravel. Every page here was rendered by awk, in a process socat started for this request. <a href="/llms.txt">llms.txt</a> · <a href="/llms-full.txt">llms-full.txt</a></footer>

  <script>
    // Press / to search, as on laravel.com.
    const search = document.querySelector('.search input');
    addEventListener('keydown', (e) => {
      if (e.key === '/' && document.activeElement !== search) { e.preventDefault(); search.focus(); }
    });
    // Highlight the heading you're reading in "On this page".
    const links = [...document.querySelectorAll('.toc li a')];
    const headings = links.map((a) => document.getElementById(a.hash.slice(1))).filter(Boolean);
    const spy = () => {
      let current = headings[0];
      for (const h of headings) if (h.getBoundingClientRect().top < 160) current = h;
      links.forEach((a) => a.classList.toggle('active', current && a.hash === '#' + current.id));
    };
    addEventListener('scroll', spy, { passive: true });
    spy();
  </script>
</body>
</html>
HTML
