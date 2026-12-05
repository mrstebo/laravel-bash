# shellcheck shell=bash disable=SC2154
cat <<HTML
<h1>Queues</h1>
<p>Each button writes a job file into <code>storage/queue/pending/</code>. The ${workers} workers started by <code>./artisan dev</code> race to <code>mv</code> it into <code>processing/</code>, and exactly one wins. Every seventh podcast is corrupt, so it ends up in <code>failed/</code>.</p>
<div class="card actions">
  <form method="post" action="/queues/podcast" target="sink"><button>Dispatch a podcast</button></form>
  <form method="post" action="/queues/batch" target="sink"><button>Dispatch 8 podcasts</button></form>
  <form method="post" action="/queues/corrupt" target="sink"><button class="ghost">Dispatch a corrupt podcast</button></form>
  <form method="post" action="/queues/retry" target="sink"><button class="ghost">Retry failed jobs</button></form>
</div>
<iframe name="sink" hidden></iframe>
<p class="tip">Open this page in another tab and press a button: both tabs update, because both are following the same file with <code>tail -F</code>.</p>
<div class="stats four">
  <div class="card"><div class="stat" id="pending">${pending}</div>pending</div>
  <div class="card"><div class="stat" id="running">${processing}</div>running</div>
  <div class="card"><div class="stat" id="done">0</div>done</div>
  <div class="card"><div class="stat" id="failed">${failed}</div>failed</div>
</div>
<h2>Live on the <code>queue</code> channel</h2>
<table class="live">
  <thead><tr><th>Job file</th><th>Job</th><th>Worker</th><th>Status</th><th>Time</th></tr></thead>
  <tbody id="jobs"><tr><td colspan="5" class="muted">Connecting&hellip;</td></tr></tbody>
</table>
HTML
cat <<'HTML'
<script>
  const rows = document.getElementById('jobs');
  const count = (id, by) => { const el = document.getElementById(id); el.textContent = Math.max(0, +el.textContent + by); };
  const row = (id) => {
    let tr = document.getElementById('job-' + id);
    if (!tr) {
      tr = document.createElement('tr');
      tr.id = 'job-' + id;
      tr.innerHTML = '<td></td><td></td><td></td><td></td><td></td>';
      tr.cells[0].textContent = id.slice(-14) + '.job';
      rows.prepend(tr);
      while (rows.rows.length > 40) rows.lastElementChild.remove();
    }
    tr.classList.remove('fresh'); void tr.offsetWidth; tr.classList.add('fresh');
    return tr;
  };
  const show = (d, status, extra) => {
    const tr = row(d.id);
    tr.cells[1].textContent = d.args === undefined ? d.job : d.job + ' ' + d.args;   // a worker sends the whole job line
    if (d.worker) tr.cells[2].textContent = 'worker ' + d.worker + (d.pid ? ' (PID ' + d.pid + ')' : '');
    tr.cells[3].textContent = status; tr.cells[3].className = 's-' + status;
    tr.cells[4].textContent = extra || '';
  };
  const source = new EventSource('/broadcasting/queue');
  source.onopen = () => { if (rows.querySelector('.muted')) rows.innerHTML = ''; };
  source.addEventListener('JobQueued',     (e) => { const d = JSON.parse(e.data); show(d, 'queued'); count('pending', 1); });
  source.addEventListener('JobProcessing', (e) => { const d = JSON.parse(e.data); show(d, 'running'); count('pending', -1); count('running', 1); });
  source.addEventListener('JobProcessed',  (e) => { const d = JSON.parse(e.data); show(d, 'done', d.ms + 'ms'); count('running', -1); count('done', 1); });
  source.addEventListener('JobFailed',     (e) => { const d = JSON.parse(e.data); show(d, 'failed', d.ms + 'ms, exit ' + d.exit); count('running', -1); count('failed', 1); });
  source.addEventListener('JobsRetried',   (e) => { const d = JSON.parse(e.data); count('failed', -d.count); });
</script>
HTML
