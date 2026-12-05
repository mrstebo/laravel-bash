# Eloquent: Getting Started

## Introduction

Laravel includes Eloquent, an object-relational mapper. Laravel Bash includes Eloquent, a text-relational pipeline. A model runs SQL, and everything after that is small programs passing tab-separated text to each other, with a header row at the top:

```bash
Post::all | where status = published | orderBy votes desc | take 3
```

## Defining Models

```bash
# app/Models/Post.sh
model Post posts
```

`model` defines `Post::all`, `Post::find`, `Post::count`, `Post::create` and `Post::table` with `eval`. Generate one with `./sail artisan make:model Post`.

## Retrieving Models

```bash
Post::all                  # every row, ordered by id
Post::find 1 || abort 404  # one row, or exit code 1
Post::count                # a number
```

## Building Queries

Every helper reads rows on stdin and writes rows on stdout, so they chain with `|` in any order:

| Helper | Example | Built with |
|---|---|---|
| `where` | `where votes '>' 100` | `awk` |
| `orderBy` | `orderBy votes desc` | `sort -t $'\t' -k` |
| `take` | `take 3` | `head` |
| `skip` | `skip 10` | `tail -n +` |
| `first` | `first` | `head` |
| `only` | `only id title` | `awk` |
| `pluck` | `pluck title` | `cut -f` |
| `count` | `count` | `wc -l` |
| `withCount` | `withCount comments` | `uniq -c` and `join` |
| `table` | `table` | `column -t` |
| `toJson` | `toJson` | `jq` |

```text
> Post::all | where status = published | only id title votes | take 3 | table
id  title                                   votes
1   Introducing Laravel Bash                342
2   Why every request gets its own process  128
3   Eloquent is a pipeline                  256
```

### where

`where` is a short `awk` program. It finds the column's number in the header row, then compares that field on every other row. `=` and `!=` compare text; `>`, `<`, `>=` and `<=` compare numbers; `like` is a case-insensitive substring.

```bash
Post::all | where title like bash
```

> [!NOTE]
> Quote `'>'` and `'<'`. Unquoted, they're redirections, and Bash will create a file called `100` in your project.

### orderBy

`orderBy` takes the header off with `read`, then hands the rest to `sort`. If the first value looks like a number, it adds `-g` to sort numerically, so `9` comes before `10`. `-s` keeps rows with equal values in their original order.

### Why there's no select

The helper that keeps only some columns is called `only`, because `select` is a Bash keyword: it builds numbered menus.

## Lazy Collections

Laravel's lazy collections only load what they need. In Laravel Bash, every query is lazy, thanks to `SIGPIPE`:

```bash
Post::all | where status = published | take 3
```

`take 3` is `head -n 4` (the header, then three rows). After four lines, `head` exits. The next time `awk` writes to the pipe, nobody is reading it, and the kernel sends `awk` a `SIGPIPE`, which ends it. The same happens to `sqlite3` behind it. The rest of the table is never read.

## Inserting Models

```bash
id=$(Post::create title="Hello" body="World" status=draft)
```
