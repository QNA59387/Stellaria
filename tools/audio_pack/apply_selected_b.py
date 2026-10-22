"""Rebuild selected B with an unchanged-other-audio guard and saved evidence."""
from pathlib import Path
import hashlib,json,subprocess,sys
h=Path(__file__).resolve().parent
root=h.parents[1]
assets=root/'assets/audio/sfx'
selected={'shoot','hit_enemy','kill','hurt'}
manifest=json.loads((h/'manifest.json').read_text(encoding='utf-8'))
other=[assets/p for k,e in manifest.items() if k not in selected for p in e['files']]
before={str(p):hashlib.sha256(p.read_bytes()).hexdigest() for p in other}
subprocess.run([sys.executable,str(h/'build.py')],check=True)
assert all(hashlib.sha256(Path(p).read_bytes()).hexdigest()==sha for p,sha in before.items())
report={'unchanged_other_wavs':len(before),'selected_cues':sorted(selected),'hashes_before_and_after':before}
(h/'selected_b_verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print('OTHER WAVS UNCHANGED:',len(before))
