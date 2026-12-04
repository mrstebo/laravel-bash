# shellcheck shell=bash

PostController::index() {
  local posts
  posts=$(Post::all | where status = published | withCount comments | orderBy votes desc)
  view posts.index posts="$posts" title="Posts"
}

PostController::show() {
  local post comments
  post=$(Post::find "$1") || abort 404
  comments=$(Comment::all | where post_id = "$1")
  view posts.show post="$post" comments="$comments" title="Post #$1"
}

PostController::create() {
  view posts.create title="New post"
}

PostController::store() {
  if ! validate title  "required|min:3|max:80" \
                body   "required|min:20" \
                status "required|in:published,draft"; then
    status 422
    view posts.create title="New post"
    return
  fi

  local id
  id=$(Post::create title="$(request title)" body="$(request body)" status="$(request status)")
  Log::info "Created post #$id"
  redirect "/posts/$id"
}
