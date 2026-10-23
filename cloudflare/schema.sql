CREATE TABLE IF NOT EXISTS scores (
  event_id TEXT NOT NULL,
  run_id TEXT NOT NULL,
  player_name TEXT NOT NULL,
  score INTEGER NOT NULL,
  elapsed REAL NOT NULL,
  recorded_at TEXT NOT NULL,
  payload TEXT NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0,
  PRIMARY KEY (event_id, run_id)
);

CREATE INDEX IF NOT EXISTS scores_event_score
  ON scores(event_id, score DESC, elapsed ASC, recorded_at ASC);
