# shellcheck shell=bash disable=SC2154
cat <<HTML
<h1>Posts</h1>
<p class="muted"><code>Post::all | where status = published | withCount comments | orderBy votes desc</code></p>
<table>
  <thead><tr><th>#</th><th>Title</th><th>Votes</th><th>Comments</th></tr></thead>
  <tbody>
HTML
declare -A post
while next_row post; do
  cat <<HTML
    <tr>
      <td>${post[id]}</td>
      <td><a href="/posts/${post[id]}">$(e "${post[title]}")</a></td>
      <td>${post[votes]}</td>
      <td>${post[comments_count]}</td>
    </tr>
HTML
done <<< "$posts"
cat <<HTML
  </tbody>
</table>
<p><a href="/posts/create">New post</a></p>
HTML
