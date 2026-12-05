# Release Notes

## Introduction

Laravel Bash is the newest member of the Laravel family, after PHP, [Rust](https://laravel.com/blog/introducing-laravel-for-rust) and [Go](https://laravel.com/blog/introducing-laravel-for-go). It runs on the shell that is already installed on every server you have ever deployed to.

> [!WARNING]
> Laravel Bash is satire. It is not affiliated with or endorsed by Laravel. Everything in these docs really works, which is the worrying part.

## Versioning Scheme

Laravel Bash follows [Semantic Versioning](https://semver.org). Major releases will ship once quoting has been solved, so the current release is `0.x` and is likely to remain so.

## Support Policy

| Version | Bash | Released | Bug Fixes Until |
|---|---|---|---|
| 0.x | 5.1 or later | 21 December 2026 | Whenever someone opens an issue |

Bash 5.1 is the minimum because Laravel Bash uses `wait -n -p`, which arrived in 5.1. macOS ships Bash 3.2 from 2007, so on a Mac you'll want [Sail](/docs/sail).

## Laravel Bash 0.x

### Every request is a process

`./artisan serve` doesn't serve anything itself. It asks `socat` to listen on port 8000 and fork a new copy of `bootstrap/handle` for every connection. Nothing is shared between requests, like PHP since 1995. Read more in the [request lifecycle](/docs/lifecycle).

### Eloquent pipelines

Models run SQL, and everything after that is a pipeline of small programs over tab-separated text:

```bash
Post::all | where status = published | orderBy votes desc | take 3
```

Read more in the [Eloquent documentation](/docs/eloquent).

### Queues, events and broadcasting

Jobs are files that workers claim with `mv`. Events are `kill -USR1`. Broadcasting is `tail -F` streamed as Server-Sent Events. All of them can be watched live in the [playground](/queues).

### ./artisan dev

One command starts the server, four queue workers, the event listener, the scheduler and the log, and stops them all when one of them stops.

### Upgrading from PHP

There is no upgrade path from Laravel PHP. There is barely an upgrade path from Laravel Bash.
