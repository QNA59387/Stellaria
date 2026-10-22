// Official CC0 sources only. Download originals without executing archive contents.
import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';
const out = path.join(import.meta.dirname, 'sources');
await fs.mkdir(out, {recursive:true});
const entries=[];
for (const pack of ['sci-fi-sounds','interface-sounds']) {
  const page=`https://kenney.nl/assets/${pack}`;
  const response=await fetch(page); if(!response.ok) throw Error(`${page}: ${response.status}`);
  const html=await response.text();
  const url=html.match(/https:\/\/kenney\.nl\/media\/[^'"\s]+\.zip/)?.[0];
  if(!url) throw Error('No official download found');
  const r=await fetch(url); if(!r.ok) throw Error(`${url}: ${r.status}`);
  const bytes=Buffer.from(await r.arrayBuffer());
  const file=`${pack}.zip`; await fs.writeFile(path.join(out,file),bytes);
  entries.push({pack,page,url,file,license:'CC0-1.0',sha256:crypto.createHash('sha256').update(bytes).digest('hex'),bytes:bytes.length});
}
await fs.writeFile(path.join(out,'provenance.json'),JSON.stringify(entries,null,2));
console.log(JSON.stringify(entries,null,2));
