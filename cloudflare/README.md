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

The user approved displaying full student-id/name and play statistics on 2026-10-23.
Inform participants before the event; staging tests must still use synthetic data.
The current GET returns at most the top 2,000 scores, not an unlimited event dataset.
No public abuse/rate-limit gate is configured by this template. Do not treat this
as production-ready. See the Astra review document for outstanding release gates.
Existing databases from the earlier schema need a migration adding the
`deleted INTEGER NOT NULL DEFAULT 0` column before using this Worker.

The event token permits reading and submitting scores for one event. The separate
administrator token is required for remote rename/delete. POST is idempotent on
`(event_id, run_id)`, so an offline client may retry safely.
