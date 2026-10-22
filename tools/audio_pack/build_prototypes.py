"""Offline alternatives only. Never writes runtime assets or the current listening pack."""
from pathlib import Path
import json, wave, hashlib, shutil, zipfile
import numpy as np

HERE=Path(__file__).resolve().parent
OUT=HERE/'prototypes_r4'
SR=48000
OUT.mkdir(exist_ok=True)
KINDS={'shoot':'발사','hit_enemy':'적 명중','kill':'적 처치','hurt':'플레이어 피격'}
STYLES=[('A','건조한 클릭형','음정감 없이 짧게 닫히는 클릭. 가장 절제된 방향.'),
        ('B','짧은 SF 탄환형','고정된 종소리 대신 아주 짧은 음정 이동. 전자적인 방향.'),
        ('C','작은 파편형','작은 입자 두세 개가 부서지는 질감. 금속성 울림 없음.'),
        ('D','부드러운 공기형','둥근 진폭의 가벼운 공기 타격. 긴 추진 잔향 없음.')]
metrics=[]

def noise(seconds, low, high, seed):
    n=round(seconds*SR)
    x=np.random.default_rng(seed).normal(size=n)
    f=np.fft.rfftfreq(n,1/SR)
    response=(1-np.exp(-(f/low)**4))/(1+(f/high)**8)
    return np.fft.irfft(np.fft.rfft(x)*response,n=n)

def envelope(x, attack=.003, decay=5):
    n=len(x); t=np.arange(n)/n
    x=x*np.exp(-decay*t)
    a=min(round(attack*SR),n//3); r=min(round(.012*SR),n//3)
    x[:a]*=np.sin(np.linspace(0,np.pi/2,a))**2
    x[-r:]*=np.cos(np.linspace(0,np.pi/2,r))**2
    return x

def make(style,key):
    i=list(KINDS).index(key)
    if style=='A':
        d=[.038,.027,.063,.085][i]
        return envelope(noise(d,[650,950,400,220][i],[2400,2800,1800,1200][i],101+i),.002,7)
    if style=='B':
        d=[.055,.034,.085,.105][i]
        t=np.arange(round(d*SR))/SR
        start=[1450,1700,1050,750][i]; end=[650,1050,440,280][i]
        freq=start*(end/start)**(t/d)
        phase=2*np.pi*np.cumsum(freq)/SR
        # Brief sweeping carrier, not a struck fixed-frequency resonator.
        return envelope(np.sin(phase)+.12*np.sin(phase*1.8),.003,4)
    if style=='C':
        d=[.060,.040,.095,.115][i]
        x=np.zeros(round(d*SR))
        for j,offset in enumerate(([0,.016],[0,.012],[0,.018,.038],[0,.023,.047])[i]):
            y=envelope(noise(.024,450+i*80,2400-i*240,300+i*7+j),.002,6)
            at=round(offset*SR)
            x[at:at+len(y)]+=y*(.6**j)
        return x
    d=[.065,.045,.10,.125][i]
    x=noise(d,[850,1100,550,300][i],[2100,2600,1500,1050][i],401+i)
    t=np.arange(len(x))/len(x)
    return x*np.sin(np.pi*t)**2*np.exp(-2*t)

def write(name,x,target=None):
    x=x.copy(); x-=x.mean()
    if target is not None:
        active=x[np.abs(x)>max(abs(x))*.01]
        x*=10**(target/20)/max(np.sqrt(np.mean(active**2)),1e-10)
    x*=min(1,10**(-18/20)/max(max(abs(x)),1e-10))
    # Exact silent endpoints and tiny DC correction without changing the envelope.
    a=min(96,len(x)//4)
    x[:a]*=np.linspace(0,1,a); x[-a:]*=np.linspace(1,0,a)
    pcm=np.round(x*32767).astype('<i2')
    with wave.open(str(OUT/name),'wb') as w:
        w.setparams((1,2,SR,0,'NONE','not compressed'));w.writeframes(pcm.tobytes())
    decoded=pcm.astype(float)/32768
    assert np.isfinite(decoded).all() and max(abs(decoded))<.126
    assert decoded[0]==0 and decoded[-1]==0
    assert abs(decoded.mean())<.001
    metrics.append({'file':name,'seconds':len(x)/SR,'peak_dbfs':float(20*np.log10(max(abs(decoded)))),
                    'sha256':hashlib.sha256((OUT/name).read_bytes()).hexdigest()})
    return decoded

cards=[]
for style,title,description in STYLES:
    sounds={key:write(f'{style}_{key}.wav',make(style,key),[-38,-40,-36,-31][i]) for i,key in enumerate(KINDS)}
    # Same event schedule and gains in every comparison, with silence to inspect tails.
    demo=np.zeros(SR*7)
    events=[('shoot',.3),('shoot',.65),('shoot',1),('hit_enemy',1.6),('hit_enemy',1.95),
            ('kill',2.55),('hurt',3.3)]
    for t in np.arange(4.1,6.1,.22): events.extend([('shoot',t),('hit_enemy',t+.07)])
    events.append(('kill',6.25))
    for key,t in events:
        at=round(t*SR); y=sounds[key];demo[at:at+len(y)]+=y
    write(f'{style}_mix.wav',demo)
    controls=''.join(f'<label>{label}<audio controls preload="none" src="{style}_{key}.wav"></audio></label>' for key,label in KINDS.items())
    cards.append(f'<section><h2>{style} · {title}</h2><p>{description}</p><label>7초 비교: 발사 → 명중 → 처치 → 플레이어 피격 → 연사<audio controls preload="none" src="{style}_mix.wav"></audio></label><div class="grid">{controls}</div></section>')

manifest=json.loads((HERE/'manifest.json').read_text(encoding='utf-8'))
references=[]
for key,label in {**KINDS,'crit':'치명타 명중'}.items():
    src=HERE.parents[1]/'assets/audio/sfx'/manifest[key]['files'][0]
    shutil.copy2(src,OUT/f'current_{key}.wav')
    references.append(f'<label>현재 {label}<audio controls preload="none" src="current_{key}.wav"></audio></label>')
page='''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>STELLARIA · 효과음 시안 R4</title>
<style>body{background:#090e1c;color:#e3edf8;font:16px system-ui;margin:0}main{max-width:1000px;margin:auto;padding:32px 24px}h2{color:#8ce7e2}section{padding:18px 0;border-top:1px solid #34435c}.grid{display:grid;grid-template-columns:1fr 1fr;gap:14px}audio{display:block;width:100%;margin:8px 0 16px}p{color:#b4c3d6;line-height:1.7}button{background:#21384e;color:white;border:1px solid #71bdcb;padding:12px;border-radius:6px;position:sticky;top:8px}label{display:block}a{color:#8ce7e2}@media(max-width:650px){.grid{grid-template-columns:1fr}}</style>
<main><h1>발사·타격 효과음 시안 R4</h1><p>게임에는 아직 적용하지 않았습니다. 같은 역할끼리 같은 목표 음량으로 제작했습니다.<br>추진 엔진 원음·리버브·딜레이 없이, 네 가지 질감을 비교합니다. 자동 재생 없음.<br>먼저 ‘현재 소리’에서 불편한 소리를 확인하고, 각 시안의 단독음과 연사 조합을 비교해주세요.<br>예: 발사 A / 적 명중 D / 처치 C처럼 서로 다른 시안을 골라도 됩니다.</p><button id="stop">모두 정지</button>
<section><h2>현재 소리 — 문제의 ‘땅땅’ 구분하기</h2><div class="grid">'''+''.join(references)+'</div></section>'+''.join(cards)+'''
<p>각 재생기의 메뉴에서 WAV를 저장할 수 있습니다. 비교 시안은 음질/청감 승인이 아닌 선택용입니다.</p></main><script>const all=[...document.querySelectorAll('audio')];all.forEach(a=>a.addEventListener('play',()=>all.forEach(b=>{if(a!==b){b.pause();b.currentTime=0}})));document.querySelector('#stop').onclick=()=>all.forEach(a=>{a.pause();a.currentTime=0});</script></html>'''
(OUT/'index.html').write_text(page,encoding='utf-8')
(OUT/'metrics.json').write_text(json.dumps({'prototype_files':len(metrics),'runtime_modified':False,'human_listening':'pending','files':metrics},indent=2),encoding='utf-8')
(OUT/'README.txt').write_text('STELLARIA R4 청취용 시안. 게임 미적용.\n전체 압축 해제 후 index.html을 열어주세요.\nA 클릭 / B SF / C 파편 / D 공기형. 각 4개 단독음 + 7초 조합, 현재 소리 5개 포함.\n신규 시안: 독자 합성, 리버브/딜레이 없음. 현재 소리 복사본은 비교용.\n',encoding='utf-8')
shutil.make_archive(str(HERE/'Stellaria_SFX_prototypes_r4'),'zip',OUT)
print(json.dumps({'prototypes':16,'mixes':4,'current_references':5,'peak_limit_dbfs':-18,'runtime_modified':False,'page':str(OUT/'index.html')},ensure_ascii=False))
