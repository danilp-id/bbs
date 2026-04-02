DROP TABLE migrations;
DROP TABLE replies;
DROP TABLE threads;

---

CREATE TABLE migrations (
  id SERIAL PRIMARY KEY,
  version INT NOT NULL,
  label TEXT NOT NULL,
  inserted_at TIMESTAMP NOT NULL DEFAULT NOW()
);

INSERT INTO migrations (version, label) VALUES (1, 'init_db');

-- Thanks to https://stackoverflow.com/questions/1035980/update-timestamp-when-row-is-updated-in-postgresql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
   NEW.updated_at = now();
   RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TABLE threads (
  id SERIAL PRIMARY KEY,
  title TEXT NOT NULL,
  text TEXT NOT NULL,
  tags TEXT[] NOT NULL DEFAULT ARRAY[]::text[],

  inserted_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TRIGGER update_threads_updated_at BEFORE UPDATE ON threads FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

CREATE TABLE replies (
  id SERIAL PRIMARY KEY,
  thread_id SERIAL NOT NULL,
  title TEXT,
  text TEXT NOT NULL,
  FOREIGN KEY (thread_id) REFERENCES threads(id),

  inserted_at TIMESTAMP NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
CREATE TRIGGER update_replies_updated_at BEFORE UPDATE ON replies FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();
