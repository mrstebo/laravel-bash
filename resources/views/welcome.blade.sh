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
</ul>
HTML
