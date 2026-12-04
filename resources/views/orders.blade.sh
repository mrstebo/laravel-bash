# shellcheck shell=bash
cat <<'HTML'
<h1>Orders</h1>
<p>Shipping an order fires <code>event OrderShipped</code>. The listener hears about it through <code>kill -USR1</code>, and this page hears about it through Server-Sent Events from <code>tail -F</code>.</p>
<div class="card">
  <form method="post" action="/orders/1/ship" target="ship" style="display:inline"><button>Ship order #1</button></form>
  <form method="post" action="/orders/2/ship" target="ship" style="display:inline"><button>Ship order #2</button></form>
  <form method="post" action="/orders/3/ship" target="ship" style="display:inline"><button>Ship order #3</button></form>
</div>
<iframe name="ship" hidden></iframe>
<h2>Live on the <code>orders</code> channel</h2>
<pre id="events">Connecting&hellip;
</pre>
<script>
  // The one piece of JavaScript in Laravel Bash. Browsers insist.
  const log = document.getElementById('events');
  const source = new EventSource('/broadcasting/orders');
  source.onopen = () => { log.textContent = 'Connected. Ship an order above.\n'; };
  source.addEventListener('OrderShipped', (e) => {
    log.textContent += `${new Date().toLocaleTimeString()}  OrderShipped  ${e.data}\n`;
  });
</script>
HTML
