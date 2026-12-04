# shellcheck shell=bash

DatabaseSeeder::run() {
  local title body status votes id

  while IFS='|' read -r title status votes body; do
    id=$(Post::create title="$title" status="$status" votes="$votes" body="$body")
    artisan::line "Post #$id" "$title"
  done <<'ROWS'
Introducing Laravel Bash|published|342|Laravel now runs on PHP, Rust, Go and the shell you already have.
Why every request gets its own process|published|128|Share-nothing, like PHP since 1995. socat forks, and we let it.
Eloquent is a pipeline|published|256|where is awk, orderBy is sort, take is head. Lazy collections come from SIGPIPE.
Queues with mv|published|401|A rename is atomic, so four workers can share one folder and never run a job twice.
Signals are a doorbell, not a letterbox|published|188|USR1 tells the listener to look. The payload is in a file.
Draft: Laravel Perl|draft|5|PHP started out as a set of Perl scripts. One day we will take it home.
Blade is already compiled|published|97|Heredocs expand variables and command substitutions. That's a template engine.
Draft: quoting best practices|draft|12|"$@" "$@" "$@"
ROWS

  while IFS='|' read -r id author body; do
    Comment::create post_id="$id" author="$author" body="$body" > /dev/null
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
  artisan::line "Comments" "10"
}
