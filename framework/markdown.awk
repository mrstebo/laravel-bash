# Markdown to HTML, in awk. It's the subset the docs use: headings, paragraphs, lists, tables,
# fenced code, callouts, links, `code`, **bold** and *italics*.
#
#   awk -f framework/markdown.awk docs/queues.md            the page
#   awk -v toc=1 -f framework/markdown.awk docs/queues.md   its "On this page" list
#
# Debian's awk is mawk, which has no gensub() and no {n} intervals, so everything here sticks to
# POSIX awk: index(), substr(), match() with RSTART and RLENGTH, and a lot of loops.

BEGIN { fence = 0; mode = "" }

function esc(s) {
  gsub(/&/, "\\&amp;", s)
  gsub(/</, "\\&lt;", s)
  gsub(/>/, "\\&gt;", s)
  gsub(/"/, "\\&quot;", s)
  return s
}

function slug(s) {
  s = tolower(s)
  gsub(/<[^>]*>/, "", s)
  gsub(/&[a-z]+;/, "", s)
  gsub(/[^a-z0-9 -]/, "", s)
  gsub(/ +/, "-", s)
  return s
}

# Replace each pair of delimiters with an HTML tag: **x** becomes <strong>x</strong>.
function wrap(s, d, tag,   out, i, j, rest) {
  out = ""
  while ((i = index(s, d)) > 0) {
    rest = substr(s, i + length(d))
    j = index(rest, d)
    if (j == 0) break
    out = out substr(s, 1, i - 1) "<" tag ">" substr(rest, 1, j - 1) "</" tag ">"
    s = substr(rest, j + length(d))
  }
  return out s
}

# [text](url). External links open in a new tab.
function links(s,   out, m, k, text, url, attrs) {
  out = ""
  while (match(s, /\[[^\]]*\]\([^)]*\)/)) {
    m = substr(s, RSTART, RLENGTH)
    k = index(m, "](")
    text = substr(m, 2, k - 2)
    url = substr(m, k + 2, length(m) - k - 2)
    attrs = (url ~ /^https?:/) ? " target=\"_blank\" rel=\"noopener\"" : ""
    out = out substr(s, 1, RSTART - 1) "<a href=\"" url "\"" attrs ">" text "</a>"
    s = substr(s, RSTART + RLENGTH)
  }
  return out s
}

function prose(s) {
  s = esc(s)
  s = wrap(s, "**", "strong")
  s = wrap(s, "*", "em")
  return links(s)
}

# Code spans first, so nothing inside backticks is treated as Markdown.
function inline(s,   out, i, j, rest) {
  out = ""
  while ((i = index(s, "`")) > 0) {
    rest = substr(s, i + 1)
    j = index(rest, "`")
    if (j == 0) break
    out = out prose(substr(s, 1, i - 1)) "<code>" esc(substr(rest, 1, j - 1)) "</code>"
    s = substr(rest, j + 1)
  }
  return out prose(s)
}

# One line of a code block: escaped, with comments dimmed.
function code_line(s, lang,   i) {
  s = esc(s)
  if (lang ~ /^(bash|sh|shell)$/ && match(s, /(^|[ \t])#( |!|$)/)) {
    i = RSTART + (substr(s, RSTART, 1) == "#" ? 0 : 1)
    s = substr(s, 1, i - 1) "<span class=\"c\">" substr(s, i) "</span>"
  } else if (lang == "sql" && (i = index(s, "-- ")) > 0) {
    s = substr(s, 1, i - 1) "<span class=\"c\">" substr(s, i) "</span>"
  }
  return "<span class=\"line\">" s "</span>"
}

# Close whatever block is open: a paragraph, a list, a table or a callout.
function flush() {
  if (mode == "p")     print "<p>" inline(buf) "</p>"
  if (mode == "ul")    print "</ul>"
  if (mode == "ol")    print "</ol>"
  if (mode == "table") print "</tbody></table></div>"
  if (mode == "quote") print "<div class=\"callout " kind "\"><p class=\"callout-title\">" kind "</p><p>" inline(buf) "</p></div>"
  mode = ""; buf = ""
}

function row(line, tag,   n, i, cells, out) {
  gsub(/\\\|/, "\001", line)                     # \| is a pipe inside a cell
  sub(/^ *\| */, "", line); sub(/ *\| *$/, "", line)
  n = split(line, cells, / *\| */)
  out = "<tr>"
  for (i = 1; i <= n; i++) {
    gsub(/\001/, "|", cells[i])
    out = out "<" tag ">" inline(cells[i]) "</" tag ">"
  }
  return out "</tr>"
}

# Fenced code.
/^```/ {
  if (toc) { fence = !fence; next }
  if (!fence) {
    flush()
    lang = substr($0, 4)
    fence = 1
    printf "<div class=\"code\"%s><pre><code>", (lang != "" ? " data-lang=\"" esc(lang) "\"" : "")
  } else {
    fence = 0
    print "</code></pre></div>"
  }
  next
}
fence { if (!toc) print code_line($0, lang); next }

# Headings. Only ## and ### get anchors, because only they go in "On this page".
/^#+ / {
  match($0, /^#+/)
  level = RLENGTH
  text = substr($0, level + 2)
  if (toc) {
    if (level == 2 || level == 3) printf "<li class=\"h%d\"><a href=\"#%s\">%s</a></li>\n", level, slug(text), inline(text)
    next
  }
  flush()
  if (level == 1) print "<h1>" inline(text) "</h1>"
  else printf "<h%d id=\"%s\"><a class=\"anchor\" href=\"#%s\">%s</a></h%d>\n", level, slug(text), slug(text), inline(text), level
  next
}

toc { next }

/^[ \t]*$/ { flush(); next }

/^---+$/ { flush(); print "<hr>"; next }

# > [!NOTE] and > [!WARNING], as in Laravel's docs and on GitHub.
/^> / {
  line = substr($0, 3)
  if (mode != "quote") {
    flush(); mode = "quote"; kind = "note"
    if (match(line, /^\[![A-Z]+\]/)) {
      kind = tolower(substr(line, 3, RLENGTH - 3))
      next
    }
  }
  buf = buf (buf == "" ? "" : " ") line
  next
}

/^\|/ {
  if (mode != "table") {
    flush(); mode = "table"
    print "<div class=\"table\"><table><thead>" row($0, "th") "</thead><tbody>"
    next
  }
  if ($0 ~ /^[ |:-]+$/) next                     # the |---|---| line under the header
  print row($0, "td")
  next
}

/^[-*] / {
  if (mode != "ul") { flush(); mode = "ul"; print "<ul>" }
  print "<li>" inline(substr($0, 3)) "</li>"
  next
}

/^[0-9]+\. / {
  if (mode != "ol") { flush(); mode = "ol"; print "<ol>" }
  sub(/^[0-9]+\. /, "")
  print "<li>" inline($0) "</li>"
  next
}

{
  if (mode != "p") { flush(); mode = "p" }
  buf = buf (buf == "" ? "" : " ") $0
}

END { if (!toc) flush() }
