# shellcheck shell=bash
cat <<HTML
<h1>405</h1>
<p>The <code>$(e "$REQUEST_METHOD")</code> method is not supported for <code>$(e "$REQUEST_PATH")</code>.</p>
HTML
