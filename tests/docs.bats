#!/usr/bin/env bats
load test_helper

markdown() {
  awk "$@" -f "$BASE_PATH/framework/markdown.awk"
}

@test "markdown: headings get anchors, and inline code is escaped" {
  run markdown <<< $'## Running `a <b>` & more\n\nSome **bold** and *em* and [a link](/docs/x).'
  [[ ${lines[0]} == '<h2 id="running-ab-more"><a class="anchor" href="#running-ab-more">Running <code>a &lt;b&gt;</code> &amp; more</a></h2>' ]]
  [[ ${lines[1]} == '<p>Some <strong>bold</strong> and <em>em</em> and <a href="/docs/x">a link</a>.</p>' ]]
}

@test "markdown: nothing inside backticks is treated as markdown" {
  run markdown <<< 'Run `**not bold** [not](a link)`.'
  [[ $output == '<p>Run <code>**not bold** [not](a link)</code>.</p>' ]]
}

@test "markdown: code blocks are escaped, one span per line" {
  run markdown <<< $'```bash\necho "<hi>"   # say hi\n```'
  [[ ${lines[0]} == '<div class="code" data-lang="bash"><pre><code><span class="line">echo &quot;&lt;hi&gt;&quot;   <span class="c"># say hi</span></span>' ]]
  [[ ${lines[1]} == '</code></pre></div>' ]]
}

@test "markdown: tables, with escaped pipes in cells" {
  run markdown <<< $'| A | B |\n|---|---|\n| `x \\| y` | z |'
  [[ $output == *'<th>A</th><th>B</th>'* ]]
  [[ $output == *'<td><code>x | y</code></td><td>z</td>'* ]]
}

@test "markdown: callouts" {
  run markdown <<< $'> [!WARNING]\n> Mind the `mv`.'
  [[ $output == '<div class="callout warning"><p class="callout-title">warning</p><p>Mind the <code>mv</code>.</p></div>' ]]
}

@test "markdown: the table of contents has the h2s and h3s" {
  run markdown -v toc=1 <<< $'# Title\n## One\n```\n## not a heading\n```\n### Two'
  [[ ${#lines[@]} == 2 ]]
  [[ ${lines[0]} == '<li class="h2"><a href="#one">One</a></li>' ]]
  [[ ${lines[1]} == '<li class="h3"><a href="#two">Two</a></li>' ]]
}

@test "every page in the sidebar exists, and renders" {
  while IFS=$'\t' read -r _ _ slug; do
    run http GET "/docs/$slug"
    [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]] || { echo "/docs/$slug: ${lines[0]}"; return 1; }
  done < <(docs::nav)
}

@test "a page knows its section, and the pages either side" {
  run http GET /docs/queues
  [[ $output == *'<p class="eyebrow">Digging Deeper</p>'* ]]
  [[ $output == *'href="/docs/events"><span>← Previous</span>Events</a>'* ]]
  [[ $output == *'href="/docs/scheduling"><span>Next →</span>Task Scheduling</a>'* ]]
}

@test "a page's markdown is served as text" {
  run http GET /docs/queues.md
  [[ $output == *$'content-type: text/markdown; charset=utf-8\r'* ]]
  [[ $output == *'# Queues'* ]]
}

@test "unknown pages and paths outside docs/ are 404" {
  run http GET /docs/nope
  [[ ${lines[0]} == $'HTTP/1.1 404 Not Found\r' ]]
  run http GET '/docs/..%2F.env.md'
  [[ ${lines[0]} == $'HTTP/1.1 404 Not Found\r' ]]
}

@test "search finds pages with grep, and marks the matches" {
  run http GET '/docs/search?q=SIGPIPE'
  [[ $output == *'href="/docs/eloquent">Getting Started</a>'* ]]
  [[ $output == *'<mark>SIGPIPE</mark>'* ]]
  run http GET '/docs/search?q=%3Cscript%3E'
  [[ $output != *'<script>'*'No pages'* ]]
  [[ $output == *'&lt;script&gt;'* ]]
}
