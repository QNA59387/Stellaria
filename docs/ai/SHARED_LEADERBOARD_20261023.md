# Shared leaderboard implementation — 2026-10-23

Status: implementation complete, **not live-verified and not release-verified**.

## What is implemented

- Local-first result saving remains authoritative. A failed network request cannot
  block or roll back `scores.json`.
- `LeaderboardOutbox` validates an optional `user://leaderboard.json`, namespaces
  cache/queue files by endpoint and event, writes atomically, deduplicates by run
  id, restores pending uploads after restart, and merges remote rows with richer
  local details.
- `SharedLeaderboardClient` uses Godot `HTTPRequest` asynchronously, uploads the
  durable queue before refreshing, validates acknowledgements and response shape,
  and applies bounded 2/5/15/30/60 second retries with small event jitter.
- Result flow queues only after the local write succeeds. Ranking can switch
  between the merged event list and this PC, refresh manually, and shows connection
  state. Existing local PIN administration remains local-only.
- `cloudflare/` contains a Worker, D1 schema, example Wrangler configuration and
  deployment notes. POST is idempotent on `(event_id, run_id)`. Event tokens are
  isolated; a separate 32+ character administrator secret is required for remote
  rename/delete and is never shipped in the game.
- No endpoint, credential, participant row or production database was created or
  changed by this task.

## Evidence

- `tests/shared_leaderboard_test.gd`: 13/0. Missing/invalid configuration, HTTPS
  validation, queue idempotency, restart persistence, acknowledgement, cache/local/
  pending merge, damaged cache preservation, disabled client, retry growth and
  malformed responses.
- `tests/shared_leaderboard_worker_test.mjs`: 5/0. Score validation, event-token
  isolation, public health/route behavior, full idempotent POST/event isolation and
  separate-admin mutation authorization. Run in-process with Node because the
  sandbox denied the test runner's child process (`spawn EPERM`).
- Existing `score_store_test.gd`: 40/0; `event_flow_test.gd`: 54/0;
  `ui_input_gate_test.gd`: 119/0.
- Every changed GDScript passes Godot 4.6.3 `--check-only`; `git diff --check` passes.
- Existing unrelated work currently makes `event_meta_gate_test.gd` fail because
  its `FakeRun` lacks the newly required `ship_id`, and makes
  `operational_ui_test.gd` fail one stale base-ship-stat expectation. These failures
  occur outside this task's files and were not hidden or rewritten here.

## Configuration shape

Create `leaderboard.json` in the deployed game's user-data folder, or copy it to
the project root before exporting a dedicated event build, only after a test
service exists. The real root file is gitignored and mutable state stays in
`user://`:

```json
{
  "url": "https://test-leaderboard.example.workers.dev",
  "event": "school-2026",
  "token": "event-specific-random-token"
}
```

Plain remote HTTP is rejected; HTTP is accepted only for localhost development.
Without this file the game stays exactly local-only.

## Reserved for Astra / human authorization

**2026-10-23 후속 검증:** 실제 전송/재시도/보안 결함을 수정했다. 최신 근거와 미완료 범위는 [Astra 후속 검증](SHARED_LEADERBOARD_ASTRA_REVIEW_20261023.md)을 우선한다. 초기 구현 완료 표기는 배포 준비 완료를 뜻하지 않는다.

1. Threat-model and security review: a token embedded in a desktop build cannot
   provide strong anti-cheat identity. Decide whether event-level write access is
   sufficient or whether signed sessions / server-issued run challenges are needed.
2. Privacy decision: shared display currently follows the existing combined
   five-digit student-id/name field. Decide whether IDs must be masked or replaced
   before any real participant data is uploaded.
3. Cloudflare account work: create a dedicated staging Worker/D1 database, apply
   the schema, set secrets and produce the test-only `leaderboard.json`. This needs
   the user's account authorization and was deliberately not attempted.
4. P5-04 live acceptance: two independent game clients, offline/restart upload,
   timeout and malformed response at the staging edge, event isolation, duplicate
   retry, remote administrator operations, rate limiting/abuse controls and load.
5. P6-03 Astra release gate plus human Korean-IME/two-participant verification.
