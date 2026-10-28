"""Task-specific objective bounds and preservation checks; not human listening."""
from pathlib import Path
import sys,json,hashlib
import numpy as np
H=Path(__file__).resolve().parent;R=H.parents[1]
sys.path.insert(0,str(H/'deps'))
import soundfile as sf
m=json.loads((H/'manifest.json').read_text(encoding='utf-8'))
b=json.loads((H/'baseline_1022.json').read_text(encoding='utf-8'))
checks=0;unchanged=0
for path,sha in b['preserved_audio'].items():
 if Path(path).stem in ['enemy_dash_01','rush_01']:continue
 assert hashlib.sha256((R/path).read_bytes()).hexdigest()==sha,path
 checks+=1;unchanged+=1
def read(key):return sf.read(R/'assets/audio/sfx'/m[key]['files'][0])[0]
gun=read('shoot');phase=read('boss_phase');sfx=[]
for key in ['enemy_dash','rush']:
 e=m[key]; assert len(e['files'])==4 and e['voices']==2 and e['pitch_random']==.04;checks+=1
 hashes=[]
 for p in e['files']:
  x,sr=sf.read(R/'assets/audio/sfx'/p)
  assert .3<=len(x)/sr/1.04 and len(x)/sr/.96<=.4
  assert max(abs(x))<max(abs(gun)) and np.sqrt(np.mean(x*x))<np.sqrt(np.mean(gun*gun))
  assert np.sqrt(np.mean(x[:round(.01*sr)]**2))<np.sqrt(np.mean(x*x))*.2
  assert abs(x[0])<1/32768 and abs(x[-1])<1/32768
  hashes.append(hashlib.sha256((R/'assets/audio/sfx'/p).read_bytes()).hexdigest());checks+=4
 assert len(set(hashes))==4;checks+=1
for key in ['ultimate_orion','ultimate_flare','ultimate_splitter','ultimate_titan','ultimate_swift','ultimate_piercer']:
 x=read(key);assert .8<=len(x)/48000<=1.8
 assert max(abs(x))<=max(abs(phase))+1/32768
 assert np.sqrt(np.mean(x*x))<=np.sqrt(np.mean(phase*phase))+1/32768
 checks+=3;sfx.append({'id':key,'seconds':len(x)/48000,'peak':float(max(abs(x)))})
for row in json.loads((H/'music_1022_metrics.json').read_text(encoding='utf-8')):
 path=R/'assets/audio'/row['file'];x,sr=sf.read(path,always_2d=True)
 assert 60<=len(x)/sr<=120 and x.shape[1]==2
 assert abs(20*np.log10(np.sqrt(np.mean(x*x)))-row['reference_rms_dbfs'])<.1
 assert max(abs(x).flat)<.9 and np.isfinite(x).all()
 assert np.max(abs(x[0]-x[-1]))<.005
 assert 'edit/loop_mode=2' in path.with_suffix('.wav.import').read_text()
 assert hashlib.sha256(path.read_bytes()).hexdigest()==row['sha256']
 checks+=6
report={'checks':checks,'failures':0,'unchanged_original_wavs':unchanged,'ultimates':sfx,
 'human_listening':'PENDING','note':'RMS and peak matching are objective bounds, not a perceptual loudness/comfort guarantee.'}
report['implementation_sha256']={str(p.relative_to(R)):hashlib.sha256(p.read_bytes()).hexdigest()
 for p in [R/'assets/audio/sfx/director.gd',R/'assets/audio/sfx/library.gd',
 H/'design_1022.py',H/'compose_boss_1022.py',H/'build.py',H/'audio_test.gd']}
(H/'verification_1022.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print(json.dumps(report))
