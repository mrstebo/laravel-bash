# shellcheck shell=bash
cat <<HTML
<h1>Welcome to Laravel Bash</h1>
<p>Laravel already runs on PHP, Rust and Go. Now it runs on the shell you already have.</p>
<div class="card">
  <p>This page was rendered by process <code>$$</code>, which socat started for this request and which has already exited by the time you read this.</p>
  <p>Database: <code>${DB_CONNECTION}</code> &middot; Bash <code>${BASH_VERSION}</code></p>
</div>
<ul>
  <li><a href="/posts">Posts</a>: Eloquent as a pipeline</li>
  <li><a href="/posts/create">New post</a>: validation with Bash builtins</li>
  <li><a href="/dashboard">Dashboard</a>: three queries at once, with <code>&amp;</code> and <code>wait</code></li>
  <li><a href="/orders">Orders</a>: events over signals, broadcasting over <code>tail -F</code></li>
  <li><a href="/queues">Queues</a>: four workers racing to <code>mv</code> the same files</li>
  <li><a href="/artisan">Artisan</a>: run commands from the browser, and watch the scheduler</li>
  <li><a href="/pulse">Pulse</a>: everything the app does, live</li>
  <li><a href="/docs">Docs</a>: Markdown, rendered by <code>awk</code></li>
</ul>
<p class="muted">The live pages use Server-Sent Events. Open them in more than one tab.</p>
HTML
