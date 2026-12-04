# shellcheck shell=bash disable=SC2154
if [[ ${APP_DEBUG:-false} == true ]]; then
  cat <<HTML
<h1>Whoops</h1>
<p>The command <code>$(e "${command:-}")</code> exited with code <code>${code:-1}</code>.</p>
<h2>Stack trace (from <code>caller</code>)</h2>
<pre>$(e "${trace:-}")</pre>
HTML
else
  echo "<h1>500</h1><p>Server Error</p>"
fi
