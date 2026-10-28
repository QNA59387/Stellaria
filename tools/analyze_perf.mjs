import fs from "node:fs";
const paths = process.argv.slice(2);
const percentile = (a, p) => a.length ? [...a].sort((x,y)=>x-y)[Math.min(a.length-1, Math.floor((a.length-1)*p))] : 0;
for (const path of paths) {
  const data = JSON.parse(fs.readFileSync(path, "utf8"));
  const s = data.samples || [], spikes = data.spikes || [];
  const avg = key => s.reduce((n,x)=>n+Number(x[key]||0),0)/Math.max(1,s.length);
  const totals = {}, peaks = {};
  for (const x of s) for (const [k,v] of Object.entries(x.sections || {})) { totals[k]=(totals[k]||0)+Number(v); peaks[k]=Math.max(peaks[k]||0,Number(v)); }
  const sections = Object.keys(totals).map(k=>({name:k,avg:totals[k]/s.length,peak:peaks[k]})).sort((a,b)=>b.avg-a.avg).slice(0,12);
  const contexts = {};
  for (const x of s) { const k=x.context||"?"; const q=contexts[k] ||= {n:0,fps:0,frame:[]}; q.n++; q.fps+=Number(x.fps||0); q.frame.push(Number(x.frame_ms||0)); }
  const slow = Object.entries(contexts).map(([k,v])=>({context:k,n:v.n,avg_fps:v.fps/v.n,p95_ms:percentile(v.frame,.95)})).sort((a,b)=>b.p95_ms-a.p95_ms).slice(0,10);
  const counts = ["enemies","enemy_shots","shots","gems","draw_calls"].map(k=>({name:k,avg:avg(k),max:Math.max(...s.map(x=>Number(x[k]||0)),0)}));
  console.log(JSON.stringify({file:path,samples:s.length,duration:s.length?Number(s.at(-1).t)-Number(s[0].t):0,avg_fps:avg("fps"),p5_fps:percentile(s.map(x=>Number(x.fps||0)),.05),avg_frame_ms:avg("frame_ms"),p95_frame_ms:percentile(s.map(x=>Number(x.frame_ms||0)),.95),p99_frame_ms:percentile(s.map(x=>Number(x.frame_ms||0)),.99),spikes:spikes.length,worst_spikes:[...spikes].sort((a,b)=>b.ms-a.ms).slice(0,10),sections,counts,slow},null,2));
}
