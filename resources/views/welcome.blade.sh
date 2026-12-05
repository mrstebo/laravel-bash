# shellcheck shell=bash disable=SC2016
# (SC2016: the code samples below are meant to show their $ signs, not expand them.)
# The home page, after laravel.com. The numbers near the bottom are counted for real on every
# request, which is why this page forks a few more times than it strictly needs to.

routes=${#ROUTE_URIS[@]}
pages=$(grep -c '(/docs/' docs/documentation.md)
bash_lines=$(cat framework/*.sh | wc -l)
php_lines=$(find . -name '*.php' -not -path './storage/*' -exec cat {} + | wc -l)

cat <<'HTML'
<style>
  .hero { position: relative; overflow: hidden; padding: 7rem 0 0; text-align: center; border-bottom: 1px solid var(--line); }
  .hero .wrap { position: relative; z-index: 1; }
  .hero h1 { margin: 1.5rem auto 1.25rem; max-width: 14em; font-size: clamp(2.8rem, 7vw, 5.2rem); letter-spacing: -.035em; line-height: 1.02; }
  .hero h1 em { font-style: normal; color: var(--pink); text-shadow: 0 0 28px rgb(255 0 255 / .55); }
  .hero .lede { margin: 0 auto; text-shadow: 0 1px 12px var(--bg), 0 0 4px var(--bg); }
  .announce { display: inline-flex; gap: .6rem; align-items: center; font-size: .85rem; color: var(--soft); background: var(--panel); border: 1px solid var(--line); border-radius: 999px; padding: .3rem .9rem .3rem .35rem; }
  .announce b { color: var(--bg); background: var(--yellow); border-radius: 999px; padding: .05rem .55rem; font: 700 .7rem var(--mono); letter-spacing: .06em; text-transform: uppercase; }
  .announce:hover { border-color: var(--yellow); }
  .ctas { display: flex; flex-wrap: wrap; gap: .75rem; justify-content: center; margin: 2.25rem 0 1.5rem; }
  .install { display: inline-flex; align-items: center; gap: .75rem; max-width: 100%; font: .85rem var(--mono); color: var(--soft); background: var(--panel); border: 1px solid var(--line); border-radius: 10px; padding: .55rem .6rem .55rem 1rem; }
  .install > span { color: var(--pink); }
  .install code { color: var(--soft); overflow-x: auto; white-space: nowrap; }
  .install button { font: inherit; font-size: .75rem; color: var(--muted); background: transparent; border: 1px solid var(--line); border-radius: 6px; padding: .15rem .5rem; cursor: pointer; }
  .install button:hover { color: var(--text); }

  /* The sun and the grid. */
  .sun { position: absolute; left: 50%; bottom: 6rem; width: 34rem; height: 34rem; margin-left: -17rem; border-radius: 50%; opacity: .18;
         background: linear-gradient(var(--yellow), var(--pink) 70%);
         -webkit-mask: repeating-linear-gradient(#000 0 22px, transparent 22px 30px); mask: repeating-linear-gradient(#000 0 22px, transparent 22px 30px); }
  .floor { position: relative; height: 15rem; margin-top: 4rem; perspective: 18rem; overflow: hidden; }
  .floor::before { content: ''; position: absolute; inset: 0 -50% -100%; transform: rotateX(62deg); transform-origin: top;
                   background-image: linear-gradient(rgb(255 0 255 / .55) 1px, transparent 1px), linear-gradient(90deg, rgb(255 0 255 / .55) 1px, transparent 1px);
                   background-size: 3.5rem 3.5rem; animation: drive 3s linear infinite; }
  .floor::after { content: ''; position: absolute; inset: 0; background: linear-gradient(var(--bg), transparent 45%, transparent 70%, var(--bg)); }
  @keyframes drive { to { background-position: 0 3.5rem; } }
  @media (prefers-reduced-motion: reduce) { .floor::before { animation: none; } }

  .showcase { margin-top: -9rem; position: relative; z-index: 2; }
  .tabs { display: flex; flex-wrap: wrap; gap: .25rem; padding: .5rem .75rem 0; border-bottom: 1px solid var(--line); }
  .tabs button { font: .85rem var(--sans); color: var(--muted); background: none; border: 0; border-bottom: 2px solid transparent; padding: .6rem .8rem; cursor: pointer; }
  .tabs button[aria-selected="true"] { color: var(--text); border-bottom-color: var(--pink); }
  .panel { display: grid; grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr); }
  .panel[hidden] { display: none; }
  .panel aside { padding: 1.5rem; border-left: 1px solid var(--line); color: var(--soft); font-size: .95rem; }
  .panel aside h3 { color: var(--text); }
  .panel aside a { display: inline-block; margin-top: .75rem; }

  .versus { width: 100%; border-collapse: collapse; margin-top: 2.5rem; font-size: .98rem; }
  .versus th { text-align: left; font: 600 .75rem var(--mono); letter-spacing: .14em; text-transform: uppercase; color: var(--muted); padding: 0 1rem .75rem; }
  .versus td { padding: 1rem; border-top: 1px solid var(--line); vertical-align: top; color: var(--soft); }
  .versus td:first-child { color: var(--muted); width: 32%; }
  .versus td:nth-child(2) { color: var(--text); }
  .versus td:nth-child(2) code { color: var(--cyan); }

  .numbers { display: grid; grid-template-columns: repeat(5, 1fr); gap: 1rem; margin-top: 2.5rem; }
  .numbers div { border-left: 2px solid var(--pink); padding-left: 1rem; }
  .numbers b { display: block; font: 700 2.2rem var(--mono); color: var(--text); }
  .numbers span { color: var(--muted); font-size: .9rem; }

  .finale { text-align: center; }
  .finale .ctas { margin-bottom: 0; }

  @media (max-width: 900px) { .panel { grid-template-columns: 1fr; } .panel aside { border-left: 0; border-top: 1px solid var(--line); } .numbers { grid-template-columns: repeat(2, 1fr); } .showcase { margin-top: -6rem; } }
</style>

<div class="hero">
  <div class="sun" aria-hidden="true"></div>
  <div class="wrap">
    <a class="announce" href="/docs/releases"><b>Alpha</b> Laravel Bash is here. Read the release notes &rarr;</a>
    <h1>The shell framework for <em>web artisans</em></h1>
    <p class="lede">Laravel Bash is a web application framework with expressive, elegant syntax. Routing, an ORM, templates, validation, queues, events and real-time broadcasting, built from the programs that are already installed on your server.</p>
    <div class="ctas">
      <a class="button primary" href="/docs/installation">Get started</a>
      <a class="button secondary" href="/examples">See it in action</a>
    </div>
    <div class="install"><span>$</span><code id="cmd">git clone https://github.com/mrstebo/laravel-bash.git &amp;&amp; cd laravel-bash &amp;&amp; ./sail up -d</code><button type="button" id="copy">Copy</button></div>
  </div>
  <div class="floor" aria-hidden="true"></div>
</div>

<div class="wrap showcase">
  <div class="window">
    <div class="tabs" role="tablist">
      <button role="tab" aria-selected="true" data-tab="routing">Routing</button>
      <button role="tab" aria-selected="false" data-tab="eloquent">Eloquent</button>
      <button role="tab" aria-selected="false" data-tab="validation">Validation</button>
      <button role="tab" aria-selected="false" data-tab="concurrency">Concurrency</button>
      <button role="tab" aria-selected="false" data-tab="queues">Queues</button>
      <button role="tab" aria-selected="false" data-tab="events">Events</button>
      <button role="tab" aria-selected="false" data-tab="scheduling">Scheduling</button>
    </div>

    <div class="panel" role="tabpanel" id="routing">
<pre><span class="c"># routes/web.sh</span>
<span class="f">route</span> GET  /posts/{post}         PostController::show
<span class="f">route</span> POST /orders/{order}/ship  OrderController::ship

<span class="c"># app/Http/Controllers/PostController.sh</span>
<span class="k">PostController::show</span>() {
  local post comments
  post=$(Post::find <span class="s">"$1"</span>) || abort 404
  comments=$(Comment::all | where post_id = <span class="s">"$1"</span>)
  view posts.show post=<span class="s">"$post"</span> comments=<span class="s">"$comments"</span>
}</pre>
      <aside><h3>Controllers keep their names</h3>Bash allows <code>::</code> in function names, so <code>PostController::show</code> is just a function. <code>{post}</code> becomes a regex capture group, matched with <code>[[ =~ ]]</code>. Every request runs in a brand new process.<br><a href="/docs/routing">Routing docs &rarr;</a></aside>
    </div>

    <div class="panel" role="tabpanel" id="eloquent" hidden>
<pre><span class="c"># Models run SQL. Everything after that is a pipe.</span>
Post::all \
  | where status = published \
  | withCount comments \
  | orderBy votes desc \
  | take 3

<span class="c"># take is head. Once it has 3 rows it exits, and</span>
<span class="c"># SIGPIPE stops the query. Lazy collections, free.</span></pre>
      <aside><h3>An ORM made of pipes</h3>Rows are tab-separated lines from <code>sqlite3</code> or <code>psql</code>. <code>where</code> is <code>awk</code>, <code>orderBy</code> is <code>sort</code>, and relationships use <code>join</code>, a relational join that has shipped with Unix since 1979.<br><a href="/docs/eloquent">Eloquent docs &rarr;</a></aside>
    </div>

    <div class="panel" role="tabpanel" id="validation" hidden>
<pre><span class="c"># app/Http/Requests/StorePostRequest.sh</span>
<span class="k">StorePostRequest::rules</span>() {
  cat &lt;&lt;'RULES'
<span class="s">title   required|min:3|max:80
body    required|min:20
status  required|in:published,draft</span>
RULES
}

<span class="c"># app/Http/Controllers/PostController.sh</span>
<span class="k">PostController::store</span>() {
  form_request StorePostRequest || { status 422; view posts.create; return; }
  validated data
  id=$(Post::create <span class="s">"${data[@]}"</span>)
  redirect <span class="s">"/posts/$id"</span>
}</pre>
      <aside><h3>Validation without forking</h3>Rules live in a form request, one field per line. Every rule is checked with a Bash builtin: <code>${#value}</code> for lengths and <code>[[ =~ ]]</code> for patterns. <code>validated</code> passes on only the fields that were checked, and the model's <code>fillable</code> list refuses anything else.<br><a href="/docs/validation">Validation docs &rarr;</a></aside>
    </div>

    <div class="panel" role="tabpanel" id="concurrency" hidden>
<pre><span class="c"># Three one-second calls. The page takes one second.</span>
<span class="k">DashboardController::index</span>() {
  local -a results
  mapfile -d <span class="s">''</span> -t results &lt; &lt;(
    Concurrency::run count_posts count_comments fetch_weather
  )
  view dashboard posts=<span class="s">"${results[0]}"</span> …
}</pre>
      <aside><h3>Real processes, not promises</h3><code>Concurrency::run</code> starts each task with <code>&amp;</code>, waits for them all, and hands back the results in order, separated by NUL bytes. Each task has its own memory, so there's nothing to lock.<br><a href="/docs/concurrency">Concurrency docs &rarr;</a></aside>
    </div>

    <div class="panel" role="tabpanel" id="queues" hidden>
<pre><span class="c"># Anywhere in your app</span>
dispatch ProcessPodcast 42

<span class="c"># app/Jobs/ProcessPodcast.sh</span>
<span class="k">ProcessPodcast::handle</span>() {
  local id=$1
  …
  Log::info <span class="s">"Processed podcast $id"</span>
}

<span class="c"># Four workers, one command</span>
./artisan queue:work --workers=4</pre>
      <aside><h3>A queue is a folder</h3>A job is a file. Workers claim it with <code>mv</code>, which is atomic on one filesystem, so exactly one worker wins. <code>timeout</code> kills jobs that hang, and failed jobs land in <code>failed/</code> with their exit code.<br><a href="/docs/queues">Queue docs &rarr;</a></aside>
    </div>

    <div class="panel" role="tabpanel" id="events" hidden>
<pre><span class="c"># app/Providers/EventServiceProvider.sh</span>
listen OrderShipped SendShipmentNotification

<span class="c"># app/Http/Controllers/OrderController.sh</span>
<span class="k">OrderController::ship</span>() {
  event OrderShipped order_id=<span class="s">"$1"</span>
  redirect /orders
}

<span class="c"># app/Events/OrderShipped.sh: it broadcasts</span>
<span class="k">OrderShipped::broadcastOn</span>() {
  echo orders
}</pre>
      <aside><h3>Events are signals</h3><code>event</code> writes the payload to a file and wakes the listener with <code>kill -USR1</code>. Broadcast events reach every open browser tab as Server-Sent Events, streamed by <code>tail -F</code>.<br><a href="/docs/events">Event docs &rarr;</a></aside>
    </div>

    <div class="panel" role="tabpanel" id="scheduling" hidden>
<pre><span class="c"># routes/console.sh</span>
schedule inspire     everyMinute
schedule queue:retry hourly

<span class="c"># The one line of cron you need. It was always Bash.</span>
* * * * * cd /var/www/html &amp;&amp; ./artisan schedule:run</pre>
      <aside><h3>On the minute, every minute</h3><code>schedule:work</code> sleeps until the next minute boundary, worked out with <code>printf '%(%s)T'</code>, so it never drifts. <code>flock -n</code> stops a slow command from overlapping itself.<br><a href="/docs/scheduling">Scheduling docs &rarr;</a></aside>
    </div>
  </div>
</div>

<section>
  <div class="wrap">
    <p class="eyebrow">Why Laravel Bash</p>
    <h2>Not a programming language.<br>Every program.</h2>
    <p class="lede">Laravel for PHP, Rust and Go each start with a programming language and build a framework inside it. Laravel Bash starts with the operating system. Every feature is a process, and Unix processes already know how to talk to each other: through output, exit codes, pipes, signals and files. So instead of writing a queue, we use <code>mv</code>. Instead of writing a WebSocket server, we use <code>tail</code>.</p>
    <table class="versus">
      <thead><tr><th>In a programming language</th><th>In Laravel Bash</th></tr></thead>
      <tbody>
        <tr><td>A function returns a value</td><td>A function prints to stdout, and <code>$( )</code> catches it</td></tr>
        <tr><td>Exceptions and try/catch</td><td>A non-zero exit code and a message on stderr. <code>if !</code> catches it, and <code>trap ERR</code> is the handler</td></tr>
        <tr><td>Method chaining on a collection</td><td>A pipeline. <code>take 3</code> closes the pipe, and <code>SIGPIPE</code> stops the query</td></tr>
        <tr><td>Threads, promises, async/await</td><td><code>&amp;</code> and <code>wait -n</code>. Each task is a real process, with its own memory</td></tr>
        <tr><td>An event bus</td><td><code>kill -USR1</code> and <code>trap</code></td></tr>
        <tr><td>Redis, for queues</td><td>A folder, and <code>mv</code></td></tr>
        <tr><td>A WebSocket server</td><td><code>tail -F</code>, as Server-Sent Events</td></tr>
        <tr><td>A template engine</td><td>Heredocs</td></tr>
        <tr><td>A garbage collector</td><td>The process exits at the end of the request</td></tr>
        <tr><td>A package manager</td><td><code>apt-get</code>, once, in the Dockerfile</td></tr>
        <tr><td>A type system</td><td>Everything is a string. Quote it</td></tr>
        <tr><td>A build step</td><td>None. Save the file and refresh</td></tr>
      </tbody>
    </table>
  </div>
</section>

<section>
  <div class="wrap">
    <p class="eyebrow">The framework</p>
    <h2>Everything you need to ship.</h2>
    <p class="lede">A full-stack framework, made of small programs that each do one thing well.</p>
    <div class="grid three" style="margin-top: 2.5rem">
      <a class="card" href="/docs/routing"><h3>Routing</h3><p>Routes, parameters and controllers, matched with Bash's own regexes.</p><div class="chips"><span>[[ =~ ]]</span><span>BASH_REMATCH</span></div></a>
      <a class="card" href="/docs/eloquent"><h3>Eloquent</h3><p>Query results as tab-separated lines, filtered, sorted and joined in a pipe.</p><div class="chips"><span>sqlite3</span><span>psql</span><span>awk</span><span>sort</span><span>join</span></div></a>
      <a class="card" href="/docs/blade"><h3>Blade</h3><p>Views are heredocs, so they're compiled before you write them. Output is escaped without a fork.</p><div class="chips"><span>&lt;&lt;HTML</span><span>${s//&lt;/&amp;lt;}</span></div></a>
      <a class="card" href="/docs/validation"><h3>Validation</h3><p>Laravel's rule strings, checked with builtins, with errors and old input for your forms.</p><div class="chips"><span>[[ =~ ]]</span><span>${#value}</span></div></a>
      <a class="card" href="/docs/queues"><h3>Queues</h3><p>Background jobs, a worker pool, timeouts, retries and a failed jobs folder.</p><div class="chips"><span>mv</span><span>timeout</span><span>pgrep</span></div></a>
      <a class="card" href="/docs/events"><h3>Events</h3><p>Listeners that wake up the moment something happens, with nothing to poll.</p><div class="chips"><span>kill -USR1</span><span>trap</span></div></a>
      <a class="card" href="/docs/broadcasting"><h3>Broadcasting</h3><p>Real-time updates in every open tab, with no WebSocket server to run.</p><div class="chips"><span>tail -F</span><span>text/event-stream</span></div></a>
      <a class="card" href="/docs/concurrency"><h3>Concurrency</h3><p>Run slow things at the same time, and get the results back in order.</p><div class="chips"><span>&amp;</span><span>wait</span><span>mktemp</span></div></a>
      <a class="card" href="/docs/scheduling"><h3>Task Scheduling</h3><p>Scheduled commands that run on the minute and never overlap.</p><div class="chips"><span>printf %(%s)T</span><span>flock -n</span></div></a>
      <a class="card" href="/docs/artisan"><h3>Artisan</h3><p>Migrations, tinker, route:list, the make commands, and <code>./artisan dev</code>, which runs everything at once.</p><div class="chips"><span>wait -n</span><span>column -t</span></div></a>
      <a class="card" href="/docs/testing"><h3>Testing</h3><p>A test suite and a static analyser, run in CI on every push.</p><div class="chips"><span>bats</span><span>shellcheck</span></div></a>
      <a class="card" href="/docs/sail"><h3>Sail</h3><p>The whole stack in Docker Compose, with SQLite or Postgres, on any machine.</p><div class="chips"><span>docker compose</span><span>postgres:17</span></div></a>
    </div>
  </div>
</section>
HTML

cat <<HTML
<section>
  <div class="wrap">
    <p class="eyebrow">Proven technology</p>
    <h2>Older than PHP. Counted live.</h2>
    <p class="lede"><code>sort</code> (1971), <code>awk</code> (1977) and Bash (1989) are all older than PHP (1995). These numbers were counted by the process that rendered this page.</p>
    <div class="numbers">
      <div><b>${routes}</b><span>routes</span></div>
      <div><b>${pages}</b><span>pages of docs</span></div>
      <div><b>${bash_lines// /}</b><span>lines of Bash in framework/</span></div>
      <div><b>${php_lines// /}</b><span>lines of PHP</span></div>
      <div><b>$$</b><span>this page's process ID</span></div>
    </div>
  </div>
</section>

<section class="finale">
  <div class="wrap">
    <h2>Write your next app in Bash.</h2>
    <p class="lede" style="margin: 0 auto">It's already installed.</p>
    <div class="ctas">
      <a class="button primary" href="/docs/installation">Get started</a>
      <a class="button secondary" href="/examples">Browse the examples</a>
    </div>
  </div>
</section>
HTML

cat <<'HTML'
<script>
  const tabs = [...document.querySelectorAll('[role=tab]')];
  tabs.forEach((tab) => tab.addEventListener('click', () => {
    tabs.forEach((t) => {
      t.setAttribute('aria-selected', t === tab);
      document.getElementById(t.dataset.tab).hidden = t !== tab;
    });
  }));
  document.getElementById('copy').addEventListener('click', (e) => {
    navigator.clipboard.writeText(document.getElementById('cmd').textContent);
    e.target.textContent = 'Copied';
  });
</script>
HTML
