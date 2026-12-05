# shellcheck shell=bash
printf '%s\n' '<h1>Artisan</h1>' \
  '<p>Each button runs a real <code>./artisan</code> process inside the request, takes the colours out with <code>sed</code>, and broadcasts what it printed on the <code>artisan</code> channel. The scheduler broadcasts here too: it runs <code>inspire</code> every minute.</p>' \
  '<div class="card actions">'
for command in "${ARTISAN_COMMANDS[@]}"; do
  printf '  <form method="post" action="/artisan/%s" target="sink"><button>%s</button></form>\n' "$command" "$command"
done
cat <<'HTML'
</div>
<iframe name="sink" hidden></iframe>
<p class="tip">Open this page in another tab: whatever runs in one shows up in both.</p>
<h2>Live on the <code>artisan</code> channel</h2>
<pre class="terminal" id="terminal">Connecting&hellip;</pre>
<script>
  const term = document.getElementById('terminal');
  const source = new EventSource('/broadcasting/artisan');
  source.onopen = () => { term.textContent = 'Waiting for a command. Press a button above, or wait for the scheduler.\n'; };
  source.addEventListener('CommandFinished', (e) => {
    const d = JSON.parse(e.data);
    const cmd = document.createElement('span'); cmd.className = 'cmd'; cmd.textContent = '\n$ ./artisan ' + d.command;
    const meta = document.createElement('span'); meta.className = 'meta';
    meta.textContent = '   # ' + (d.source === 'schedule' ? 'from the scheduler' : 'from a request, PID ' + d.pid + ', ' + d.ms + 'ms') + ', exit ' + d.exit + '\n';
    term.append(cmd, meta, d.output.replace(/^\n+/, '') + '\n');
    term.scrollTop = term.scrollHeight;
  });
</script>
HTML
