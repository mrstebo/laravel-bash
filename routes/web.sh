# shellcheck shell=bash disable=SC1083
# (SC1083: {post} is literal. Brace expansion only happens with a comma or a range, like {a,b} or {1..3}.)
# Web routes. Bash allows :: in function names, so controllers keep their Laravel names.

route GET  /                       welcome
route GET  /examples               examples
route GET  /dashboard              DashboardController::index
route GET  /posts                  PostController::index
route GET  /posts/create           PostController::create
route POST /posts                  PostController::store     throttle:10,1
route GET  /posts/{post}           PostController::show
route GET  /orders                 OrderController::index
route POST /orders/{order}/ship    OrderController::ship     throttle:20,1
route GET  /queues                 QueueController::index
route POST /queues/{job}           QueueController::store    throttle:10,1
route GET  /artisan                ArtisanController::index
route POST /artisan/{command}      ArtisanController::store  throttle:10,1
route GET  /pulse                  PulseController::index
route GET  /docs                   DocsController::index
route GET  /docs/search            DocsController::search
route GET  /docs/{page}            DocsController::show
route GET  /broadcasting/{channel} broadcast::stream
route GET  /robots.txt             seo::robots
route GET  /sitemap.xml            seo::sitemap
route GET  /llms.txt               seo::llms
route GET  /llms-full.txt          seo::llms_full

welcome() {
  LAYOUT=site view welcome \
    title="Laravel Bash - The shell framework for web artisans" \
    description="Laravel for the shell: routing, Eloquent, Blade, queues, events and broadcasting, built from Bash and the Unix tools already on your server. Satire that actually works."
}

examples() {
  LAYOUT=site view examples \
    title="Examples - Laravel Bash" \
    description="Live demos of Laravel Bash: queues with mv, broadcasting with tail -F, Pulse, Artisan, concurrency, and the rest of the framework running in Bash."
}

# A route that always fails, to show the exception handler (trap ERR) and its stack trace (caller).
route GET  /whoops                 whoops

whoops() {
  local posts
  posts=$(Post::all)
  grep --quiet 'Laravel Perl' <<< "$posts"   # it's a draft, so this matches...
  sqlite3 /nonexistent/database.sqlite 'SELECT 1'   # ...but this fails
}

# A health check, like Laravel's /up, for whatever runs the app to poll. 200 when the database answers.
route GET  /up                     up

up() {
  header Content-Type "text/plain; charset=utf-8"
  DB::statement 'SELECT 1' > /dev/null
  echo "Application up"
}
