const JSON_HEADERS = {
  "content-type": "application/json; charset=utf-8",
  "cache-control": "no-store",
  "x-content-type-options": "nosniff",
};

// One ship list for scores and performance reports (P0-03, 2026-12-13): the 14 ships of scripts/core/ships.gd.
export const SHIP_IDS = Object.freeze(["orion", "flare", "splitter", "titan", "swift", "piercer", "swarm", "lumen", "mirror", "reaper", "oracle", "phantom", "graviton", "spectre"]);
// Rankings are split by difficulty (scripts/core/difficulty.gd IDS). A row without one is a 보통 (normal) row.
export const DIFFICULTIES = Object.freeze(["easy", "normal", "hard", "impossible"]);
export const DEFAULT_DIFFICULTY = "normal";

export function json(status, value) {
  return new Response(JSON.stringify(value), { status, headers: JSON_HEADERS });
}

export function eventFor(request, env) {
  const event = (request.headers.get("x-event-id") || "").trim();
  if (!/^[\x20-\x7e]{1,80}$/.test(event)) return { error: json(400, { error: "Invalid event" }) };
  let tokens = {};
  try { tokens = JSON.parse(env.EVENT_TOKENS || "{}"); } catch { return { error: json(500, { error: "Server configuration" }) }; }
  const supplied = request.headers.get("authorization") || "";
  if (!tokens || typeof tokens !== "object" || Array.isArray(tokens)) return { error: json(500, { error: "Server configuration" }) };
  if (!Object.hasOwn(tokens, event) || typeof tokens[event] !== "string" || !tokens[event] || supplied !== `Bearer ${tokens[event]}`) return { error: json(401, { error: "Unauthorized" }) };
  return { event };
}

export function validateScore(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const id = value.id;
  const name = typeof value.name === "string" ? value.name.trim().slice(0, 24) : "";
  const score = value.score;
  const elapsed = value.time;
  if (typeof id !== "string" || id.length < 1 || id.length > 100) return null;
  if (!name || /[\u0000-\u001f\u007f]/.test(name)) return null;
  if (!Number.isSafeInteger(score) || score < 0 || score > 1e15) return null;
  if (typeof elapsed !== "number" || !Number.isFinite(elapsed) || elapsed < 0 || elapsed > 86400) return null;
  if (/[\u0000-\u001f\u007f]/.test(id)) return null;
  const row = { id, name, score, time: elapsed };
  // Only report fields the game actually consumes cross this trust boundary.
  const integers = ["level", "kills", "max_combo", "damage", "healed", "legendary", "mythic", "divine", "damage_taken", "shield_absorbed", "hits_taken", "phase_blocks", "combo_breaks", "xp_gained", "orbs_collected", "shots_fired", "rush_kills", "chests_opened", "powers_collected", "high_cards", "mid_boss_kills", "final_boss_kills"];
  for (const key of integers) {
    if (!Object.hasOwn(value, key)) continue;
    if (!Number.isSafeInteger(value[key]) || value[key] < 0 || value[key] > 1e15) return null;
    row[key] = value[key];
  }
  for (const key of ["mid_boss_time", "final_boss_time"]) {
    if (!Object.hasOwn(value, key)) continue;
    if (value[key] !== null && (typeof value[key] !== "number" || !Number.isFinite(value[key]) || value[key] < 0 || value[key] > 86400)) return null;
    row[key] = value[key];
  }
  if (Object.hasOwn(value, "ship")) {
    if (!SHIP_IDS.includes(value.ship)) return null;
    row.ship = value.ship;
  }
  if (Object.hasOwn(value, "difficulty") && !DIFFICULTIES.includes(value.difficulty)) return null;
  row.difficulty = Object.hasOwn(value, "difficulty") ? value.difficulty : DEFAULT_DIFFICULTY;
  for (const key of ["started_at", "ended_at"]) {
    if (!Object.hasOwn(value, key)) continue;
    if (typeof value[key] !== "string" || value[key].length > 40) return null;
    row[key] = value[key];
  }
  // Local badge acquisition order is not a global rank. Do not publish it.
  if (Object.hasOwn(value, "report_groups")) {
    const groups = value.report_groups;
    const textOK = (v, limit) => typeof v === "string" && v.length > 0 && [...v].length <= limit && !/[\u0000-\u001f\u007f]/.test(v);
    if (value.report_version !== 1 || !Array.isArray(groups) || !groups.length || groups.length > 16) return null;
    let count = 0;
    for (const group of groups) {
      if (!Array.isArray(group) || group.length !== 2 || !textOK(group[0], 64) || !Array.isArray(group[1])) return null;
      for (const pair of group[1]) {
        if (++count > 256 || !Array.isArray(pair) || pair.length !== 2 || !textOK(pair[0], 64) || !textOK(pair[1], 256)) return null;
      }
    }
    row.report_version = 1;
    row.report_groups = groups;
  }
  const text = JSON.stringify(row);
  if (new TextEncoder().encode(text).length > 32768) return null;
  return { row: JSON.parse(text), text };
}

async function readBody(request, limit = 32768) {
  const length = Number(request.headers.get("content-length") || 0);
  if (length > limit) return null;
  if (!request.body) return null;
  const reader = request.body.getReader();
  const chunks = [];
  let size = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > limit) { await reader.cancel(); return null; }
      chunks.push(value);
    }
    const bytes = new Uint8Array(size);
    let offset = 0;
    for (const chunk of chunks) { bytes.set(chunk, offset); offset += chunk.byteLength; }
    return JSON.parse(new TextDecoder("utf-8", { fatal: true }).decode(bytes));
  } catch { return null; }
  finally { reader.releaseLock(); }
}

function validatePerformance(value) {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const id = typeof value.id === "string" ? value.id : "";
  const ship = typeof value.ship === "string" ? value.ship : "";
  if (!/^[A-Za-z0-9_.:-]{8,100}$/.test(id)) return null;
  if (!SHIP_IDS.includes(ship)) return null;
  if (!Array.isArray(value.samples) || value.samples.length < 1 || value.samples.length > 5000) return null;
  if (!Array.isArray(value.spikes) || value.spikes.length > 500) return null;
  if (typeof value.summary !== "string" || value.summary.length > 65536 || /[\u0000]/.test(value.summary)) return null;
  const duration = Number(value.duration);
  if (!Number.isFinite(duration) || duration < 0 || duration > 86400) return null;
  const row = { version: Number(value.version) === 2 ? 2 : 1, id, ship, duration, created_at: typeof value.created_at === "string" ? value.created_at.slice(0, 40) : "", summary: value.summary, samples: value.samples, spikes: value.spikes };
  // Version 2 (2026-10-28): keep the balance telemetry and the frame-time summary, which were dropped before.
  if (value.balance && typeof value.balance === "object" && !Array.isArray(value.balance)) row.balance = value.balance;
  if (value.performance_summary && typeof value.performance_summary === "object" && !Array.isArray(value.performance_summary)) row.performance_summary = value.performance_summary;
  const text = JSON.stringify(row);
  // Full runs commonly reach 1.2-2.5 MiB. Keep the original sample stream so
  // a later bottleneck analysis can inspect the exact run rather than a lossy
  // summary, while still bounding storage and request amplification.
  if (new TextEncoder().encode(text).length > 4 * 1024 * 1024) return null;
  return { row, text };
}

async function savePerformance(request, env, event) {
  const valid = validatePerformance(await readBody(request, 4 * 1024 * 1024));
  if (!valid) return json(400, { error: "Invalid performance report" });
  const now = new Date().toISOString();
  await env.DB.prepare(
    `INSERT OR IGNORE INTO performance_reports
     (event_id, report_id, recorded_at, ship, duration, sample_count, payload)
     VALUES (?, ?, ?, ?, ?, ?, ?)`
  ).bind(event, valid.row.id, now, valid.row.ship, valid.row.duration, valid.row.samples.length, valid.text).run();
  return json(200, { id: valid.row.id, saved: true });
}

async function listPerformance(env, event) {
  const result = await env.DB.prepare(
    `SELECT report_id AS id, recorded_at, ship, duration, sample_count
     FROM performance_reports WHERE event_id = ? ORDER BY recorded_at DESC LIMIT 200`
  ).bind(event).all();
  return json(200, { reports: result.results || [] });
}

async function getPerformance(env, event, id) {
  const row = await env.DB.prepare(
    "SELECT payload FROM performance_reports WHERE event_id = ? AND report_id = ?"
  ).bind(event, id).first();
  if (!row) return json(404, { error: "Not found" });
  try { return json(200, JSON.parse(row.payload)); }
  catch { return json(500, { error: "Damaged report" }); }
}

async function listScores(env, event, difficulty) {
  // GET /scores?difficulty=hard lists one difficulty; without it every row comes back (older clients).
  const result = difficulty
    ? await env.DB.prepare(
      `SELECT payload FROM scores WHERE event_id = ? AND difficulty = ? AND deleted = 0
       ORDER BY score DESC, elapsed ASC, recorded_at ASC, run_id ASC LIMIT 2000`
    ).bind(event, difficulty).all()
    : await env.DB.prepare(
      `SELECT payload FROM scores WHERE event_id = ? AND deleted = 0
       ORDER BY score DESC, elapsed ASC, recorded_at ASC, run_id ASC LIMIT 2000`
    ).bind(event).all();
  const rows = [];
  for (const item of result.results || []) {
    try { rows.push(JSON.parse(item.payload)); } catch { /* ignore a damaged server row */ }
  }
  // P0-03: the ship ids and difficulties this worker takes, so a game can send once more a record the old worker refused.
  return json(200, { rows, ships: SHIP_IDS, difficulties: DIFFICULTIES });
}

async function saveScore(request, env, event) {
  const valid = validateScore(await readBody(request));
  if (!valid) return json(400, { error: "Invalid score" });
  const now = new Date().toISOString();
  valid.row.date = now; // Tie ordering cannot be forged by the submitting client.
  valid.text = JSON.stringify(valid.row);
  await env.DB.prepare(
    `INSERT OR IGNORE INTO scores
     (event_id, run_id, player_name, score, elapsed, recorded_at, payload, difficulty)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?)`
  ).bind(event, valid.row.id, valid.row.name, valid.row.score, valid.row.time, now, valid.text, valid.row.difficulty).run();
  return json(200, { id: valid.row.id, saved: true });
}

function isAdmin(request, env) {
  const secret = env.ADMIN_TOKEN || "";
  // 2026-12-11 (user): the ranking admin PIN is gone -- a PIN in the game client let anyone delete records. Only the token works.
  return secret.length >= 32 && request.headers.get("x-admin-token") === secret;
}

async function adminMutation(request, env, event) {
  if (!isAdmin(request, env)) return json(403, { error: "Forbidden" });
  const body = await readBody(request);
  const id = body && typeof body.id === "string" ? body.id : "";
  if (!id || id.length > 100) return json(400, { error: "Invalid id" });
  if (request.method === "DELETE") {
    // Retain only the run-id tombstone so an offline retry cannot resurrect it.
    await env.DB.prepare("UPDATE scores SET deleted = 1, player_name = '', payload = '{}' WHERE event_id = ? AND run_id = ?").bind(event, id).run();
    return json(200, { id, deleted: true });
  }
  const name = typeof body.name === "string" ? body.name.trim().slice(0, 24) : "";
  if (!name || /[\u0000-\u001f\u007f]/.test(name)) return json(400, { error: "Invalid name" });
  const old = await env.DB.prepare("SELECT payload FROM scores WHERE event_id = ? AND run_id = ?").bind(event, id).first();
  if (!old) return json(404, { error: "Not found" });
  let payload;
  try { payload = JSON.parse(old.payload); } catch { return json(500, { error: "Damaged row" }); }
  payload.name = name;
  await env.DB.prepare("UPDATE scores SET player_name = ?, payload = ? WHERE event_id = ? AND run_id = ?")
    .bind(name, JSON.stringify(payload), event, id).run();
  return json(200, { id, updated: true });
}

export default {
  async fetch(request, env) {
    try {
    const url = new URL(request.url);
    if (url.pathname === "/health" && request.method === "GET") return json(200, { ok: true });
    if (url.pathname !== "/scores" && url.pathname !== "/performance" && !url.pathname.startsWith("/performance/")) return json(404, { error: "Not found" });
    const auth = eventFor(request, env);
    if (auth.error) return auth.error;
    if (url.pathname === "/performance" && request.method === "GET") return await listPerformance(env, auth.event);
    if (url.pathname === "/performance" && request.method === "POST") return await savePerformance(request, env, auth.event);
    if (url.pathname.startsWith("/performance/") && request.method === "GET") {
      const id = decodeURIComponent(url.pathname.slice("/performance/".length));
      if (!/^[A-Za-z0-9_.:-]{8,100}$/.test(id)) return json(400, { error: "Invalid id" });
      return await getPerformance(env, auth.event, id);
    }
    if (url.pathname !== "/scores") return json(404, { error: "Not found" });
    if (request.method === "GET") {
      const difficulty = url.searchParams.get("difficulty");
      if (difficulty !== null && !DIFFICULTIES.includes(difficulty)) return json(400, { error: "Invalid difficulty" });
      return await listScores(env, auth.event, difficulty);
    }
    if (request.method === "POST") return await saveScore(request, env, auth.event);
    if (request.method === "PATCH" || request.method === "DELETE") return await adminMutation(request, env, auth.event);
    return json(405, { error: "Method not allowed" });
    } catch {
      return json(503, { error: "Service temporarily unavailable" });
    }
  },
};
