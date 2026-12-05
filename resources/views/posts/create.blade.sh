# shellcheck shell=bash
selected() { if [[ ${REQUEST[status]-} == "$1" ]]; then printf ' selected'; fi; }
cat <<HTML
<h1>New post</h1>
<form method="post" action="/posts">
  <label for="title">Title</label>
  <input id="title" name="title" value="$(old title)">
  $(error title)

  <label for="body">Body</label>
  <textarea id="body" name="body" rows="5">$(old body)</textarea>
  $(error body)

  <label for="status">Status</label>
  <select id="status" name="status">
    <option value="">Choose&hellip;</option>
    <option value="published"$(selected published)>Published</option>
    <option value="draft"$(selected draft)>Draft</option>
  </select>
  $(error status)

  <button type="submit">Save post</button>
</form>
HTML
