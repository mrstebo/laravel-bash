# shellcheck shell=bash
cat <<HTML
<h1>429</h1>
<p>Too Many Requests. Try again in $(e "${RESPONSE_HEADERS[retry-after]:-a few} seconds").</p>
HTML
