"""Read-only baseline measurements; writes only an audio-task evidence report."""
from pathlib import Path
import sys,json,hashlib
import numpy as np
H=Path(__file__).resolve().parent
sys.path.insert(0,str(H/'deps'))
import soundfile as sf
R=H.parents[1]
def db(x): return float(20*np.log10(max(float(x),1e-12)))
report={}
for name in ['music-boss1.wav','music-boss2.wav']:
 p=R/'assets/audio'/name; x,sr=sf.read(p,always_2d=True); mono=x.mean(axis=1)
 chroma=np.zeros(12)
 n=8192; f=np.fft.rfftfreq(n,1/sr); valid=(f>65)&(f<1600)
 bins=np.mod(np.round(69+12*np.log2(np.maximum(f[valid],1)/440)).astype(int),12)
 for start in range(0,len(mono)-n,n):
  power=abs(np.fft.rfft(mono[start:start+n]*np.hanning(n)))[valid]**2
  np.add.at(chroma,bins,power)
 report[name]={'seconds':len(x)/sr,'sample_rate':sr,'channels':x.shape[1],
  'rms_dbfs':db(np.sqrt(np.mean(x*x))),'peak_dbfs':db(abs(x).max()),
  'chroma_C_to_B':(chroma/max(chroma)).round(4).tolist(),
  'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
report['preserved_audio']={str(p.relative_to(R)):hashlib.sha256(p.read_bytes()).hexdigest()
 for p in (R/'assets/audio').rglob('*.wav')}
(H/'baseline_1022.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
print(json.dumps({k:v for k,v in report.items() if k!='preserved_audio'},indent=2))
