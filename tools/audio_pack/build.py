"""Reproducible edited CC0 SFX, Godot library and portable listening collection.
No original game audio or gameplay files are overwritten. Requires numpy, soundfile.
"""
from pathlib import Path
import sys, io, json, zipfile, hashlib, wave, html, shutil
import numpy as np
from clean_voice import make as clean_voice
from design_1022 import make as design_1022, ULTIMATES
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / 'deps'))
import soundfile as sf
ROOT = HERE.parents[1]
OUT = ROOT / 'assets/audio/sfx'
LISTEN = HERE / 'listen'
SR = 48000
SELECTED_B = {'shoot':-38, 'hit_enemy':-40, 'kill':-36, 'hurt':-31}
PACKS = {p.stem: zipfile.ZipFile(p) for p in (HERE/'sources').glob('*.zip')}

def source(pack, name, rate=1.0, duration=1.0, cutoff=6500):
    x, sr = sf.read(io.BytesIO(PACKS[pack].read('Audio/'+name+'.ogg')), always_2d=True)
    x=x.mean(axis=1)
    nonzero=np.flatnonzero(np.abs(x)>max(0.0005,np.max(np.abs(x))*0.008))
    if len(nonzero): x=x[max(0,nonzero[0]-int(sr*.002)):nonzero[-1]+1]
    n=min(int(duration*SR),int(len(x)/sr*SR/rate))
    x=np.interp(np.arange(n)*sr*rate/SR,np.arange(len(x)),x)
    # Smooth frequency-domain rolloffs; band limit before nonlinear saturation.
    f=np.fft.rfftfreq(len(x),1/SR)
    filt=(1-np.exp(-(f/55)**4))/(1+(f/cutoff)**6)
    x=np.fft.irfft(np.fft.rfft(x)*filt,n=len(x))
    return fade(x)

def fade(x, attack=.003, release=.035):
    x=x.copy(); a=min(int(attack*SR),len(x)//3); r=min(int(release*SR),len(x)//2)
    if a: x[:a]*=np.sin(np.linspace(0,np.pi/2,a))**2
    if r: x[-r:]*=np.cos(np.linspace(0,np.pi/2,r))**2
    return x

def tone(duration, start, end, strength=.2):
    t=np.arange(int(duration*SR))/SR
    freq=start*(end/start)**(t/max(duration,1/SR))
    phase=2*np.pi*np.cumsum(freq)/SR
    return fade((np.sin(phase)+.12*np.sin(phase*2))*np.exp(-t*5/duration)*strength,.004,.04)

def mix(parts):
    x=np.zeros(max(int(delay*SR)+len(y) for y,delay,gain in parts))
    for y,delay,gain in parts:
        i=int(delay*SR); x[i:i+len(y)]+=y*gain
    return x

# id, Korean name, group, source pack/file, duration, pitch, RMS dBFS, cooldown,
# category bus, priority, simultaneous voices. Pitch describes OFFLINE editing.
ROWS = [
('shoot','주포 · 네온 펄스','01_무기','s','laserSmall_000',.19,1.25,-30,.065,'Shot',1,3),
('drone','드론 · 가벼운 금속 펄스','01_무기','s','laserSmall_003',.13,1.65,-32,.11,'Shot',1,2),
('hit_enemy','적 명중 · 크리스탈 탭','01_무기','s','impactMetal_002',.11,1.6,-32,.065,'Hit',1,3),
('crit','치명타 · 날카로운 탭','01_무기','u','glass_002',.18,1.3,-28,.14,'Hit',2,2),
('kill','적 파괴 · 짧은 파편','01_무기','s','explosionCrunch_001',.28,1.4,-28,.09,'Hit',2,3),
('enemy_shoot','적 발사 · 낮은 펄스','02_위험','s','laserRetro_002',.22,.87,-28,.12,'Enemy',2,2),
('sniper','저격 발사 · 긴 에너지 탄','02_위험','s','laserLarge_003',.48,1.15,-25,.25,'Enemy',3,2),
('laser','적 레이저 · 절삭음','02_위험','s','laserLarge_000',.55,.9,-26,.35,'Enemy',3,2),
('dash','플레이어 대시 · 짧은 바람','03_기동방어','s','thrusterFire_000',.22,1.6,-27,.10,'Shield',3,2),
('enemy_dash','적 돌진 · 낮은 추진음','02_위험','s','thrusterFire_002',.32,.82,-26,.20,'Enemy',3,2),
('rush','연속 돌진 · 무거운 추진음','02_위험','s','thrusterFire_004',.42,.7,-25,.3,'Enemy',3,2),
('teleport','순간이동 · 공간 굴절','02_위험','s','computerNoise_002',.38,1.1,-27,.22,'Enemy',2,2),
('explosion','폭발 · 압축 충격','02_위험','s','explosionCrunch_003',.55,.9,-24,.22,'Enemy',3,2),
('mine','공허지뢰 · 저음 파열','02_위험','s','lowFrequency_explosion_000',.6,1.2,-25,.3,'Enemy',3,2),
('wave','충격파 · 둥근 에너지 파동','02_위험','s','forceField_002',.5,.8,-26,.35,'Enemy',3,2),
('gravity_pull','중력 · 흡입 굴절','02_위험','s','spaceEngineLow_001',.65,1.2,-29,.7,'Enemy',2,1),
('hatch','부화 · 분리 신호','02_위험','s','slime_000',.32,1.5,-28,.3,'Enemy',2,2),
('shield_cast','방어막 생성 · 에너지 상승','03_기동방어','s','forceField_000',.46,1.1,-26,.4,'Shield',3,2),
('shield_hit','방어막 피격 · 유리 공명','03_기동방어','s','forceField_003',.21,1.5,-27,.16,'Shield',4,2),
('shield_break','방어막 파괴 · 공명 붕괴','03_기동방어','u','glass_006',.6,.75,-24,.4,'Shield',5,1),
('hurt','플레이어 피격 · 둔한 충격','03_기동방어','s','impactMetal_000',.30,.7,-24,.22,'Hit',5,1),
('burn','지속 화상 · 억제된 지직음','03_기동방어','s','computerNoise_001',.17,1.4,-30,.45,'Hit',2,1),
('parry','패링 · 밝은 반사음','03_기동방어','u','glass_004',.35,1.3,-25,.25,'Shield',4,1),
('phase','회피 · 얇은 위상음','03_기동방어','s','forceField_004',.23,1.5,-28,.25,'Shield',3,1),
('revive','부활 · 복구 코드','03_기동방어','u','confirmation_003',.8,.85,-23,.8,'Shield',6,1),
('death','플레이어 사망 · 코어 붕괴','03_기동방어','s','explosionCrunch_004',1.15,.7,-22,1.5,'Hit',7,1),
('chain','전기 연쇄 · 짧은 아크','04_특성스킬','s','computerNoise_003',.18,1.8,-29,.12,'Shot',2,2),
('freeze','빙결 · 맑은 결정음','04_특성스킬','u','glass_003',.45,1.2,-27,.35,'Shot',3,2),
('blast','폭발 특성 · 작은 충격','04_특성스킬','s','explosionCrunch_000',.38,1.2,-27,.22,'Shot',2,2),
('nova','노바 · 에너지 확산','04_특성스킬','s','forceField_001',.7,.8,-25,.5,'Shot',4,1),
('singularity','특이점 · 낮은 흡입','04_특성스킬','s','spaceEngineLow_003',.9,.8,-26,.8,'Shot',4,1),
('sun','태양 광선 · 부드러운 빔','04_특성스킬','s','laserLarge_002',.65,.8,-26,.45,'Shot',3,1),
('judgment','심판 · 깊은 파열','04_특성스킬','s','lowFrequency_explosion_001',.85,.95,-24,.7,'Shot',4,1),
('execute','처형 · 절단 신호','04_특성스킬','s','laserRetro_004',.32,.85,-27,.3,'Shot',3,1),
('ultimate','궁극기 발동 · 코어 방출','04_특성스킬','s','forceField_001',.9,.7,-23,.8,'Shield',6,1),
('ultimate_ready','궁극기 준비 · 3음 신호','04_특성스킬','u','confirmation_002',.6,1.1,-24,1,'Shield',5,1),
('xp','경험치 · 작은 유리 방울','05_성장보상','u','pluck_001',.13,1.65,-32,.09,'Hit',1,2),
('buff','버프 획득 · 맑은 확인음','05_성장보상','u','confirmation_001',.35,1.25,-27,.3,'Hit',3,1),
('levelup','레벨업 · 상승 아르페지오','05_성장보상','u','confirmation_003',.7,1.1,-24,.5,'Hit',5,1),
('card_deal','카드 등장 · 얇은 스윕','05_성장보상','u','open_003',.25,1.4,-28,.25,'Hit',3,1),
('card_flip','카드 뒤집기 · 짧은 스냅','05_성장보상','u','switch_004',.18,1.2,-29,.12,'Hit',2,2),
('card_rare','고등급 공개 · 크리스탈 공명','05_성장보상','u','glass_005',.7,.9,-25,.5,'Hit',4,1),
('upgrade','강화 선택 · 확정 신호','05_성장보상','u','confirmation_002',.4,1.3,-26,.25,'Hit',4,1),
('divine','특전·스페셜 선택 · 긴 확인음','05_성장보상','u','confirmation_004',.75,1.0,-24,.5,'Hit',5,1),
('boss','보스 등장 · 경고 코드','06_보스','s','spaceEngineLarge_002',1.25,.85,-23,1.5,'Enemy',6,1),
('boss_skill','보스 패턴 예고 · 2음 경고','06_보스','s','computerNoise_000',.42,.8,-26,.45,'Enemy',4,1),
('boss_laser','보스 빔 · 깊은 방출','06_보스','s','laserLarge_004',.8,.65,-24,.4,'Enemy',5,2),
('boss_phase','보스 전환 · 에너지 증폭','06_보스','s','spaceEngineLarge_004',1.1,.8,-23,1,'Enemy',6,1),
('boss_defeated','보스 격파 · 붕괴와 해소','06_보스','s','lowFrequency_explosion_001',1.5,.7,-22,1.5,'Enemy',7,1),
('ui_hover','버튼 포커스 · 작은 틱','07_UI','u','tick_001',.065,1.2,-34,.075,'Hit',1,1),
('ui_click','버튼 선택 · 부드러운 클릭','07_UI','u','click_003',.1,1.15,-29,.08,'Hit',2,2),
('ui_open','메뉴 열기 · 짧은 상승음','07_UI','u','open_001',.25,1.2,-28,.15,'Hit',3,1),
('ui_close','메뉴 닫기 · 짧은 하강음','07_UI','u','close_001',.23,1.15,-28,.15,'Hit',3,1),
('ambient','우주선 내부 · 아주 낮은 잔향','08_환경','s','spaceEngineLow_000',4.0,1,-43,3,'Ambient',0,1),
]

def db(x): return float(20*np.log10(max(float(x),1e-10)))

# Soft revision requested after human listening: replace blasts and resonant buzzes,
# rather than merely turning the same abrasive recordings down.
SOFT_THUDS = {'kill':(.12,185), 'explosion':(.25,115), 'blast':(.18,140),
              'mine':(.28,100), 'death':(.45,92), 'boss_defeated':(.55,100),
              'judgment':(.30,110)}
SOFT_PULSES = {'shoot':(.10,380), 'drone':(.08,500), 'enemy_shoot':(.12,270),
               'laser':(.20,240), 'sniper':(.18,300), 'boss_laser':(.28,150),
               'sun':(.22,280), 'execute':(.12,440),
               'chain':(.09,550), 'burn':(.09,300), 'teleport':(.16,420),
               'gravity_pull':(.20,160), 'singularity':(.28,140),
               'shield_cast':(.22,410), 'shield_hit':(.12,350),
               'shield_break':(.26,230), 'wave':(.22,210), 'phase':(.12,430),
               'ultimate':(.35,290), 'boss':(.45,180), 'boss_phase':(.40,210),
               'boss_skill':(.18,330)}

def rounded_pulse(length, hz, variant, textured=False):
    t=np.arange(int(length*SR))/SR
    # A very small pitch fall, no broad laser sweep or long ringing tail.
    body=tone(length,hz*(1+.02*variant),hz*.83,.65)
    if textured:
        rng=np.random.default_rng(2190+variant)
        noise=rng.normal(0,.06,len(t))*np.exp(-t*9/length)
        body+=fade(noise,.012,.05)
    return fade(body,.012,.065)

def soft_lowpass(x, cutoff):
    f=np.fft.rfftfreq(len(x),1/SR)
    # Applied AFTER the mild nonlinear processing so it also removes new harmonics.
    response=(1-np.exp(-(f/65)**4))/(1+(f/cutoff)**8)
    return np.fft.irfft(np.fft.rfft(x)*response,n=len(x))

def build():
    OUT.mkdir(parents=True,exist_ok=True); LISTEN.mkdir(parents=True,exist_ok=True)
    manifest={}; metrics=[]
    phase,_=sf.read(OUT/'06_보스/boss_phase_01.wav')
    gun,_=sf.read(OUT/'01_무기/shoot_01.wav')
    rows=ROWS+[(key,label,'04_특성스킬','s','forceField_001',seconds,1,-25,.8,'Shield',6,1)
               for key,(label,seconds) in ULTIMATES.items()]
    for row in rows:
        key,label,group,pack,name,length,pitch,rms,cooldown,bus,priority,voices=row
        rms -= 8 if key in ['shoot','drone','hit_enemy','kill','xp','chain','burn'] else 5
        cooldown = max(cooldown, .16 if priority <= 2 else .25)
        voices = min(voices, 2 if key=='shoot' else 1)
        length = min(length, .28 if key in ['shoot','drone','laser','sniper','boss_laser','sun','enemy_shoot','execute'] else length)
        if key=='enemy_dash': label='적 돌진 · 짧은 이동 신호'
        if key=='rush': label='연속 돌진 · 낮은 이동 신호'
        if key=='burn': label='지속 화상 · 작은 두 박자'
        if key=='kill': label='적 처치 · 작은 톡'
        if key=='explosion': label='폭발 · 둥근 충격'
        pack={'s':'sci-fi-sounds','u':'interface-sounds'}[pack]
        variants=4 if key in ['enemy_dash','rush'] else 3 if key in ['shoot','hit_enemy','kill','xp','chain'] else 1
        if key in ['enemy_dash','rush']:
            voices=2; cooldown=.065; rms=-44 if key=='enemy_dash' else -43
            label='돌진 운석 · 슈욱' if key=='enemy_dash' else '차원 추격자 · 낮은 슈욱'
        files=[]
        for v in range(variants):
            x=source(pack,name,pitch*[1,.96,1.04][v%3],length,5000 if key in ['shoot','xp','hit_enemy','ambient'] else 6800)
            layers=[(x,0,1)]
            if key in ['ui_hover','ui_click']:
                layers.append((tone(.045 if key=='ui_hover' else .075,1100,650,.12),0,1))
            if key in ['explosion','mine','death','boss_defeated','blast','judgment']:
                layers.append((tone(length,110,42,.22),0,1))
            if key in ['levelup','ultimate_ready','revive','divine','boss_defeated']:
                for i,f in enumerate([523.25,659.25,783.99]): layers.append((tone(.32,f,f,.13),.07+i*.1,1))
            if key in ['boss','boss_skill','boss_phase']:
                for i in range(2): layers.append((tone(.22,220,185,.16),i*.22,1))
            if key in ['shield_cast','parry','freeze','card_rare','ultimate']:
                layers.append((x,.065,.16)); layers.append((x,.12,.07))
            x=mix(layers); x-=x.mean()
            replacement = key in SOFT_THUDS or key in SOFT_PULSES
            if key in SOFT_THUDS:
                seconds,hz=SOFT_THUDS[key]; x=rounded_pulse(seconds,hz,v,True)
            elif key in SOFT_PULSES:
                seconds,hz=SOFT_PULSES[key]; x=rounded_pulse(seconds,hz,v)
            dry, family = clean_voice(key,v%3)
            if dry is not None:
                x=dry
                replacement=True
            if key in ULTIMATES or key in ['enemy_dash','rush']:
                x=design_1022(key,v); replacement=True
                family='ultimate-designed' if key in ULTIMATES else 'noise-whoosh'
            cutoff=1200 if family=='muted-impact' else 3200 if family=='short-glass' else 2400
            if key in ULTIMATES: cutoff=4800
            # Linear filtering preserves identity without adding saturation harmonics.
            x=soft_lowpass(x,cutoff)
            active=x[np.abs(x)>.01*np.max(np.abs(x))]
            x*=10**(rms/20)/max(np.sqrt(np.mean(active**2)),1e-8)
            x*=min(1,10**(-18/20)/max(np.max(np.abs(x)),1e-8))
            x=fade(x,.002,.012)
            if key in ULTIMATES:
                # Match BOTH peak and average to the existing phase transition.
                x*=min(1,max(abs(phase))/max(abs(x)),np.sqrt(np.mean(phase**2))/np.sqrt(np.mean(x*x)))
            elif key in ['enemy_dash','rush']:
                x*=min(1,max(abs(gun))*.70/max(abs(x)))
            if key=='ambient':
                # Fade is deliberate: separated low bed pulses, no abruptly looping seam.
                x=fade(x,.4,.5)
            filename=f'{key}_{v+1:02}.wav'; rel=group+'/'+filename
            path=OUT/rel; path.parent.mkdir(exist_ok=True)
            sf.write(path,x,SR,subtype='PCM_16')
            # User selected prototype B. Preserve the auditioned PCM exactly,
            # including all existing variant slots; no extra EQ or pitch change.
            if key in SELECTED_B:
                shutil.copy2(HERE/'prototypes_r4'/f'B_{key}.wav',path)
            sample,sr=sf.read(path)
            metrics.append({'id':key,'file':rel,'seconds':round(len(sample)/sr,4),'peak_dbfs':round(db(np.max(np.abs(sample))),2),'rms_dbfs':round(db(np.sqrt(np.mean(sample**2))),2),'dc':float(sample.mean()),'clipped_samples':int(np.sum(np.abs(sample)>=.999)),'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
            files.append(rel)
            dest=LISTEN/rel; dest.parent.mkdir(exist_ok=True); shutil.copy2(path,dest)
        manifest[key]={'label':label,'group':group,'files':files,'bus':bus,'priority':priority,'voices':voices,'cooldown':cooldown,'source':'original dry synthesis' if replacement else f'{pack}/Audio/{name}.ogg','target_active_rms_dbfs':rms,'offline_pitch':None if replacement else pitch,'revision':'clean-r3','family':family,'lowpass_hz':cutoff}
        if key in SELECTED_B:
            manifest[key].update(selected_prototype='R4-B', family='short-sf-sweep',
                                 target_active_rms_dbfs=SELECTED_B[key], lowpass_hz=None,
                                 variant_policy='identical auditioned B in each slot')
        if key in ULTIMATES or key in ['enemy_dash','rush']:
            manifest[key].update(revision='SFX-20261022',source='original designed synthesis')
        if key in ['enemy_dash','rush']:
            manifest[key].update(pitch_random=.04,voice_group='whoosh',group_voices=2)
    # Explicit preload dependencies ensure every cue is included by Godot exports.
    lines=['extends RefCounted','## Generated by tools/audio_pack/build.py; edit the recipe, not this file.','const CUES := {']
    for key,entry in manifest.items():
        streams=', '.join('preload("res://assets/audio/sfx/'+p+'")' for p in entry['files'])
        extras=', "pitch_random": 0.04, "voice_group": "whoosh", "group_voices": 2' if key in ['enemy_dash','rush'] else ''
        lines.append(f'\t"{key}": {{"streams": [{streams}], "bus": "{entry["bus"]}", "priority": {entry["priority"]}, "voices": {entry["voices"]}, "cooldown": {entry["cooldown"]}{extras}}},')
    lines.append('}')
    (OUT/'library.gd').write_text('\n'.join(lines)+'\n',encoding='utf-8')
    (HERE/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8')
    (HERE/'audio_metrics.json').write_text(json.dumps(metrics,ensure_ascii=False,indent=2),encoding='utf-8')
    licenses=[]
    for name,z in PACKS.items(): licenses.append(f'\n=== {name} ===\n'+z.read('License.txt').decode())
    (LISTEN/'LICENSES.txt').write_text('Edited and layered from Kenney CC0 sources. Synth layers created for this project.\n'+''.join(licenses),encoding='utf-8')
    shutil.copy2(HERE/'sources/provenance.json',LISTEN/'sources.json')
    shutil.copy2(HERE/'manifest.json',LISTEN/'manifest.json')
    shutil.copy2(LISTEN/'LICENSES.txt',OUT/'LICENSES.txt')
    catalog(manifest)
    # Worst-case demonstration is offline, not a claim of live recording.
    demo=np.zeros(SR*12)
    def place(key,t,gain=1):
        y,_=sf.read(OUT/manifest[key]['files'][0]); start=int(t*SR); end=min(len(demo),start+len(y)); demo[start:end]+=y[:end-start]*gain
    for t in np.arange(.4,9,.12): place('shoot',t,.7)
    for t in np.arange(.5,8.8,.18): place('hit_enemy',t,.7)
    for t in np.arange(.9,8,.45): place('kill',t,.7); place('xp',t+.1,.7)
    for key,t in [('dash',1.4),('shield_hit',2.3),('enemy_shoot',3),('chain',3.7),('explosion',4.5),('hurt',5.4),('shield_break',6.1),('ultimate_ready',7),('ultimate',7.8),('levelup',9.5),('card_deal',10.5),('upgrade',11)]: place(key,t,.7)
    demo_peak=db(np.max(np.abs(demo)))
    sf.write(LISTEN/'00_전투_혼합_미리듣기.wav',fade(demo),SR,subtype='PCM_16')
    report={'cues':len(manifest),'wav_files':len(metrics),'sample_rate':SR,'format':'mono PCM16','total_clipped':sum(m['clipped_samples'] for m in metrics),'max_peak_dbfs':max(m['peak_dbfs'] for m in metrics),'demo_peak_dbfs':demo_peak,'human_listening':'PENDING'}
    (HERE/'build_report.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
    archive=shutil.make_archive(str(HERE/'Stellaria_SFX_20261022'),'zip',LISTEN)
    print(json.dumps(report,ensure_ascii=False)); print(archive)

def catalog(manifest):
    parts=[]
    for group in sorted({e['group'] for e in manifest.values()}):
        parts.append(f'<section><h2>{group[3:]}</h2>')
        for key,e in manifest.items():
            if e['group']!=group: continue
            links=' '.join(f'<a href="{p}" download>WAV {i+1}</a>' for i,p in enumerate(e['files']))
            variants=''.join(f'<audio controls preload="none" src="{p}" aria-label="{html.escape(e["label"])} 변형 {i+1}"></audio>' for i,p in enumerate(e['files']))
            parts.append(f'<article data-search="{html.escape(e["label"])} {key}"><div><h3>{html.escape(e["label"])}</h3><small>{key} · {e["bus"]}</small><p>{links}</p></div><div>{variants}</div></article>')
        parts.append('</section>')
    page='''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>STELLARIA 효과음 청취실</title>
<style>body{margin:0;background:#090e1c;color:#e3edf8;font:16px system-ui,sans-serif}main{max-width:1040px;margin:auto;padding:40px 24px}h1{font-size:30px;letter-spacing:2px}p{line-height:1.7;color:#afc1d4}h2{margin-top:48px;color:#8ce7e2}article{display:grid;grid-template-columns:1fr 340px;gap:20px;padding:20px 0;border-bottom:1px solid #25314b}h3{margin:0 0 8px;font-size:17px}small{color:#91a4be}audio{display:block;width:100%;margin:7px 0}a{color:#8ce7e2;margin-right:12px}input,button{background:#152038;color:#fff;border:1px solid #52617c;border-radius:6px;padding:12px;font:inherit}input{width:60%;margin:18px 10px 10px 0}.intro{border-left:3px solid #8ce7e2;padding-left:20px} @media(max-width:650px){article{grid-template-columns:1fr}input{width:90%}}</style>
<main><small>SOUND DESIGN / 2026.10.21</small><h1>STELLARIA 효과음 청취실</h1><div class="intro"><p>네온 우주 전투를 위한 짧고 절제된 효과음. 자동 재생은 없습니다.<br>처음에는 기기 음량을 낮게 두고 시작하세요. 발사·경험치는 의도적으로 조용하고, 위험·성장 신호는 더 또렷합니다.<br>여기서는 파일 자체를 재생합니다. 게임에서는 추가 헤드룸, 카테고리 음량, 동시 재생 제한이 적용됩니다.</p></div>
<h2>전투 혼합 미리듣기 · 12초</h2><p>발사 → 방어막 → 연쇄 → 폭발 → 궁극기 → 레벨업. 실제 플레이 녹음이 아닌 오프라인 구성 예시입니다.</p><audio controls preload="none" src="00_전투_혼합_미리듣기.wav"></audio>
<input id="search" type="search" placeholder="효과 이름 / ID 검색" aria-label="효과음 검색"><button id="stop">모두 정지</button>
'''+''.join(parts)+'''<footer><p>원본: <a href="https://kenney.nl/assets/sci-fi-sounds">Kenney Sci-fi Sounds</a><a href="https://kenney.nl/assets/interface-sounds">Interface Sounds</a> · CC0.<br>트리밍, 대역 제한, 피치 조정, 레이어링, 페이드, 레벨 조정 적용. BGM은 변경하지 않았습니다.<br><a href="LICENSES.txt">라이선스</a><a href="manifest.json">편집·용도 목록</a><a href="sources.json">원본 출처</a><br>자동 수치 검증과 실제 귀로 듣는 평가는 별개입니다. 최종 청감 확인은 사용자가 해주세요.</p></footer></main>
<script>const all=[...document.querySelectorAll('audio')];all.forEach(a=>a.addEventListener('play',()=>all.forEach(b=>{if(a!==b)b.pause()})));document.querySelector('#stop').onclick=()=>all.forEach(a=>{a.pause();a.currentTime=0});document.querySelector('#search').oninput=e=>document.querySelectorAll('article').forEach(a=>a.hidden=!a.dataset.search.toLowerCase().includes(e.target.value.toLowerCase()));</script></html>'''
    page=page.replace('<main>', '<style>article[hidden]{display:none}</style><main>', 1)
    page=page.replace('STELLARIA 효과음 청취실</h1>', 'STELLARIA 효과음 청취실 · 발사·명중·처치·피격 B 적용</h1>')
    page=page.replace('네온 우주 전투를 위한 짧고 절제된 효과음.', '추진 잔향 없이 짧게 끝나는 이동음, 또렷한 발사음, 건조한 UI 클릭, 유리 타격과 다중 음정 신호로 소리 계열을 구분했습니다. 지속 환경음은 꺼져 있습니다.')
    (LISTEN/'index.html').write_text(page,encoding='utf-8')

if __name__=='__main__': build()
