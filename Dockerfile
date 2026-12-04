FROM debian:bookworm-slim

# GNU userland, not BusyBox: Laravel Bash relies on GNU flags (sort -t, grep --line-buffered, stdbuf, tail -F).
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      bash coreutils procps util-linux bsdextrautils socat sqlite3 postgresql-client jq curl ca-certificates bats shellcheck \
 && rm -rf /var/lib/apt/lists/*

ENV LANG=C.UTF-8
WORKDIR /var/www/html
EXPOSE 8000

CMD ["./artisan", "serve"]
