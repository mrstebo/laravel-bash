# shellcheck shell=bash

SendShipmentNotification::handle() {
  local order_id
  order_id=$(jq -r .order_id <<< "$1")
  Log::info "Emailed the customer: order #$order_id has shipped (listener PID $$)"
}
