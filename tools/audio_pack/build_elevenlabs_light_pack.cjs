/* Build game-ready, lighter SFX from the preserved ElevenLabs source pool.
 * PCM16/48kHz/stereo in, PCM16/48kHz/stereo out; no external dependencies. */
const crypto = require('crypto');
const fs = require('fs');
const path = require('path');

const downloads = 'C:\\Users\\김은준PC\\Downloads';
const project = path.resolve(__dirname, '../..');
const outDir = path.join(project, 'assets/audio/sfx/09_generated_light');
const catalog = require('./elevenlabs_sources_catalog.json');

const recipes = {
  shoot:          { source:'player_shot_light',  count:3, max:.24, highpass:260, rms:-32 },
  drone:          { source:'player_shot_rapid',  count:1, max:.20, highpass:300, rms:-34 },
  hit_enemy:      { source:'hit_light',          count:3, max:.24, highpass:300, rms:-34 },
  hurt:           { source:'hit_heavy',          count:1, max:.38, highpass:180, rms:-29 },
  enemy_dash:     { source:'enemy_dash',         count:4, max:.48, highpass:210, rms:-31 },
  rush:           { source:'cutter_dash',        count:4, max:.58, highpass:170, rms:-29 },
  teleport:       { source:'teleport',           count:1, max:.70, highpass:230, rms:-29 },
  explosion:      { source:'explosion_small',    count:1, max:.75, highpass:120, rms:-27 },
  mine:           { source:'explosion_large',    count:1, max:1.15,highpass:90,  rms:-25 },
  wave:           { source:'energy_wave',        count:1, max:.90, highpass:150, rms:-28 },
  gravity_pull:   { source:'gravity_absorb',     count:1, max:1.10,highpass:110, rms:-29 },
  shield_hit:     { source:'shield_hit',         count:1, max:.36, highpass:260, rms:-30 },
  shield_break:   { source:'shield_break',       count:1, max:.85, highpass:160, rms:-27 },
  sniper:         { source:'player_shot_heavy', count:1, max:.55, highpass:170, rms:-27 },
  laser:          { source:'laser_fire',         count:1, max:.75, highpass:170, rms:-27 },
  boss_skill:     { source:'warning_general',    count:1, max:.85, highpass:190, rms:-28 },
  boss_laser:     { source:'laser_fire',         count:1, max:.95, highpass:110, rms:-24 },
  boss_phase:     { source:'energy_charge',      count:1, max:1.35,highpass:100, rms:-25 },
  boss_defeated:  { source:'boss_destruction',   count:1, max:4.50,highpass:45,  rms:-22 },
  card_flip:      { source:'card_transform',     count:1, max:.48, highpass:300, rms:-33 },
  ui_click:       { source:'ui_interaction',     count:1, max:.16, highpass:360, rms:-36 },
  warning_general:{ source:'warning_general',    count:1, max:.75, highpass:220, rms:-29 },
  warning_lethal: { source:'warning_lethal',     count:1, max:.95, highpass:180, rms:-26 },
  infected_rift_form:{source:'infected_rift_form',count:1,max:2.00,highpass:80,rms:-25},
  infected_emerge:{ source:'infected_emerge',    count:1, max:1.20,highpass:100,rms:-27 },
  infected_death: { source:'infected_death',     count:1, max:1.00,highpass:120,rms:-27 },
  blackhole_loop: { source:'blackhole_loop',     count:1, max:1.15,highpass:70, rms:-30 },
  blackhole_collapse:{source:'blackhole_collapse',count:1,max:1.80,highpass:55,rms:-24},
  projectile_curve:{source:'projectile_curve',   count:1, max:.55, highpass:260,rms:-33 },
  crystal_break:  { source:'crystal_break',      count:1, max:.65, highpass:220,rms:-28 },
  card_failure:   { source:'card_failure',       count:1, max:.35, highpass:320,rms:-32 },
};

function readWav(file) {
  const b = fs.readFileSync(file);
  let p=12, fmt, data;
  while (p+8<=b.length) { const id=b.subarray(p,p+4).toString('ascii'), n=b.readUInt32LE(p+4), s=p+8;
    if(id==='fmt ') fmt={format:b.readUInt16LE(s),channels:b.readUInt16LE(s+2),rate:b.readUInt32LE(s+4),bits:b.readUInt16LE(s+14)};
    if(id==='data') data={start:s,size:n}; p=s+n+(n&1); }
  if(!fmt||!data||fmt.format!==1||fmt.bits!==16||fmt.rate!==48000) throw new Error(`Unsupported WAV: ${file}`);
  const frames=Math.floor(data.size/(fmt.channels*2)), channels=Array.from({length:fmt.channels},()=>new Float64Array(frames));
  for(let i=0;i<frames;i++) for(let c=0;c<fmt.channels;c++) channels[c][i]=b.readInt16LE(data.start+(i*fmt.channels+c)*2)/32768;
  return {rate:fmt.rate,channels};
}

function writeWav(file, audio) {
  const channels=audio.channels.length, frames=audio.channels[0].length, dataBytes=frames*channels*2;
  const b=Buffer.alloc(44+dataBytes); b.write('RIFF',0); b.writeUInt32LE(36+dataBytes,4); b.write('WAVEfmt ',8);
  b.writeUInt32LE(16,16); b.writeUInt16LE(1,20); b.writeUInt16LE(channels,22); b.writeUInt32LE(audio.rate,24);
  b.writeUInt32LE(audio.rate*channels*2,28); b.writeUInt16LE(channels*2,32); b.writeUInt16LE(16,34); b.write('data',36); b.writeUInt32LE(dataBytes,40);
  for(let i=0;i<frames;i++) for(let c=0;c<channels;c++) b.writeInt16LE(Math.max(-32768,Math.min(32767,Math.round(audio.channels[c][i]*32767))),44+(i*channels+c)*2);
  fs.writeFileSync(file,b); return crypto.createHash('sha256').update(b).digest('hex');
}

function descriptor(audio) {
  const x=audio.channels[0]; let energy=0,diff=0,zero=0,prev=x[0]||0;
  for(let i=1;i<x.length;i++){ energy+=x[i]*x[i]; const d=x[i]-prev; diff+=d*d; if((x[i]>=0)!=(prev>=0))zero++; prev=x[i]; }
  return { brightness:diff/Math.max(energy,1e-12), zero_crossing:zero/Math.max(x.length,1) };
}

function process(audio, recipe) {
  const rate=audio.rate, threshold=Math.pow(10,-48/20); let first=audio.channels[0].length,last=0;
  for(let i=0;i<audio.channels[0].length;i++){ let peak=0; for(const c of audio.channels)peak=Math.max(peak,Math.abs(c[i])); if(peak>=threshold){first=Math.min(first,i);last=i+1;} }
  first=Math.max(0,first-Math.round(.004*rate)); last=Math.min(last+Math.round(.035*rate),first+Math.round(recipe.max*rate));
  if(last<=first) last=Math.min(audio.channels[0].length,first+Math.round(recipe.max*rate));
  const alpha=(1/(2*Math.PI*recipe.highpass))/(1/(2*Math.PI*recipe.highpass)+1/rate);
  const channels=audio.channels.map(source=>{ const sliced=source.slice(first,last), y=new Float64Array(sliced.length); let prevX=sliced[0]||0,prevY=0;
    for(let i=0;i<sliced.length;i++){ prevY=alpha*(prevY+sliced[i]-prevX); prevX=sliced[i]; y[i]=prevY; } return y; });
  let sum=0,n=0; for(const c of channels)for(const v of c){sum+=v*v;n++;} const current=Math.sqrt(sum/Math.max(n,1));
  const gain=Math.min(4,Math.pow(10,recipe.rms/20)/Math.max(current,1e-9)); for(const c of channels)for(let i=0;i<c.length;i++)c[i]*=gain;
  let peak=0; for(const c of channels)for(const v of c)peak=Math.max(peak,Math.abs(v)); const ceiling=Math.pow(10,-6/20),limit=Math.min(1,ceiling/Math.max(peak,1e-9));
  const attack=Math.min(Math.round(.003*rate),Math.floor(channels[0].length/3)), release=Math.min(Math.round(.045*rate),Math.floor(channels[0].length/2));
  for(const c of channels)for(let i=0;i<c.length;i++){ let envelope=1; if(i<attack)envelope*=i/Math.max(attack,1); if(i>=c.length-release)envelope*=(c.length-1-i)/Math.max(release,1); c[i]*=limit*Math.max(0,envelope); }
  return {rate,channels};
}

fs.mkdirSync(outDir,{recursive:true}); const manifest={};
for(const [cue,recipe] of Object.entries(recipes)){
  const group=catalog.catalog.find(g=>g.id===recipe.source); if(!group)throw new Error(`Missing ${recipe.source}`);
  const ranked=group.candidates.map(candidate=>{const audio=readWav(path.join(downloads,candidate.file));const d=descriptor(audio);return{candidate,audio,...d};})
    .sort((a,b)=>(b.brightness*0.55+b.candidate.technical_readiness*0.45)-(a.brightness*0.55+a.candidate.technical_readiness*0.45));
  const files=[];
  for(let i=0;i<recipe.count;i++){const chosen=ranked[i%ranked.length],name=`${cue}_${String(i+1).padStart(2,'0')}.wav`,target=path.join(outDir,name),built=process(chosen.audio,recipe),hash=writeWav(target,built);
    files.push({file:`09_generated_light/${name}`,source:chosen.candidate.file,seconds:Number((built.channels[0].length/built.rate).toFixed(4)),brightness:Number(chosen.brightness.toFixed(5)),sha256:hash});}
  manifest[cue]={source_cue:recipe.source,highpass_hz:recipe.highpass,target_rms_dbfs:recipe.rms,max_seconds:recipe.max,files};
}
fs.writeFileSync(path.join(outDir,'manifest.json'),JSON.stringify({generated_utc:new Date().toISOString(),design:'lightweight high-pass, short tail, restrained level; boss defeat retains weight',cues:manifest},null,2));
console.log(JSON.stringify({output:outDir,cues:Object.keys(manifest).length,wav_files:Object.values(manifest).reduce((n,c)=>n+c.files.length,0)},null,2));
