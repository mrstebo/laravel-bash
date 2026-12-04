#!/usr/bin/env bats
load test_helper

@test "four workers run twenty jobs exactly once" {
  export PODCAST_LOG="$BATS_TEST_TMPDIR/podcasts.tsv"
  for i in {1..20}; do dispatch CountJob "$i" > /dev/null; done
  [[ $(find "$QUEUE_PATH/pending" -name '*.job' | wc -l) -eq 20 ]]

  # Close fd 3, or bats waits for the workers to exit before finishing the test.
  ./artisan queue:work --workers=4 > /dev/null 2>&1 3>&- &
  supervisor=$!
  for _ in {1..40}; do
    [[ -z $(find "$QUEUE_PATH/pending" "$QUEUE_PATH/processing" -name '*.job') ]] && break
    sleep 0.25
  done
  # TERM, not INT: background jobs in a non-interactive shell start with SIGINT ignored, and a
  # signal that was ignored on entry can't be trapped, so kill -INT would do nothing at all.
  kill -TERM "$supervisor"; wait "$supervisor" || true

  [[ $(wc -l < "$PODCAST_LOG") -eq 20 ]]
  [[ $(sort -u "$PODCAST_LOG" | wc -l) -eq 20 ]]
}

@test "failed jobs go to failed/ with their exit code" {
  dispatch FailJob > /dev/null
  run queue::run 1 "$(find "$QUEUE_PATH/pending" -name '*.job')"
  [[ -n $(find "$QUEUE_PATH/failed" -name '*.exit-3.job') ]]
}
