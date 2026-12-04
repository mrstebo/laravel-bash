# shellcheck shell=bash
cat <<HTML
<h1>404</h1>
<p>Not Found. No route matched <code>$(e "$REQUEST_PATH")</code>.</p>
HTML
