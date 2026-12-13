import test from "node:test";
import assert from "node:assert/strict";
import worker, { eventFor, validateScore, SHIP_IDS, DIFFICULTIES } from "../cloudflare/worker.mjs";

class FakeDB {
  constructor() { this.rows = new Map(); }
  prepare(sql) {
    return { bind: (...args) => ({
      run: async () => {
        if (sql.includes("INSERT OR IGNORE")) {
          const [event, id, name, score, time, recorded, payload, difficulty] = args;
          const key = `${event}|${id}`;
          if (sql.includes("INTO scores") && !this.rows.has(key)) this.rows.set(key, { event, id, name, score, time, recorded, payload, difficulty: difficulty ?? "normal" });
        } else if (sql.startsWith("UPDATE scores SET deleted")) {
          const row = this.rows.get(`${args[0]}|${args[1]}`);
          if (row) { row.deleted = true; row.name = ""; row.payload = "{}"; }
        }
        else if (sql.startsWith("UPDATE")) {
          const row = this.rows.get(`${args[2]}|${args[3]}`);
          if (row) { row.name = args[0]; row.payload = args[1]; }
        }
        return { success: true };
      },
      all: async () => ({ results: [...this.rows.values()]
        .filter(row => row.event === args[0] && !row.deleted && (!sql.includes("difficulty = ?") || row.difficulty === args[1]))
        .sort((a, b) => b.score - a.score || a.time - b.time || a.recorded.localeCompare(b.recorded))
        .map(row => ({ payload: row.payload })) }),
      first: async () => {
        const row = this.rows.get(`${args[0]}|${args[1]}`);
        return row ? { payload: row.payload } : null;
      },
    }) };
  }
}

test("score validation accepts a complete row and rejects tampering", () => {
  const good = validateScore({ id: "run-a", name: "12345 플레이어", score: 900, time: 12.5, kills: 4 });
  assert.equal(good.row.id, "run-a");
  assert.equal(good.row.kills, 4);
  for (const bad of [
    { id: "", name: "x", score: 1, time: 1 },
    { id: "x", name: "x", score: -1, time: 1 },
    { id: "x", name: "x", score: 1.5, time: 1 },
    { id: "x", name: "x", score: 1, time: Infinity },
  ]) assert.equal(validateScore(bad), null);
});

test("event token is isolated per event", () => {
  const env = { EVENT_TOKENS: JSON.stringify({ alpha: "token-a", beta: "token-b" }) };
  const ok = new Request("https://example.test/scores", { headers: { "x-event-id": "alpha", authorization: "Bearer token-a" } });
  const wrong = new Request("https://example.test/scores", { headers: { "x-event-id": "beta", authorization: "Bearer token-a" } });
  assert.equal(eventFor(ok, env).event, "alpha");
  assert.equal(eventFor(wrong, env).error.status, 401);
});

test("full report preserves public identity and statistics but rejects malformed nested data", async () => {
  const row = {id:"full-report", name:"12345 테스트", score:1234, time:60, orbs_collected:23,
    report_version:1, report_groups:[["성장 기록", [["수집 오브","23"],["시작 강화","녹뢰 광선"]]]]};
  assert.deepEqual(validateScore(row).row, {...row, difficulty:"normal"});
  for (const report_groups of [[["bad",{}]], [["bad",[["key",{}]]]], [["bad",[["key","x".repeat(257)]]]], [["bad",Array(257).fill(["k","v"])]]]) {
    assert.equal(validateScore({...row,report_groups}), null);
  }
  const env = { DB:new FakeDB(), EVENT_TOKENS:'{"alpha":"token-a"}' };
  const headers = {"x-event-id":"alpha", authorization:"Bearer token-a"};
  assert.equal((await worker.fetch(new Request("https://example.test/scores", {method:"POST", headers, body:JSON.stringify(row)}), env)).status, 200);
  const response = await worker.fetch(new Request("https://example.test/scores", {headers}), env);
  const received = (await response.json()).rows[0];
  assert.equal(received.name, row.name);
  assert.equal(received.orbs_collected,23);
  assert.deepEqual(received.report_groups,row.report_groups);
});

test("health is public but unknown routes are not", async () => {
  assert.equal((await worker.fetch(new Request("https://example.test/health"), {})).status, 200);
  assert.equal((await worker.fetch(new Request("https://example.test/nope"), {})).status, 404);
});

test("prototype keys and invalid token configuration cannot authenticate", () => {
  for (const event of ["__proto__", "constructor", "toString"]) {
    const request = new Request("https://example.test/scores", { headers: { "x-event-id": event, authorization: `Bearer ${{}[event]}` } });
    assert.equal(eventFor(request, { EVENT_TOKENS: "{}" }).error.status, 401);
  }
  const request = new Request("https://example.test/scores", { headers: { "x-event-id": "alpha" } });
  assert.equal(eventFor(request, { EVENT_TOKENS: "null" }).error.status, 500);
});

test("untrusted report fields cannot crash ranking clients", () => {
  const base = { id: "r", name: "x", score: 1, time: 1 };
  for (const extra of [{kills:[]}, {level:"x"}, {max_combo:-1}, {final_boss_time:{}}, {ship:"unknown"}]) {
    assert.equal(validateScore({...base, ...extra}), null);
  }
  const safe = validateScore({...base, secret:"do not publish", badge_orders:{score:1}, date:"1900"});
  assert.equal(safe.row.secret, undefined);
  assert.equal(safe.row.badge_orders, undefined);
  assert.equal(safe.row.date, undefined);
});

test("oversized body without Content-Length is refused before database access", async () => {
  const env = { EVENT_TOKENS: '{"alpha":"token-a"}' };
  const response = await worker.fetch(new Request("https://example.test/scores", { method:"POST", headers: {"x-event-id":"alpha", authorization:"Bearer token-a"}, body: JSON.stringify({ padding:"x".repeat(40000) }) }), env);
  assert.equal(response.status, 400);
});

test("database errors return a bounded JSON retry response", async () => {
  const response = await worker.fetch(new Request("https://example.test/scores", { headers:{"x-event-id":"alpha", authorization:"Bearer token-a"} }), {EVENT_TOKENS:'{"alpha":"token-a"}', DB:{prepare(){throw new Error("private database details");}}});
  assert.equal(response.status, 503);
  assert.equal((await response.text()).includes("private"), false);
});

test("POST is idempotent and event-isolated through the full worker route", async () => {
  const env = { DB: new FakeDB(), EVENT_TOKENS: JSON.stringify({ alpha: "token-a", beta: "token-b" }), ADMIN_TOKEN: "a".repeat(32) };
  const headers = { "x-event-id": "alpha", authorization: "Bearer token-a", "content-type": "application/json" };
  const body = JSON.stringify({ id: "same-run", name: "첫 기록", score: 500, time: 20, kills: 8 });
  for (let i = 0; i < 2; i++) {
    const saved = await worker.fetch(new Request("https://example.test/scores", { method: "POST", headers, body }), env);
    assert.deepEqual(await saved.json(), { id: "same-run", saved: true });
  }
  const list = await worker.fetch(new Request("https://example.test/scores", { headers }), env);
  assert.equal((await list.json()).rows.length, 1);
  const other = await worker.fetch(new Request("https://example.test/scores", { headers: { "x-event-id": "beta", authorization: "Bearer token-b" } }), env);
  assert.deepEqual(await other.json(), { rows: [], ships: SHIP_IDS, difficulties: DIFFICULTIES });
});

test("remote mutations require the separate admin secret", async () => {
  const env = { DB: new FakeDB(), EVENT_TOKENS: JSON.stringify({ alpha: "token-a" }), ADMIN_TOKEN: "z".repeat(32) };
  const common = { "x-event-id": "alpha", authorization: "Bearer token-a", "content-type": "application/json" };
  await worker.fetch(new Request("https://example.test/scores", { method: "POST", headers: common, body: JSON.stringify({ id: "r", name: "원래", score: 1, time: 1 }) }), env);
  const denied = await worker.fetch(new Request("https://example.test/scores", { method: "DELETE", headers: common, body: JSON.stringify({ id: "r" }) }), env);
  assert.equal(denied.status, 403);
  const allowed = { ...common, "x-admin-token": env.ADMIN_TOKEN };
  const renamed = await worker.fetch(new Request("https://example.test/scores", { method: "PATCH", headers: allowed, body: JSON.stringify({ id: "r", name: "수정" }) }), env);
  assert.equal(renamed.status, 200);
  const listed = await worker.fetch(new Request("https://example.test/scores", { headers: common }), env);
  assert.equal((await listed.json()).rows[0].name, "수정");
  await worker.fetch(new Request("https://example.test/scores", { method:"DELETE", headers:allowed, body:JSON.stringify({id:"r"}) }), env);
  await worker.fetch(new Request("https://example.test/scores", { method:"POST", headers:common, body:JSON.stringify({id:"r",name:"원래",score:1,time:1}) }), env);
  const afterRetry = await worker.fetch(new Request("https://example.test/scores", {headers:common}), env);
  assert.deepEqual((await afterRetry.json()).rows, [], "late offline retry cannot resurrect an admin-deleted run");
});

test("the admin PIN no longer renames (2026-12-11 user: only the admin token)", async () => {
  const env = { DB: new FakeDB(), EVENT_TOKENS: JSON.stringify({ alpha: "token-a" }), ADMIN_PIN: "1128" };
  const common = { "x-event-id": "alpha", authorization: "Bearer token-a", "content-type": "application/json" };
  await worker.fetch(new Request("https://example.test/scores", { method: "POST", headers: common, body: JSON.stringify({ id: "p", name: "원래", score: 1, time: 1 }) }), env);
  for (const pin of ["0000", "1128"]) {
    const response = await worker.fetch(new Request("https://example.test/scores", { method: "PATCH", headers: { ...common, "x-admin-pin": pin }, body: JSON.stringify({ id: "p", name: "수정" }) }), env);
    assert.equal(response.status, 403);
  }
});

test("P0-03: one list of 14 ship ids for scores and performance reports", async () => {
  assert.equal(SHIP_IDS.length, 14);
  const base = { id: "s", name: "x", score: 1, time: 1 };
  for (const ship of SHIP_IDS) assert.equal(validateScore({ ...base, ship }).row.ship, ship);
  assert.equal(validateScore({ ...base, ship: "ghost" }), null);
  const env = { DB: new FakeDB(), EVENT_TOKENS: '{"alpha":"token-a"}' };
  const headers = { "x-event-id": "alpha", authorization: "Bearer token-a" };
  const report = { id: "perf-report-1", ship: "spectre", duration: 60, samples: [{ t: 1 }], spikes: [], summary: "ok" };
  assert.equal((await worker.fetch(new Request("https://example.test/performance", { method: "POST", headers, body: JSON.stringify(report) }), env)).status, 200);
  const bad = { ...report, id: "perf-report-2", ship: "ghost" };
  assert.equal((await worker.fetch(new Request("https://example.test/performance", { method: "POST", headers, body: JSON.stringify(bad) }), env)).status, 400);
});

test("P0-03: difficulty is checked, defaults to normal, and splits the ranking", async () => {
  const base = { id: "d", name: "x", score: 1, time: 1 };
  assert.deepEqual(DIFFICULTIES, ["easy", "normal", "hard", "impossible"]);
  assert.equal(validateScore(base).row.difficulty, "normal");
  for (const difficulty of DIFFICULTIES) assert.equal(validateScore({ ...base, difficulty }).row.difficulty, difficulty);
  for (const difficulty of ["", "Hard", "nightmare", 2, null]) assert.equal(validateScore({ ...base, difficulty }), null);
  const env = { DB: new FakeDB(), EVENT_TOKENS: '{"alpha":"token-a"}' };
  const headers = { "x-event-id": "alpha", authorization: "Bearer token-a" };
  const post = row => worker.fetch(new Request("https://example.test/scores", { method: "POST", headers, body: JSON.stringify(row) }), env);
  await post({ id: "a", name: "보통", score: 300, time: 10 });
  await post({ id: "b", name: "어려움", score: 200, time: 10, difficulty: "hard" });
  await post({ id: "c", name: "어려움2", score: 500, time: 10, difficulty: "hard" });
  const list = async query => (await (await worker.fetch(new Request("https://example.test/scores" + query, { headers }), env)).json()).rows;
  assert.deepEqual((await list("?difficulty=hard")).map(r => r.id), ["c", "b"]);
  assert.deepEqual((await list("?difficulty=normal")).map(r => r.id), ["a"]);
  assert.equal((await list("?difficulty=easy")).length, 0);
  assert.equal((await list("")).length, 3, "no difficulty: every row (older clients)");
  assert.equal((await worker.fetch(new Request("https://example.test/scores?difficulty=nightmare", { headers }), env)).status, 400);
});
