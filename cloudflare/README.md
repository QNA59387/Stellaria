# Stellaria shared leaderboard

This folder is deployable only after a human supplies a dedicated Cloudflare test
account/database. Nothing in the repository contains a production URL or secret.

1. Copy `wrangler.example.toml` to `wrangler.toml` and fill the D1 id.
2. Apply `schema.sql` to the D1 database.
3. Set `EVENT_TOKENS` to a JSON object such as `{"school-2026":"long-random-token"}`.
4. Set a separate, 32+ character `ADMIN_TOKEN`. This value must never ship in the game.
5. Put `leaderboard.json` in the game's user-data folder (recommended). Bundling
   it requires explicitly including it in the export filter and testing the export;
   merely copying JSON to the project root does not guarantee export inclusion.
   The root file is gitignored; queue/cache files stay in `user://`.

Rows show the player's nickname and play statistics (P0-03, 2026-12-13: the student-id step is gone;
the game asks only for a nickname). Staging tests must still use synthetic data.
The current GET returns at most the top 2,000 scores. `GET /scores?difficulty=easy|normal|hard|impossible`
lists one difficulty; without the parameter every row comes back (older game builds).

## Rankings by difficulty and the 14 ships (P0-03)

- `worker.mjs` keeps one list of the 14 ship ids (`SHIP_IDS`) for scores and performance reports, and checks a
  score's `difficulty` (`easy`, `normal`, `hard`, `impossible`; a row without one is `normal`).
- Existing databases need `migrations/0002_difficulty.sql` (adds `scores.difficulty`, default `normal`, and an index)
  before this worker is deployed. Order: export a D1 backup, apply the migration, `npx wrangler deploy`, then check
  `/health` and a GET. Try write round trips only against `wrangler dev` with a local D1 first; this change was
  checked with `tests/shared_leaderboard_worker_test.mjs` (a fake D1), not against a real database.
- `event_id` and the event token stay as they are: no token is reissued and no secret changes.
- A game build from before this change still works with the new worker (its rows count as `normal`), and the new
  game works with the old worker (the old worker drops the `difficulty` field; records of the 8 newer ships that the
  old worker refused are kept by the game and sent once more after the update).
- `GET /scores` also answers `ships` and `difficulties`. When the game sees a ship there that it holds a refused (400)
  record of, it queues that record once more, once (`LeaderboardOutbox.requeue_refused_ships`); the old worker sends no
  list, so nothing is resent until the new worker is live.
- The game no longer renames or deletes shared rows (the ranking PIN was removed 2026-12-11); the admin routes below stay
  for the server owner, used with the admin token from a terminal.

No public abuse/rate-limit gate is configured by this template. Do not treat this
as production-ready. See the Astra review document for outstanding release gates.
Existing databases from the earlier schema need a migration adding the
`deleted INTEGER NOT NULL DEFAULT 0` column before using this Worker.

The event token permits reading and submitting scores for one event. The separate
administrator token is required for remote rename/delete. POST is idempotent on
`(event_id, run_id)`, so an offline client may retry safely.
