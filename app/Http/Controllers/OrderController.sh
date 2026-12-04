# shellcheck shell=bash

OrderController::index() {
  view orders title="Orders"
}

OrderController::ship() {
  event OrderShipped order_id="$1"
  redirect /orders
}
