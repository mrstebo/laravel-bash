# shellcheck shell=bash
# Meta tags, robots, sitemap and llms.txt helpers for crawlers and agents.

seo::canonical() {
  local base=${APP_URL%/} path=${REQUEST_PATH:-/}
  path=${path%/}
  if [[ -z $path ]]; then
    path=/
  fi
  printf '%s%s' "$base" "$path"
}

# Description, Open Graph, Twitter card, canonical. Uses title / description from the view.
seo::head() {
  local page_title=${seo_title:-${title:-${APP_NAME:-Laravel Bash}}}
  local page_desc=${description-}
  local canonical og_type=${og_type:-website}
  canonical=$(seo::canonical)

  # Use if, not &&: with set -E, a failing [[ in an &&-list still trips the ERR trap.
  if [[ -n $page_desc ]]; then
    printf '  <meta name="description" content="%s">\n' "$(e "$page_desc")"
  fi
  printf '  <link rel="canonical" href="%s">\n' "$(e "$canonical")"
  printf '  <link rel="describedby" href="%s/llms.txt">\n' "$(e "${APP_URL%/}")"
  printf '  <meta property="og:title" content="%s">\n' "$(e "$page_title")"
  if [[ -n $page_desc ]]; then
    printf '  <meta property="og:description" content="%s">\n' "$(e "$page_desc")"
  fi
  printf '  <meta property="og:url" content="%s">\n' "$(e "$canonical")"
  printf '  <meta property="og:type" content="%s">\n' "$(e "$og_type")"
  printf '  <meta property="og:site_name" content="%s">\n' "$(e "${APP_NAME:-Laravel Bash}")"
  printf '  <meta name="twitter:card" content="summary">\n'
  printf '  <meta name="twitter:title" content="%s">\n' "$(e "$page_title")"
  if [[ -n $page_desc ]]; then
    printf '  <meta name="twitter:description" content="%s">\n' "$(e "$page_desc")"
  fi
}

# First prose paragraph of a Markdown file, trimmed for meta description length.
seo::description_from_markdown() {
  local file=$1 text
  text=$(awk '
    BEGIN { skip = 0 }
    /^```/ { skip = !skip; next }
    skip { next }
    /^#/ { next }
    /^>/ { next }
    /^- / { next }
    /^\|/ { next }
    /^[[:space:]]*$/ { next }
    {
      gsub(/\[[^]]+\]\([^)]+\)/, "")
      gsub(/[*`_]/, "")
      gsub(/^[[:space:]]+|[[:space:]]+$/, "")
      print
      exit
    }
  ' "$file")
  if (( ${#text} > 160 )); then
    text="${text:0:157}..."
  fi
  printf '%s' "$text"
}

seo::robots() {
  header Content-Type "text/plain; charset=utf-8"
  cat <<EOF
User-agent: *
Allow: /
Disallow: /docs/search
Disallow: /up
Disallow: /whoops
Disallow: /broadcasting/

Sitemap: ${APP_URL%/}/sitemap.xml
EOF
}

seo::sitemap() {
  local base=${APP_URL%/} _category _name slug
  header Content-Type "application/xml; charset=utf-8"
  printf '%s\n' '<?xml version="1.0" encoding="UTF-8"?>'
  printf '%s\n' '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">'
  printf '  <url><loc>%s/</loc></url>\n' "$base"
  printf '  <url><loc>%s/examples</loc></url>\n' "$base"
  while IFS=$'\t' read -r _category _name slug; do
    printf '  <url><loc>%s/docs/%s</loc></url>\n' "$base" "$slug"
  done < <(docs::nav)
  printf '%s\n' '</urlset>'
}

seo::llms() {
  header Content-Type "text/plain; charset=utf-8"
  cat llms.txt
}

# Every docs page, in sidebar order, concatenated for agents that want one fetch.
seo::llms_full() {
  local _category name slug
  header Content-Type "text/plain; charset=utf-8"
  cat <<EOF
# Laravel Bash

> The PHP framework for web artisans, now without the PHP. A working satire: routing, Eloquent, Blade, queues, events, broadcasting and scheduling, built from Bash and the Unix tools already on your server.

This file concatenates every documentation page in sidebar order. Prefer /llms.txt when you only need an index, or /docs/{page}.md for a single page.

---

EOF
  while IFS=$'\t' read -r _category name slug; do
    printf '# %s\n\n' "$name"
    printf 'Source: %s/docs/%s.md\n\n' "${APP_URL%/}" "$slug"
    cat "docs/$slug.md"
    printf '\n\n---\n\n'
  done < <(docs::nav)
}
