# shellcheck shell=bash
# Web routes. Bash allows :: in function names, so controllers keep their Laravel names.

route GET  /                       welcome
route GET  /dashboard              DashboardController::index
route GET  /posts                  PostController::index
route GET  /posts/create           PostController::create
route POST /posts                  PostController::store
route GET  /posts/{post}           PostController::show
route GET  /orders                 OrderController::index
route POST /orders/{order}/ship    OrderController::ship
route GET  /broadcasting/{channel} broadcast::stream

welcome() {
  view welcome
}
