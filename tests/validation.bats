#!/usr/bin/env bats
load test_helper

@test "valid input passes" {
  REQUEST=([title]="Hello" [email]="taylor@example.com" [status]="draft")
  validate title "required|min:3|max:80" email "required|email" status "in:published,draft"
}

@test "each field gets its first error" {
  REQUEST=([title]="" [email]="nope")
  ! validate title "required|min:3" email "email"
  [[ ${ERRORS[title]} == "The title field is required." ]]
  [[ ${ERRORS[email]} == "The email field must be a valid email address." ]]
}

@test "max counts characters" {
  REQUEST=([title]="ééé")
  validate title "max:3"
}
