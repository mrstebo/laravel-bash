#!/usr/bin/env bats
load test_helper

@test "create fills in the model's default attributes" {
  artisan::migrate > /dev/null
  id=$(Post::create title="Defaults" body="Nothing else was given.")
  declare -A post
  record post < <(Post::find "$id")
  [[ ${post[status]} == draft && ${post[votes]} == 0 ]]
}

@test "create refuses columns that aren't fillable" {
  artisan::migrate > /dev/null
  run Post::create title="Sneaky" body="Trying to set the id." id=99
  (( status == 1 ))
  [[ $output == "Add [id] to the fillable property to allow mass assignment on [Post]." ]]
  [[ $(Post::count) == 0 ]]
}

@test "casts check integers on the way in" {
  artisan::migrate > /dev/null
  run Post::create title="Votes" body="Votes should be a number." votes=lots
  (( status == 1 ))
  [[ $output == "[Post.votes] must be an integer, not [lots]." ]]
}

@test "a form request validates with its rules, and validated keeps only those fields" {
  REQUEST=([title]="Hello" [body]="Long enough to pass validation." [status]=published [votes]=1000000)
  form_request StorePostRequest
  validated data
  [[ ${data[*]} == "title=Hello body=Long enough to pass validation. status=published" ]]
}

@test "a form request fails with the first error for each field" {
  REQUEST=([title]="Hi" [status]=archived)
  run form_request StorePostRequest
  (( status == 1 ))
  form_request StorePostRequest || true
  [[ ${ERRORS[title]} == "The title field must be at least 3 characters." ]]
  [[ ${ERRORS[body]} == "The body field is required." ]]
  [[ ${ERRORS[status]} == "The selected status is invalid." ]]
}
