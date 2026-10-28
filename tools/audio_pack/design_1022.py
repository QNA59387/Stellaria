"""Original deterministic whoosh and ultimate synthesis. No external samples."""
import numpy as np
SR=48000
ULTIMATES={
 'ultimate_orion':('오리온 역행 · 되감기와 시계',1.1),
 'ultimate_flare':('플레어 태양 폭발 · 깊은 폭음과 불길',1.6),
 'ultimate_splitter':('스플리터 번개 폭풍 · 천둥',1.25),
 'ultimate_titan':('타이탄 철벽 요새 · 금속 방어막',1.15),
 'ultimate_swift':('스위프트 절대영도 · 얼음 결정',1.35),
 'ultimate_piercer':('피어서 절대 균열 · 어두운 흡입',1.7),
}

def fade(x,attack=.025,release=.09):
 x=x.copy(); a=min(round(attack*SR),len(x)//2); r=min(round(release*SR),len(x)//2)
 x[:a]*=np.sin(np.linspace(0,np.pi/2,a))**2
 x[-r:]*=np.cos(np.linspace(0,np.pi/2,r))**2
 return x

def noise(d,lo,hi,seed):
 n=round(d*SR); f=np.fft.rfftfreq(n,1/SR)
 x=np.random.default_rng(seed).normal(size=n)
 response=(1-np.exp(-(f/lo)**4))/(1+(f/hi)**8)
 return np.fft.irfft(np.fft.rfft(x)*response,n=n)

def sweep(d,start,end,seed):
 """Overlap-add noise with a moving broad bandpass; no tonal carrier."""
 n=round(d*SR); size=1024; hop=256
 raw=np.random.default_rng(seed).normal(size=n+size)
 out=np.zeros(n+size); weight=np.zeros(n+size); win=np.hanning(size)
 f=np.fft.rfftfreq(size,1/SR)
 for at in range(0,n,hop):
  u=at/max(n-1,1); center=start*(end/start)**u
  response=np.exp(-.5*(np.log(np.maximum(f,1)/center)/.48)**2)
  block=np.fft.irfft(np.fft.rfft(raw[at:at+size]*win)*response,n=size)
  out[at:at+size]+=block*win; weight[at:at+size]+=win**2
 out=out[:n]/np.maximum(weight[:n],.15)
 return fade(out,.045,.10)

def oscillator(d,hz,end=None,partials=(1,.12)):
 t=np.arange(round(d*SR))/SR
 freq=np.full(len(t),hz) if end is None else hz*(end/hz)**(t/d)
 phase=2*np.pi*np.cumsum(freq)/SR
 x=sum(g*np.sin(phase*(i+1)) for i,g in enumerate(partials))
 return fade(x*np.exp(-3.8*t/d),.012,.10)

def put(out,y,at,gain=1):
 i=round(at*SR); n=min(len(y),len(out)-i)
 if n>0: out[i:i+n]+=y[:n]*gain

def make(key,variant=0):
 if key in ['enemy_dash','rush']:
  d=[.32,.34,.36,.38][variant]
  heavier=key=='rush'
  y=sweep(d,2100-variant*160 if not heavier else 1550-variant*100,
          620+variant*80 if not heavier else 380+variant*60,10220+variant+20*heavier)
  t=np.linspace(0,1,len(y)); y*=np.sin(np.pi*t)**1.4
  return fade(y,.05,.095)
 d=ULTIMATES[key][1]; out=np.zeros(round(d*SR))
 if key=='ultimate_orion':
  put(out,sweep(.60,450,2600,11),0,.7)
  for j,at in enumerate([.07,.19,.30,.40,.49]):
   put(out,oscillator(.025,1600 if j%2 else 1150,partials=(1,.2)),at,.13)
  put(out,oscillator(.35,115,65),.60,.5)
  put(out,noise(.24,200,900,12)*np.exp(-np.arange(round(.24*SR))/SR*18),.60,.25)
 elif key=='ultimate_flare':
  put(out,oscillator(.8,115,46),0,.95)
  fire=noise(1.5,130,2100,22); t=np.arange(len(fire))/SR
  fire*=np.exp(-2.6*t)*( .75+.15*np.sin(2*np.pi*17*t)+.10*np.sin(2*np.pi*29*t))
  put(out,fade(fire,.025,.22),.02,.7)
 elif key=='ultimate_splitter':
  put(out,fade(noise(.16,350,3800,31),.012,.07),0,.75)
  put(out,oscillator(.9,98,48),.015,.65)
  put(out,fade(noise(1.12,65,650,32)*np.exp(-np.arange(round(1.12*SR))/SR*3),.02,.18),.04,.9)
 elif key=='ultimate_titan':
  for hz,gain in [(180,.8),(271,.4),(413,.24),(587,.12)]:
   put(out,oscillator(.95,hz,partials=(1,.08)),.035,gain)
  put(out,fade(noise(.12,400,2500,41),.018,.06),0,.4)
  put(out,sweep(.32,400,1000,42),.02,.25)
 elif key=='ultimate_swift':
  put(out,sweep(.65,900,3900,51),0,.4)
  for j,hz in enumerate([1046.5,1568,2093,2637,3136]):
   put(out,oscillator(.38,hz,partials=(1,.07)),.04+j*.13,.17-j*.018)
  put(out,fade(noise(.23,1800,5000,52),.04,.13),.16,.18)
 elif key=='ultimate_piercer':
  put(out,sweep(1.15,1400,160,61),0,.7)
  t=np.arange(round(1.55*SR))/SR
  hum=(np.sin(2*np.pi*72*t+1.1*np.sin(2*np.pi*2.5*t))+.22*np.sin(2*np.pi*109*t))
  put(out,fade(hum*np.sin(np.pi*t/1.55)**1.4,.08,.25),.07,.35)
  put(out,oscillator(.38,105,45),1.12,.45)
 return fade(out,.015,.14)
