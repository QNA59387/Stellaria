from pathlib import Path
import json, wave, hashlib, re, zipfile
import numpy as np
root=Path(__file__).resolve().parents[2]
here=Path(__file__).resolve().parent
manifest=json.loads((here/'manifest.json').read_text(encoding='utf-8'))
checks=0
for key,entry in manifest.items():
    for name in entry['files']:
        asset=root/'assets/audio/sfx'/name
        with wave.open(str(asset)) as f:
            assert (f.getframerate(),f.getnchannels(),f.getsampwidth())==(48000,1,2), name
            data=np.frombuffer(f.readframes(f.getnframes()),dtype='<i2').astype(float)/32768
        assert np.isfinite(data).all() and len(data)>=480, name
        assert np.max(np.abs(data))<=10**(-18/20)+1/32768, name
        assert abs(data.mean())<.001, name
        assert abs(data[0])<.0001 and abs(data[-1])<.0001, name
        assert np.sqrt(np.mean(data**2))>.0001, name
        assert asset.read_bytes()==(here/'listen'/name).read_bytes(), name
        checks+=7
with zipfile.ZipFile(here/'Stellaria_SFX_20261022.zip') as z:
    assert z.testzip() is None
    assert len([p for p in z.namelist() if p.endswith('.wav')])==77
    assert 'index.html' in z.namelist() and 'README.md' in z.namelist()
    checks+=3
director=(root/'assets/audio/sfx/director.gd').read_text(encoding='utf-8')
events=set()
for script in (root/'scripts').rglob('*.gd'):
    events.update(re.findall(r'event\.emit\("([^"]+)"',script.read_text(encoding='utf-8')))
missing=[e for e in sorted(events) if '"'+e+'"' not in director and e!='ultimate_']
assert not missing, missing
checks+=1
assert all(e['source'] in ['original dry synthesis','original designed synthesis'] for k,e in manifest.items() if k!='ambient')
assert len({e['family'] for k,e in manifest.items() if k!='ambient'})==9
assert all(e['revision'] in ['clean-r3','SFX-20261022'] for e in manifest.values())
checks+=3
for key in ['shoot','hit_enemy','kill','hurt']:
    for name in manifest[key]['files']:
        assert (root/'assets/audio/sfx'/name).read_bytes()==(here/'prototypes_r4'/f'B_{key}.wav').read_bytes()
        checks+=1
report={'checks':checks,'failures':0,'static_event_ids':sorted(events),'note':'All emitted named audio-event IDs covered. Visual-only effect aliases intentionally share restrained cues or remain silent. No human listening performed.'}
(here/'pack_verification.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps(report,ensure_ascii=False))
