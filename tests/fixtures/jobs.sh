# shellcheck shell=bash
# Jobs used by the queue tests.

CountJob::handle() {
  sleep 0.2
  echo "$1" >> "$PODCAST_LOG"
}

FailJob::handle() {
  return 3
}
