# Routing

## Basic Routing

The most basic Laravel Bash routes accept a method, a URI and the name of a function, which is a very simple and expressive way of defining routes and behaviour without complicated routing configuration files:

```bash
route GET /greeting greeting

greeting() {
  echo 'Hello World'
}
```

### The Default Route Files

All routes are defined in `routes/web.sh`, which is sourced when the framework boots. Because every request is a new process, it's sourced for every request too. Route caching is not available, and also not needed, because there is nothing to cache it in.

### Available Router Methods

```bash
route GET    /posts        PostController::index
route POST   /posts        PostController::store
route PUT    /posts/{post} PostController::update
route DELETE /posts/{post} PostController::destroy
```

## Route Parameters

### Required Parameters

Parameters are wrapped in braces, and passed to your function as arguments, in order:

```bash
route GET /posts/{post}/comments/{comment} show_comment

show_comment() {
  local post=$1 comment=$2
  echo "Post $post, comment $comment"
}
```

> [!NOTE]
> ShellCheck will tell you that `{post}` looks like brace expansion. It isn't: Bash only expands braces that contain a comma or a range, like `{a,b}` or `{1..3}`.

### How matching works

`route` turns each `{param}` into the regex `([^/]+)` and stores the result. For each request, `router::dispatch` tries them in order with `[[ =~ ]]`, which puts the captured groups in `BASH_REMATCH`:

```bash
if [[ $REQUEST_PATH =~ ${ROUTE_REGEXES[i]} ]]; then
  "${ROUTE_ACTIONS[i]}" "${BASH_REMATCH[@]:1}"
fi
```

If the path matches but the method doesn't, the response is a `405`. If nothing matches, it's a `404`.

## Controllers as functions

Bash allows `::` in function names, so controllers keep their Laravel names with no extra work:

```bash
route GET /posts/{post} PostController::show
```

See [Controllers](/docs/controllers).

## Listing Your Routes

```bash
./sail artisan route:list
```

```text
  GET    / ........................................... welcome
  GET    /examples ................................... examples
  GET    /dashboard .................................. DashboardController::index
  GET    /posts ...................................... PostController::index
  GET    /posts/create ............................... PostController::create
  POST   /posts ...................................... PostController::store
  GET    /posts/{post} ............................... PostController::show
```

## Not available

Named routes, middleware, route groups, model binding and signed URLs. Pull requests are welcome, but they will need to be written in Bash.
