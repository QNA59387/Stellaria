/* Copies one technically strongest candidate per cue into a review folder.
 * The Downloads originals remain untouched. */
const fs = require('fs');
const path = require('path');

const source = 'C:\\Users\\김은준PC\\Downloads';
const destination = path.join(__dirname, 'elevenlabs_selected_review');
const catalog = require('./elevenlabs_sources_catalog.json');
fs.mkdirSync(destination, { recursive: true });

const manifest = [];
for (const group of catalog.catalog) {
  const selected = group.candidates[0];
  const targetName = `${group.id}_provisional.wav`;
  fs.copyFileSync(path.join(source, selected.file), path.join(destination, targetName));
  manifest.push({
    cue: group.id,
    target: targetName,
    source: selected.file,
    sha256: selected.sha256,
    seconds: selected.seconds,
    peak_dbfs: selected.peak_dbfs,
    rms_dbfs: selected.rms_dbfs,
    selection_basis: 'technical_readiness_only',
    listening_approval: false
  });
}
fs.writeFileSync(path.join(destination, 'manifest.json'), JSON.stringify({
  generated_utc: new Date().toISOString(),
  status: 'provisional_listening_review',
  originals_untouched: true,
  format: 'PCM 16-bit / 48 kHz / stereo',
  files: manifest
}, null, 2), 'utf8');
const cards = manifest.map((item) => `
  <article>
    <h2>${item.cue}</h2>
    <audio controls preload="metadata" src="${item.target}"></audio>
    <p>${item.seconds}s · RMS ${item.rms_dbfs} dBFS · peak ${item.peak_dbfs} dBFS</p>
    <small>${item.source}</small>
  </article>`).join('');
fs.writeFileSync(path.join(destination, 'index.html'), `<!doctype html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Stellaria SFX provisional selection</title><style>
body{margin:0;background:#070b18;color:#eaf6ff;font:15px system-ui;padding:28px}header{max-width:1100px;margin:auto auto 24px}
main{max-width:1100px;margin:auto;display:grid;grid-template-columns:repeat(auto-fit,minmax(300px,1fr));gap:14px}
article{border:1px solid #31537d;background:#0d1628;border-radius:10px;padding:15px}h1{color:#7fe7ff}h2{margin:0 0 12px;color:#d8a8ff;font-size:18px}
audio{width:100%}p{color:#99bdd8;margin-bottom:4px}small{color:#68849b;word-break:break-all}.note{color:#ffd166}
</style></head><body><header><h1>Stellaria 효과음 1차 선택본</h1>
<p class="note">자동 음향 특성으로 고른 임시 후보입니다. 실제 게임 적용 전 청취 승인이 필요합니다.</p>
<p>원본 120개는 Downloads에 그대로 보존되어 있습니다.</p></header><main>${cards}</main></body></html>`, 'utf8');
console.log(JSON.stringify({ destination, staged: manifest.length }, null, 2));
