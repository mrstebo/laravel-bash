# shellcheck shell=bash disable=SC2154
cat <<HTML
<article>
  <h1>$(e "${post[title]}")</h1>
  <p><span class="badge ${post[status]}">${post[status]}</span> &middot; ${post[votes]} votes &middot; ${post[created_at]}</p>
  <p>$(e "${post[body]}")</p>
</article>
<h2>Comments</h2>
HTML
declare -A comment
found=0
while next_row comment; do
  found=1
  cat <<HTML
<div class="card"><strong>$(e "${comment[author]}")</strong><p>$(e "${comment[body]}")</p></div>
HTML
done <<< "$comments"
(( found )) || echo '<p class="muted">No comments yet.</p>'
echo '<p><a href="/posts">&larr; All posts</a></p>'
