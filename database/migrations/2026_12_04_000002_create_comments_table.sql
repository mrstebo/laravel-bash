CREATE TABLE comments (
  id {{increments}},
  post_id INTEGER NOT NULL REFERENCES posts (id),
  author VARCHAR(80) NOT NULL,
  body TEXT NOT NULL,
  created_at {{timestamp}}
);
