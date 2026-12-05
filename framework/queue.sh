# shellcheck shell=bash
# Queues. The driver is the filesystem, and the lock is mv.
#
#   storage/queue/pending/      jobs waiting to run
#   storage/queue/processing/   jobs a worker has claimed
#   storage/queue/failed/       jobs that failed or timed out
#
# A rename within one filesystem is a single rename(2) system call: it happens completely or
# not at all. When several workers try to mv the same job into processing/, exactly one wins.

export QUEUE_PATH=${QUEUE_PATH:-storage/queue}

# dispatch ProcessPodcast 42
dispatch() {
  local job=$1 tmp id
  shift
  # Microseconds since the epoch first, so the folder sorts oldest first (first in, first out).
  printf -v id '%s-%s-%05d' "${EPOCHREALTIME/./}" "$BASHPID" "$RANDOM"
  # Write somewhere else first, then mv it in, so a worker never sees a half-written job.
  tmp=$(mktemp "$QUEUE_PATH/.dispatch.XXXXXX")
  printf '%q' "$job" > "$tmp"
  (( $# )) && printf ' %q' "$@" >> "$tmp"
  echo >> "$tmp"
  mv "$tmp" "$QUEUE_PATH/pending/$id.job"
  Log::info "Dispatched [$job] as $id"
  broadcast queue JobQueued "$(json id="$id" job="$job" args="$*")"
  printf '%s\n' "$id"
}

queue::status_line() {
  local worker=$1 job=$2 status=$3 colour=$4 dots
  printf -v dots '%*s' $(( 52 - ${#job} - ${#status} )) ''
  printf '  %(%F %T)T \e[90mworker %s\e[0m %s \e[90m%s\e[0m \e[%sm%s\e[0m\n' -1 "$worker" "$job" "${dots// /.}" "$colour" "$status"
}

# Run one claimed job in its own process, under timeout.
queue::run() {
  local worker=$1 file=$2 name id job started ms code=0
  name=${file##*/} id=${name%.job}
  read -r job < "$file"
  started=$EPOCHREALTIME
  broadcast queue JobProcessing "$(json id="$id" job="$job" worker="$worker" pid="$BASHPID")"
  timeout "${QUEUE_JOB_TIMEOUT:-60}" ./artisan queue:handle "$file" 2>> storage/logs/laravel.log || code=$?
  ms=$(( (${EPOCHREALTIME/./} - ${started/./}) / 1000 ))
  if (( code == 0 )); then
    rm -f "$file"
    broadcast queue JobProcessed "$(json id="$id" job="$job" worker="$worker" ms="$ms")"
    queue::status_line "$worker" "$job" "${ms}ms DONE" 32
  else
    mv "$file" "$QUEUE_PATH/failed/${name%.job}.exit-$code.job"
    if (( code == 124 )); then
      Log::error "Job [$job] timed out"   # timeout exits with 124
    else
      Log::error "Job [$job] failed with exit code $code"
    fi
    broadcast queue JobFailed "$(json id="$id" job="$job" worker="$worker" ms="$ms" exit="$code")"
    queue::status_line "$worker" "$job" "${ms}ms FAIL" 31
  fi
}

# One worker: claim jobs with mv until told to stop.
queue::worker() {
  local worker=$1 file claimed
  trap 'exit 0' TERM INT
  while :; do
    for file in "$QUEUE_PATH"/pending/*.job; do
      claimed="$QUEUE_PATH/processing/${file##*/}"
      mv "$file" "$claimed" 2> /dev/null || continue   # another worker got there first
      queue::run "$worker" "$claimed"
    done
    sleep "${QUEUE_WORKER_SLEEP:-0.5}"
  done
}

# ./artisan queue:handle <file>: the child process that actually runs a job.
artisan::queue_handle() {
  local -a args
  eval "args=($(< "$1"))"   # the job was written with printf %q, so this is safe to eval
  "${args[0]}::handle" "${args[@]:1}"
}

# ./artisan queue:work --workers=4
# Starts the workers in the background, then supervises them with wait -n: as soon as any
# worker exits, start a replacement. wait -p (Bash 5.1) tells us which one it was.
artisan::queue_work() {
  local workers=1 i pid
  local -A worker_of=()
  [[ ${1:-} == --workers=* ]] && workers=${1#--workers=}

  printf '\n   \e[30;46m INFO \e[0m Processing jobs from the [default] queue with %s worker(s).\n\n' "$workers"
  trap 'kill "${!worker_of[@]}" 2> /dev/null; wait; exit 0' INT TERM

  for ((i = 1; i <= workers; i++)); do
    queue::worker "$i" &
    worker_of[$!]=$i
  done

  while :; do
    wait -n -p pid || true
    [[ -n ${pid:-} && -n ${worker_of[$pid]:-} ]] || continue
    i=${worker_of[$pid]}
    unset "worker_of[$pid]"
    Log::warning "Worker $i (PID $pid) exited. Starting a replacement."
    queue::worker "$i" &
    worker_of[$!]=$i
  done
}

artisan::queue_failed() {
  local file
  echo
  for file in "$QUEUE_PATH"/failed/*.job; do
    artisan::line "$(basename "$file")" "$(< "$file")"
  done
  echo
}

artisan::queue_retry() {
  local file count=0
  for file in "$QUEUE_PATH"/failed/*.job; do
    mv "$file" "$QUEUE_PATH/pending/$(basename "${file%%.exit-*}").job"
    count=$((count + 1))
  done
  broadcast queue JobsRetried "$(json count="$count")"
  artisan::info "Pushed $count failed job(s) back onto the queue."
}

# Horizon: which workers are running, and how many jobs are in each folder.
artisan::horizon() {
  local -a pending processing failed
  pending=("$QUEUE_PATH"/pending/*.job)
  processing=("$QUEUE_PATH"/processing/*.job)
  failed=("$QUEUE_PATH"/failed/*.job)
  printf '\n  \e[32mWorkers\e[0m (pgrep -af queue:work)\n'
  pgrep -af 'artisan queue:work' | sed 's/^/  /' || echo '  None running.'
  printf '\n  \e[32mJobs\e[0m\n'
  artisan::line "Pending" "${#pending[@]}"
  artisan::line "Processing" "${#processing[@]}"
  artisan::line "Failed" "${#failed[@]}"
  echo
}
