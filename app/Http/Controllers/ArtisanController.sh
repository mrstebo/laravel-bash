# shellcheck shell=bash
# The Artisan playground. A request runs a real ./artisan process, then broadcasts what it printed.
# Only commands on this list can be run: a web page that runs any command is called a backdoor.

ARTISAN_COMMANDS=(inspire about route:list horizon queue:failed schedule:list)

ArtisanController::index() {
  view playground.artisan title="Artisan"
}

ArtisanController::store() {
  local command=$1 output code=0 started=$EPOCHREALTIME ms
  [[ " ${ARTISAN_COMMANDS[*]} " == *" $command "* ]] || abort 404
  # 3>&- : the command doesn't need the socket.
  output=$(./artisan "$command" 2>&1 3>&- | artisan::plain) || code=$?
  ms=$(( (${EPOCHREALTIME/./} - ${started/./}) / 1000 ))
  broadcast artisan CommandFinished "$(json command="$command" source=web exit="$code" ms="$ms" pid="$$" output="$output")"
  status 204
}
