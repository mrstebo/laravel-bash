# shellcheck shell=bash
# Concurrency::run task1 task2 task3
#
# Each task is a function, run in its own child process with &. Children can't set their parent's
# variables, so each one writes its result to a file in a private mktemp folder. The results come
# back in order, separated by NUL bytes, for `mapfile -d ''` to split.

Concurrency::run() {
  local dir task pid i=0 j
  local -a pids=()
  dir=$(mktemp -d)
  for task in "$@"; do
    "$task" > "$dir/$i" &
    pids+=("$!")
    i=$((i + 1))
  done
  for pid in "${pids[@]}"; do
    if ! wait "$pid"; then        # a failed task is a thrown exception
      rm -rf "$dir"
      return 1
    fi
  done
  for ((j = 0; j < i; j++)); do
    cat "$dir/$j"
    printf '\0'
  done
  rm -rf "$dir"
}
