# Deployment

## Introduction

When you're ready to deploy your Laravel Bash application to production, there are some important things you can do to make sure it runs as efficiently as possible. There aren't many, because there isn't much of it.

## Server Requirements

The image in the `Dockerfile` has everything: Bash 5, the GNU tools, `socat`, `sqlite3`, `jq` and [tini](https://github.com/krallin/tini). Whatever runs it needs to give the app:

- **One long-running container.** `./artisan dev` starts the server, the queue workers, the event listener and the scheduler, and keeps them running.
- **A disk that survives restarts**, mounted at `storage/`. The database, the queue folders and the broadcast log all live there.
- **Exactly one instance.** Queue workers claim jobs with `mv`, events wake the listener with `pkill`, and broadcasts follow a file with `tail -F`. All of that assumes one machine. A second instance would have its own disk and its own processes, and neither would know about the other.
- **Responses that stream**, for [broadcasting](/docs/broadcasting).
- **A health check**, which `/up` answers.

## The Image

Locally, compose mounts the project into the container. In production, the image is the app, so the `Dockerfile` copies it in, and `.dockerignore` leaves out `.git`, `.env`, the local database and everything in `storage/`.

`tini` is PID 1. It passes `SIGTERM` on to `./artisan dev`, which stops the others and exits, and it reaps the processes `socat` forks for each request:

```dockerfile
ENTRYPOINT ["tini", "-s", "--"]
CMD ["./artisan", "dev"]
```

When `./artisan dev` starts, it makes any `storage/` folders that are missing. A new, empty volume hides the folders the image came with. If there's no database yet, it runs `migrate --seed` before anything else starts.

## Configuration

There's no `.env` in production. Set real environment variables instead:

```bash
APP_ENV=production
APP_DEBUG=false                                # error pages without the stack trace
DB_SQLITE_PATH=storage/database.sqlite         # on the volume, with everything else
TRUSTED_PROXY_HEADER=X-Envoy-External-Address  # see Rate Limiting in the routing docs
MAX_CHILDREN=32                                # requests at once; the rest wait to be accepted
APP_DEMO=true                                  # run demo:reset every hour
```

`MAX_CHILDREN` goes to `socat` as `max-children`. Each open Server-Sent Events stream holds one until its tab closes, so leave room for them.

## Health Checks

Like Laravel, Laravel Bash has a health route at `/up`. It answers `200 Application up` when the database does, and `500` when it doesn't.

## Streaming Through a Proxy

Proxies close connections that go quiet. Broadcasting streams send a `: ping` comment line after 15 seconds without an event, which browsers ignore. Set `BROADCAST_HEARTBEAT` to change the interval.

## Northflank

The repository has a [Northflank](https://northflank.com) template in `northflank.json`. It creates a project, a combined service that builds the `Dockerfile` on every push to `main`, and a 1 GB SSD volume at `storage/`. The service uses the `recreate` deployment strategy: a volume can only be mounted by one container at a time, so the old container has to stop before the new one starts.

With GitOps switched on for the template, Northflank reads the template from the repository and runs it again whenever `northflank.json` changes on `main`. There's no deploy pipeline.
