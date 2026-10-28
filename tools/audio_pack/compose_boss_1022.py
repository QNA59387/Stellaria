"""Four original arranged electronic boss cues; sample-accurate cyclic render.
Only creates the four explicitly requested music files. Original BGM is read-only.
"""
from pathlib import Path
import sys,json,hashlib
import numpy as np
H=Path(__file__).resolve().parent
sys.path.insert(0,str(H/'deps'))
import soundfile as sf
R=H.parents[1]; OUT=R/'assets/audio'; SR=44100
CONFIG=[('boss1_p2',144,38,'D minor',0,'music-boss1.wav'),
        ('boss2_p2',152,33,'A minor',1,'music-boss2.wav'),
        ('boss2_p3',168,33,'A minor',2,'music-boss2.wav'),
        ('boss2_awake',180,33,'A minor / tension seconds',3,'music-boss2.wav')]
def db(x):return float(20*np.log10(max(float(x),1e-12)))
def hz(midi):return 440*2**((midi-69)/12)
def taper(x,a=.004,r=.025):
 x=x.copy(); an=min(round(a*SR),len(x)//3); rn=min(round(r*SR),len(x)//3)
 x[:an]*=np.sin(np.linspace(0,np.pi/2,an))**2
 x[-rn:]*=np.cos(np.linspace(0,np.pi/2,rn))**2
 return x
def pitched(midi,d,kind):
 t=np.arange(round(d*SR))/SR; f=hz(midi); p=2*np.pi*f*t
 if kind=='bass':
  y=np.sin(p)+.28*np.sin(2*p)+.11*np.sin(3*p)
  y*=np.exp(-2*t/d); return taper(y,.006,.03)
 if kind=='arp':
  y=np.sin(p)+.20*np.sin(2*p)*np.exp(-10*t)+.08*np.sin(3*p)*np.exp(-20*t)
  return taper(y*np.exp(-4*t/d),.004,.035)
 if kind=='lead':
  y=np.sin(p+.018*np.sin(2*np.pi*5*t))+.22*np.sin(2*p)+.10*np.sin(3*p)
  return taper(y*np.exp(-1.8*t/d),.018,.07)
 y=np.sin(p)+.18*np.sin(2*p)+.05*np.sin(3*p)
 return taper(y,.25,min(.6,d/3))
def percussion(kind,seed):
 rng=np.random.default_rng(seed)
 d={'kick':.28,'snare':.17,'hat':.047,'openhat':.12,'tom':.22,'clock':.085}[kind]
 t=np.arange(round(d*SR))/SR
 if kind in ['kick','tom']:
  freq=(125 if kind=='kick' else 170)*np.exp(-t*23)+ (45 if kind=='kick' else 75)
  x=np.sin(2*np.pi*np.cumsum(freq)/SR)*np.exp(-t*(20 if kind=='kick' else 16))
 elif kind=='clock':
  x=(np.sin(2*np.pi*370*t)+.18*np.sin(2*np.pi*740*t))*np.exp(-t*60)
 else:
  raw=rng.normal(size=len(t)); f=np.fft.rfftfreq(len(t),1/SR)
  lo,hi=(450,3100) if kind=='snare' else (2600,6200)
  filt=(1-np.exp(-(f/lo)**4))/(1+(f/hi)**8)
  x=np.fft.irfft(np.fft.rfft(raw)*filt,n=len(t))*np.exp(-t*(24 if kind=='snare' else 55))
  if kind=='snare':x+=.25*np.sin(2*np.pi*185*t)*np.exp(-t*30)
 return taper(x,.003,.018)

def compose(key,bpm,root,key_label,density,parent):
 beat=60/bpm; bars=48; n=round(bars*4*beat*SR)
 music=np.zeros((n,2),dtype=np.float64)
 def add(y,at,gain,pan=0):
  # Equal-power stereo placement; wrap all tails into next loop, no end fade/gap.
  i=round(at*SR)%n; stereo=y[:,None]*np.array([np.cos((pan+1)*np.pi/4),np.sin((pan+1)*np.pi/4)])[None,:]*gain
  first=min(len(y),n-i);music[i:i+first]+=stereo[:first]
  if first<len(y):music[:len(y)-first]+=stereo[first:]
 drums={k:percussion(k,1022+j) for j,k in enumerate(['kick','snare','hat','openhat','tom','clock'])}
 # Three 16-bar sections, with eight-bar call/response and controlled drum fills.
 progression=[(0,[0,3,7]),(-4,[0,4,7]),(3,[0,4,7]),(-2,[0,4,7])]
 for bar in range(bars):
  section=bar//16; phrase=bar%8; at=bar*4*beat
  offset,triad=progression[(bar//2)%4]; base=root+offset
  energy=[.86,1,.94][section]
  for j,interval in enumerate(triad):
   add(pitched(base+24+interval,4.4*beat,'pad'),at,.045*energy,[-.7,0,.7][j])
  if density>=2:
   add(pitched(base-12,3.8*beat,'pad'),at,.045)
  for step in range(8):
   note=base+(12 if step in [3,7] else 0)
   y=pitched(note,.40*beat,'bass')
   if density==3:y=np.tanh(y*1.5)/1.5
   add(y,at+step*.5*beat,.20*energy)
  arp_steps=8 if density==0 else 16
  pattern=triad+[12]
  for step in range(arp_steps):
   if section==0 and phrase in [0,4] and step>=arp_steps-2:continue
   interval=pattern[(step+(bar%2)*2)%4]
   note=base+24+interval+(12 if section==1 and step%4==3 else 0)
   y=pitched(note,beat*(.34 if density else .48),'arp')
   amp=.065 if density==0 else .048
   add(y,at+step*4/arp_steps*beat,amp*energy,.38 if step%2 else -.38)
   add(y,at+(step*4/arp_steps+.75)*beat,amp*.10,-.35 if step%2 else .35)
  # Sparse thematic response prevents a continuous wall of high notes.
  if phrase in [2,3,6,7] and density<3:
   motif=[7,10,7,3] if bar%2==0 else [5,3,2,0]
   for j,interval in enumerate(motif):
    add(pitched(base+24+interval,.7*beat,'lead'),at+j*beat,.055*energy,0)
  for b in range(4):
   add(drums['kick'],at+b*beat,.44 if density<2 else .52)
   if b%2:add(drums['snare'],at+b*beat,.22*energy)
  if density>=1 and phrase in [3,7]:add(drums['kick'],at+3.5*beat,.28)
  for step in range(8 if density<2 else 16):
   if density==2 and step%4==3:continue
   add(drums['hat'],at+step*(.5 if density<2 else .25)*beat,.055 if step%2 else .035,(-1 if step%2 else 1)*.3)
  if phrase in [3,7]:
   for j in range(3 if density<2 else 5):add(drums['tom'],at+(3+j/(3 if density<2 else 5))*beat,.11)
  if density==3:
   # Countdown heartbeat independent of the bass: two restrained ticks per second-like beat.
   for b in range(4):
    add(drums['clock'],at+b*beat,.12,.1)
    add(drums['clock'],at+(b+.28)*beat,.055,-.1)
   if phrase>=4:
    add(pitched(base+13,2*beat,'pad'),at+2*beat,.018,-.6)
 music-=music.mean(axis=0)
 # Mild frequency shaping and gentle saturation, circular by construction.
 f=np.fft.rfftfreq(n,1/SR)
 filt=(1-np.exp(-(f/32)**4))/(1+(f/(6200 if density==3 else 7200))**8)
 music=np.fft.irfft(np.fft.rfft(music,axis=0)*filt[:,None],n=n,axis=0)
 music=np.tanh(music*1.1)/1.1
 ref,_=sf.read(OUT/parent,always_2d=True)
 target=np.sqrt(np.mean(ref**2))
 # Soft-peak mastering calibrated to the reference's RMS and peak, not its volume setting.
 ceiling=min(.80,float(abs(ref).max()))
 lo,hi=0.,32.
 for _ in range(22):
  gain=(lo+hi)/2
  measured=np.sqrt(np.mean((ceiling*np.tanh(music*gain/ceiling))**2))
  if measured<target:lo=gain
  else:hi=gain
 music=ceiling*np.tanh(music*((lo+hi)/2)/ceiling)
 # Never quietly change the requested loudness to meet a limiter: reject instead.
 assert abs(music).max()<.89, (key,'insufficient headroom')
 path=OUT/f'music-{key}.wav';sf.write(path,music,SR,subtype='PCM_16')
 decoded,_=sf.read(path,always_2d=True)
 jump=float(abs(decoded[0]-decoded[-1]).max())
 ordinary=np.percentile(abs(np.diff(decoded,axis=0)),99.9)
 assert jump<max(.005,ordinary*2), (key,'loop seam')
 return {'file':path.name,'bpm':bpm,'bars':48,'key_family':key_label,
  'key_note':'Composed in related pitch family inferred from reference chroma; not a transcription.',
  'seconds':len(decoded)/SR,'rms_dbfs':db(np.sqrt(np.mean(decoded**2))),
  'reference':parent,'reference_rms_dbfs':db(target),'peak_dbfs':db(abs(decoded).max()),
  'seam_step':jump,'normal_step_p999':float(ordinary),'sha256':hashlib.sha256(path.read_bytes()).hexdigest(),
  'composition':'original synthesis, 48 bars, three sections, circular overlap-add, no source music copied'}

if __name__=='__main__':
 report=[]
 for config in CONFIG:
  row=compose(*config);report.append(row);print(json.dumps(row),flush=True)
 (H/'music_1022_metrics.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
