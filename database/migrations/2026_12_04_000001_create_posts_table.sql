CREATE TABLE posts (
  id {{increments}},
  title VARCHAR(80) NOT NULL,
  body TEXT NOT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'draft',
  votes INTEGER NOT NULL DEFAULT 0,
  created_at {{timestamp}}
);
