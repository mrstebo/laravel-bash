# shellcheck shell=bash

CommentSeeder::run() {
  local post_id author body
  while IFS='|' read -r post_id author body; do
    Comment::create post_id="$post_id" author="$author" body="$body" > /dev/null
  done <<'ROWS'
1|Taylor|Is this real?
1|Jess|It is, and I'm frightened.
1|Nuno|Pest support when?
3|Freek|We should package this.
3|Aaron|The awk is beautiful.
4|Tim|Exactly-once with mv? Nice.
4|Dries|What about NFS?
4|Taylor|Don't use NFS.
5|Jess|kill -USR1 is my new favourite event bus.
7|Caleb|Livewire Bash next?
ROWS
}
