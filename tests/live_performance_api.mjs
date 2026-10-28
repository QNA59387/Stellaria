import fs from "node:fs";
const config = JSON.parse(fs.readFileSync(new URL("../leaderboard.json", import.meta.url), "utf8"));
const id = `verification-${Date.now()}`;
const headers = { "content-type": "application/json", "authorization": `Bearer ${config.token}`, "x-event-id": config.event };
const payload = { version: 1, id, ship: "orion", duration: 1.0, created_at: new Date().toISOString(),
  summary: "Stellaria performance upload verification", samples: [{ t: 0, fps: 60, frame_ms: 16.67 }], spikes: [] };
const saved = await fetch(`${config.url}/performance`, { method: "POST", headers, body: JSON.stringify(payload) });
if (!saved.ok) throw new Error(`POST /performance ${saved.status}`);
const downloaded = await fetch(`${config.url}/performance/${encodeURIComponent(id)}`, { headers });
if (!downloaded.ok) throw new Error(`GET /performance/:id ${downloaded.status}`);
const data = await downloaded.json();
if (data.id !== id || data.samples?.length !== 1) throw new Error("Downloaded report differs from upload");
const listed = await fetch(`${config.url}/performance`, { headers });
if (!listed.ok) throw new Error(`GET /performance ${listed.status}`);
const list = await listed.json();
if (!list.reports?.some((item) => item.id === id)) throw new Error("Uploaded report missing from list");
console.log(`PERFORMANCE_API_OK id=${id} samples=${data.samples.length}`);
