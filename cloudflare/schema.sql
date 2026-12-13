CREATE TABLE IF NOT EXISTS scores (
  event_id TEXT NOT NULL,
  run_id TEXT NOT NULL,
  player_name TEXT NOT NULL,
  score INTEGER NOT NULL,
  elapsed REAL NOT NULL,
  recorded_at TEXT NOT NULL,
  payload TEXT NOT NULL,
  deleted INTEGER NOT NULL DEFAULT 0,
  difficulty TEXT NOT NULL DEFAULT 'normal',
  PRIMARY KEY (event_id, run_id)
);

CREATE INDEX IF NOT EXISTS scores_event_score
  ON scores(event_id, score DESC, elapsed ASC, recorded_at ASC);

CREATE INDEX IF NOT EXISTS scores_event_difficulty_score
  ON scores(event_id, difficulty, score DESC, elapsed ASC, recorded_at ASC);

CREATE TABLE IF NOT EXISTS performance_reports (
  event_id TEXT NOT NULL,
  report_id TEXT NOT NULL,
  recorded_at TEXT NOT NULL,
  ship TEXT NOT NULL,
  duration REAL NOT NULL,
  sample_count INTEGER NOT NULL,
  payload TEXT NOT NULL,
  PRIMARY KEY (event_id, report_id)
);

CREATE INDEX IF NOT EXISTS performance_event_recorded
  ON performance_reports(event_id, recorded_at DESC);
