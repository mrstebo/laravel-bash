# shellcheck shell=bash
# The rules for a new post: one field per line, then its rules, like Laravel's rules() array.

StorePostRequest::rules() {
  cat <<'RULES'
title   required|min:3|max:80
body    required|min:20
status  required|in:published,draft
RULES
}
