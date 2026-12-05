# Laravel Bash

**The PHP framework for web artisans, now without the PHP.**

Laravel already runs on [Rust](https://laravel.com/blog/introducing-laravel-for-rust) and [Go](https://laravel.com/blog/introducing-laravel-for-go). Laravel Bash brings it to the shell that's already on every server you've ever deployed to: routing, controllers, Eloquent, Blade, validation, concurrency, queues, events, broadcasting and task scheduling, built from small Linux programs passing messages to each other.

> **This is satire.** Laravel Bash is not affiliated with or endorsed by Laravel. Everything in it really works, though. Read the announcement: [Introducing Laravel Bash](https://www.mrstebo.co.uk/introducing-laravel-bash/).

**Try it:** [http--web--dxfbq7phqghm.code.run](https://http--web--dxfbq7phqghm.code.run). It runs on [Northflank](https://northflank.com), from `northflank.json`, and starts again with fresh data every hour. See [Deployment](docs/deployment.md).

## Getting started

Laravel Bash is in **Alpha** (`./artisan --version`). It needs Bash 5. macOS ships Bash 3.2, so it runs in Docker with Sail:

```bash
git clone https://github.com/mrstebo/laravel-bash.git
cd laravel-bash
cp .env.example .env
./sail up -d
./sail artisan migrate --seed
```

Then open [localhost:8000](http://localhost:8000). The container runs `./artisan dev`, which starts the web server, four queue workers, the event listener, the scheduler and a `tail -F` of the log, all in one terminal.

## Things to try

| Page | What it shows |
|---|---|
| [/](http://localhost:8000) | The home page, styled like laravel.com, with numbers counted live by the process that rendered it |
| [/examples](http://localhost:8000/examples) | Every example below, with the programs each one is made of |
| [/docs](http://localhost:8000/docs) | The documentation, styled like Laravel's, written in Markdown and rendered by `awk` |
| [/queues](http://localhost:8000/queues) | Buttons that dispatch jobs, and four workers racing to `mv` them, live |
| [/artisan](http://localhost:8000/artisan) | Buttons that run Artisan commands, with the output broadcast to every tab |
| [/pulse](http://localhost:8000/pulse) | Every request, job, event and command, as it happens |
| [/orders](http://localhost:8000/orders) | An event fired with `kill -USR1`, broadcast over Server-Sent Events |
| [/dashboard](http://localhost:8000/dashboard) | Three one-second tasks in one second, with `Concurrency::run` |

The live pages use Server-Sent Events, so open them in more than one tab.

To run the pieces separately, in other terminals:

```bash
./sail artisan queue:work --workers=4   # queue workers
./sail artisan event:listen             # event listeners
./sail artisan schedule:work            # the scheduler
./sail artisan tinker                   # a REPL
```

## How it works

Every feature is one of the channels Unix gives every process, wearing a Laravel costume.

| Laravel | Laravel Bash | Built with |
|---|---|---|
| `php artisan serve` | One process per request | `socat TCP-LISTEN:8000,fork EXEC:bootstrap/handle` |
| `composer run dev` | `./artisan dev` | `&`, process substitution, `wait -n` |
| HTTP kernel | Request on stdin, response on stdout | `read -r`, `read -N`, file descriptors 3 and 4 |
| Routing | `route GET /posts/{post} PostController::show` | `[[ =~ ]]` and `BASH_REMATCH` |
| Exception handler | `trap ERR`, with a stack trace from `caller` | `set -Eeuo pipefail` |
| Eloquent | `Post::all \| where status = published \| orderBy votes desc \| take 3` | `sqlite3` or `psql`, then `awk`, `sort`, `head`, `cut` |
| `withCount` | A `LEFT JOIN … GROUP BY` on plain text | `uniq -c` and `join` |
| Migrations | SQL with a tiny grammar (`{{increments}}`) | `sed` |
| Blade | Heredocs, escaped with `e` | parameter expansion |
| Validation | `validate title "required\|min:3\|max:80"` | `${#value}` and `[[ =~ ]]` |
| `Concurrency::run` | Child processes and result files | `&`, `wait`, `mktemp`, NUL separators |
| Queues | Job files moved between folders | atomic `mv`, `timeout` |
| `queue:work --workers=4` | A supervised pool of workers | `&` and `wait -n -p` |
| Horizon | Who's running, and how many jobs | `pgrep -af` |
| Pulse | A live feed of everything | one log file, streamed unfiltered |
| Events | `event OrderShipped order_id=1` | `pkill -USR1`, `trap`, a log file |
| Broadcasting | Server-Sent Events | `tail -F`, `grep --line-buffered` |
| Scheduler | `schedule inspire everyMinute` | cron, or `sleep` to the minute; `flock -n` |
| Logging | `Log::info` | `printf '%(%F %T)T'` |
| Pail | `./artisan dev`'s log pane | `tail -F` |
| The docs | Markdown in `docs/`, at `/docs` | `awk`, and `grep --color` for search |
| `dd()` | `ddd` (`dd` already exists) | `declare -p` |
| Tinker | Bash with the framework loaded | `bash --rcfile` |
| Larastan / Pest | `./sail test` | `shellcheck` and `bats` |
| Sail | `./sail` | `docker compose` |

## Databases

SQLite is the default, like Laravel 11 and later. To use Postgres, set `DB_CONNECTION=pgsql` in `.env`, or for one command:

```bash
DB_CONNECTION=pgsql ./sail artisan migrate --seed
```

## Testing

```bash
./sail test
```

It runs shellcheck over every script, then the [bats](https://github.com/bats-core/bats-core) suite. CI also migrates and queries both databases.

## Known limitations

- Fields can't contain tabs or newlines, because those are the separators. They become spaces on save.
- There's no CSRF protection, no sessions and no cookies.
- Every request is a new process, plus a few dozen more for the pipeline.
- Signals carry no data.
- Quoting.

## License

Laravel Bash is open-sourced software licensed under the [MIT license](LICENSE).
