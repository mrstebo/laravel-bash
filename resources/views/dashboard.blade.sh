# shellcheck shell=bash disable=SC2154
cat <<HTML
<h1>Dashboard</h1>
<p>Three tasks that take a second each, run at the same time with <code>Concurrency::run</code>.</p>
<div class="stats">
  <div class="card"><div class="stat">${posts//[[:space:]]/}</div>posts</div>
  <div class="card"><div class="stat">${comments//[[:space:]]/}</div>comments</div>
  <div class="card"><div class="stat">$(e "${weather%$'\n'}")</div>in Manchester</div>
</div>
<p class="muted">All three took <strong>${took}ms</strong> in total, not 3000ms.</p>
HTML
