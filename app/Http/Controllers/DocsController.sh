# shellcheck shell=bash disable=SC2034
# (SC2034: eyebrow, prev, next and toc look unused, but the docs layout reads them. A function can
# see its caller's local variables, because Bash variables are dynamically scoped.)
#
# The documentation. Pages are Markdown files in docs/, rendered by framework/markdown.awk on every
# request. docs/documentation.md is the sidebar, in the same format as Laravel's own docs repo:
#
#   - ## Digging Deeper
#       - [Queues](/docs/queues)

# category <tab> title <tab> slug, one line per page, in sidebar order.
docs::nav() {
  local line category=''
  while IFS= read -r line; do
    if [[ $line =~ ^-\ \#\#\ (.+)$ ]]; then
      category=${BASH_REMATCH[1]}
    elif [[ $line =~ ^\ +-\ \[(.+)\]\(/docs/([a-z0-9-]+)\)$ ]]; then
      printf '%s\t%s\t%s\n' "$category" "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
    fi
  done < docs/documentation.md
}

DocsController::index() {
  redirect /docs/installation
}

DocsController::show() {
  local page=$1
  # /docs/queues.md is the page's source, like "View as Markdown" on laravel.com.
  if [[ $page == *.md ]]; then
    page=${page%.md}
    [[ $page =~ ^[a-z0-9-]+$ && -f docs/$page.md ]] || abort 404
    header Content-Type "text/markdown; charset=utf-8"
    cat "docs/$page.md"
    return
  fi
  # The regex is what stops /docs/..%2F..%2Fetc%2Fpasswd from reading outside docs/.
  [[ $page =~ ^[a-z0-9-]+$ && -f docs/$page.md ]] || abort 404

  local -a nav
  local i category name slug eyebrow='' prev='' next='' title body toc description
  mapfile -t nav < <(docs::nav)
  for i in "${!nav[@]}"; do
    IFS=$'\t' read -r category name slug <<< "${nav[i]}"
    [[ $slug == "$page" ]] || continue
    eyebrow=$category
    if (( i > 0 )); then prev=${nav[i - 1]}; fi
    next=${nav[i + 1]-}
  done

  title=$(grep -m 1 '^# ' "docs/$page.md")
  title=${title#\# }
  description=$(seo::description_from_markdown "docs/$page.md")
  [[ -n $description ]] || description="$title - Laravel Bash documentation"
  # Two passes over the same file: one for the page, one for "On this page".
  body=$(awk -f framework/markdown.awk "docs/$page.md")
  toc=$(awk -v toc=1 -f framework/markdown.awk "docs/$page.md")
  view layouts.docs
}

# Search with grep. -F treats the query as text, not a regex; -i ignores case; -c counts
# matching lines per file. --color=always marks each match with escape codes, which we turn into <mark>.
DocsController::search() {
  local q page='' eyebrow=Search title prev='' next='' toc='' body='' category name slug line hit i
  local -a nav hits
  local -A count=()
  q=$(request q)
  q=${q:0:100}
  title="Search"
  mapfile -t nav < <(docs::nav)

  if [[ -n ${q//[[:space:]]/} ]]; then
    # shellcheck disable=SC1111 # the curly quotes are meant to be there
    title="Results for “$q”"
    while IFS=: read -r name i; do
      (( i > 0 )) && count[${name#docs/}]=$i
    done < <(grep -c -i -F -- "$q" docs/*.md || true)

    for line in "${nav[@]}"; do
      IFS=$'\t' read -r category name slug <<< "$line"
      [[ -n ${count[$slug.md]-} ]] || continue
      mapfile -t hits < <(GREP_COLORS='ms=1:mc=1:sl=:cx=:fn=:ln=:bn=:se=' grep -i -F -m 3 --color=always -- "$q" "docs/$slug.md")
      body+="<div class=\"result\"><p class=\"eyebrow\">$(e "$category")</p><h3><a href=\"/docs/$slug\">$(e "$name")</a> <span class=\"muted\">${count[$slug.md]} match(es)</span></h3>"
      for hit in "${hits[@]}"; do
        hit=$(e "$hit")
        hit=${hit//$'\e[1m\e[K'/<mark>}
        hit=${hit//$'\e[m\e[K'/</mark>}
        body+="<pre>${hit}</pre>"
      done
      body+="</div>"
    done
    [[ -n $body ]] || body="<p>No pages mention <code>$(e "$q")</code>. Try <code>mv</code>, <code>signal</code> or <code>pipe</code>.</p>"
  else
    body="<p>Type something into the search box. It's <code>grep -c -i -F</code>, so it's fast, literal and case-insensitive.</p>"
  fi
  body="<h1>$(e "$title")</h1>$body"
  view layouts.docs
}
