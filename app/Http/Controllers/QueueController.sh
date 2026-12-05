# shellcheck shell=bash
# The queue playground. Every button drops job files into storage/queue/pending/, and the workers
# started by ./artisan dev race to mv them. The page watches it all on the queue channel.

QueueController::index() {
  local -a pending processing failed
  local processes
  processes=$(pgrep -fc 'artisan queue:work' || true)   # the supervisor, plus its workers
  pending=("$QUEUE_PATH"/pending/*.job)
  processing=("$QUEUE_PATH"/processing/*.job)
  failed=("$QUEUE_PATH"/failed/*.job)
  view playground.queues title="Queues" \
    pending="${#pending[@]}" processing="${#processing[@]}" failed="${#failed[@]}" \
    workers=$(( processes > 0 ? processes - 1 : 0 ))
}

# A podcast that isn't corrupt: every seventh one is.
QueueController::podcast_id() {
  local id=$(( RANDOM % 98 + 1 ))
  (( id % 7 )) || id=$(( id + 1 ))
  echo "$id"
}

QueueController::store() {
  case $1 in
    podcast) dispatch ProcessPodcast "$(QueueController::podcast_id)" ;;
    batch)   for _ in {1..8}; do dispatch ProcessPodcast "$(QueueController::podcast_id)"; done ;;
    corrupt) dispatch ProcessPodcast $(( (RANDOM % 14 + 1) * 7 )) ;;
    retry)   artisan::queue_retry ;;
    *)       abort 404 ;;
  esac > /dev/null
  status 204   # the form posts to a hidden iframe, so there's nothing to show
}
