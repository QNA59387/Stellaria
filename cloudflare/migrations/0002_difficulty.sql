-- P0-03 (2026-12-13): rankings split by difficulty. Every existing row was played on 보통, so it becomes 'normal'.
-- Apply once to the existing D1 database (after a backup export), before deploying the matching worker.mjs:
--   npx wrangler d1 execute <database> --remote --file=migrations/0002_difficulty.sql
ALTER TABLE scores ADD COLUMN difficulty TEXT NOT NULL DEFAULT 'normal';

CREATE INDEX IF NOT EXISTS scores_event_difficulty_score
  ON scores(event_id, difficulty, score DESC, elapsed ASC, recorded_at ASC);
