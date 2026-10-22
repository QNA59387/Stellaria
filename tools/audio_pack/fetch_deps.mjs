// Workspace-only, pinned binary wheels. Python's configured index has no audio packages.
import fs from 'node:fs/promises';
import path from 'node:path';
import crypto from 'node:crypto';
const out=path.join(import.meta.dirname,'wheels'); await fs.mkdir(out,{recursive:true});
for(const [name,version,pattern] of [['soundfile','0.13.1',/py2\.py3-none-win_amd64/],['cffi','1.17.1',/cp312-cp312-win_amd64/],['pycparser','2.22',/py3-none-any/]]){
 const meta=await (await fetch(`https://pypi.org/pypi/${name}/${version}/json`)).json();
 const file=meta.urls.find(x=>pattern.test(x.filename)); if(!file)throw Error(name);
 const bytes=Buffer.from(await (await fetch(file.url)).arrayBuffer());
 if(crypto.createHash('sha256').update(bytes).digest('hex')!==file.digests.sha256)throw Error('hash mismatch');
 await fs.writeFile(path.join(out,file.filename),bytes); console.log(file.filename);
}
