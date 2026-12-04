# shellcheck shell=bash
# Every seventh podcast is corrupt, so there's always something in failed/.

ProcessPodcast::handle() {
  local id=$1
  sleep 1
  if (( id % 7 == 0 )); then
    echo "Podcast $id is corrupt." >&2
    return 1
  fi
  printf '%s\t%s\n' "$id" "$BASHPID" >> storage/logs/podcasts.tsv
  Log::info "Processed podcast $id"
}
