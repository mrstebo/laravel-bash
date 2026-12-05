# shellcheck shell=bash
cat <<'HTML'
<h1>Pulse</h1>
<p>Everything that happens, as it happens: every request, job, event, listener and command. This page follows the <code>pulse</code> channel, which is every line of <code>storage/broadcasts/broadcasts.log</code>, with no <code>grep</code> in the way.</p>
<p class="tip">Leave this open in one tab, then click around the app, ship an order or dispatch some jobs in another.</p>
<div class="stats four">
  <div class="card"><div class="stat c-requests" id="n-requests">0</div>requests</div>
  <div class="card"><div class="stat c-queue" id="n-queue">0</div>job updates</div>
  <div class="card"><div class="stat c-events" id="n-events">0</div>events &amp; listeners</div>
  <div class="card"><div class="stat c-artisan" id="n-artisan">0</div>commands</div>
</div>
<table class="live">
  <thead><tr><th>Time</th><th>Channel</th><th>Event</th><th>Details</th></tr></thead>
  <tbody id="feed"><tr><td colspan="4" class="muted">Connecting&hellip;</td></tr></tbody>
</table>
<script>
  const feed = document.getElementById('feed');
  const details = {
    RequestHandled:   (d) => `${d.method} ${d.path} → ${d.status} in ${d.ms}ms (PID ${d.pid})`,
    JobQueued:        (d) => `${d.job} ${d.args}`,
    JobProcessing:    (d) => `${d.job} on worker ${d.worker} (PID ${d.pid})`,
    JobProcessed:     (d) => `${d.job} on worker ${d.worker}, ${d.ms}ms`,
    JobFailed:        (d) => `${d.job} on worker ${d.worker}, exit ${d.exit}`,
    JobsRetried:      (d) => `${d.count} job(s) back on the queue`,
    EventDispatched:  (d) => `${d.event} ${d.payload} → kill -USR1`,
    ListenerHandled:  (d) => `${d.listener} handled ${d.event} (PID ${d.pid})`,
    CommandFinished:  (d) => `./artisan ${d.command} (${d.source}), exit ${d.exit}`,
    OrderShipped:     (d) => JSON.stringify(d),
  };
  const source = new EventSource('/broadcasting/pulse');
  source.onopen = () => { if (feed.querySelector('.muted')) feed.innerHTML = ''; };
  source.addEventListener('pulse', (e) => {
    const p = JSON.parse(e.data);
    const n = document.getElementById('n-' + p.channel);
    if (n) n.textContent = +n.textContent + 1;
    const tr = feed.insertRow(0);
    tr.className = 'fresh';
    [new Date().toLocaleTimeString(), p.channel, p.event, (details[p.event] || JSON.stringify)(p.data)]
      .forEach((text, i) => { const td = tr.insertCell(); td.textContent = text; if (i === 1) td.className = 'chan c-' + p.channel; });
    while (feed.rows.length > 100) feed.deleteRow(-1);
  });
</script>
HTML
