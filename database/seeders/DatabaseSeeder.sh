# shellcheck shell=bash
# Runs the other seeders, in order. Comments belong to posts, so posts go first.

DatabaseSeeder::run() {
  call PostSeeder CommentSeeder
}
