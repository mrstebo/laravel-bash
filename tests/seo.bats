#!/usr/bin/env bats
load test_helper

@test "robots.txt allows crawlers and points at the sitemap" {
  run http GET /robots.txt
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *$'content-type: text/plain; charset=utf-8\r'* ]]
  [[ $output == *'Allow: /'* ]]
  [[ $output == *'Sitemap:'*'/sitemap.xml'* ]]
  [[ $output == *'Disallow: /docs/search'* ]]
}

@test "sitemap.xml lists the home page, examples, and docs" {
  run http GET /sitemap.xml
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *$'content-type: application/xml; charset=utf-8\r'* ]]
  [[ $output == *'<loc>'*'/</loc>'* ]]
  [[ $output == *'/examples</loc>'* ]]
  [[ $output == *'/docs/queues</loc>'* ]]
}

@test "llms.txt is a curated index with markdown docs links" {
  run http GET /llms.txt
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *$'content-type: text/plain; charset=utf-8\r'* ]]
  [[ $output == *'# Laravel Bash'* ]]
  [[ $output == *'/llms-full.txt'* ]]
  [[ $output == *'/docs/queues.md'* ]]
}

@test "llms-full.txt concatenates the docs" {
  run http GET /llms-full.txt
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *$'content-type: text/plain; charset=utf-8\r'* ]]
  [[ $output == *'# Queues'* ]]
  [[ $output == *'/docs/queues.md'* ]]
}

@test "the home page has a description and a canonical URL" {
  run http GET /
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *'<meta name="description" content="'* ]]
  [[ $output == *'<link rel="canonical" href="'* ]]
  [[ $output == *'<meta property="og:title" content="'* ]]
  [[ $output == *'<link rel="describedby" href="'*'/llms.txt">'* ]]
}

@test "a docs page has a description, canonical, and markdown alternate" {
  run http GET /docs/queues
  [[ ${lines[0]} == $'HTTP/1.1 200 OK\r' ]]
  [[ $output == *'<meta name="description" content="'* ]]
  [[ $output == *'<link rel="canonical" href="'*'/docs/queues">'* ]]
  [[ $output == *'<link rel="alternate" type="text/markdown" href="/docs/queues.md">'* ]]
}
