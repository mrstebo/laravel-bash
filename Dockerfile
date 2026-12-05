FROM debian:bookworm-slim

# GNU userland, not BusyBox: Laravel Bash relies on GNU flags (sort -t, grep --line-buffered, stdbuf, tail -F).
# tini is PID 1: it passes SIGTERM on to ./artisan dev and reaps the processes socat forks.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash coreutils procps util-linux bsdextrautils socat sqlite3 postgresql-client jq curl ca-certificates bats shellcheck tini \
 && rm -rf /var/lib/apt/lists/*

ENV LANG=C.UTF-8
WORKDIR /var/www/html

# Locally, compose mounts the project over this. In production, the image is the app.
COPY . .

EXPOSE 8000

# -s: still reap orphans when compose's init: true has already made something else PID 1.
ENTRYPOINT ["tini", "-s", "--"]
CMD ["./artisan", "dev"]
