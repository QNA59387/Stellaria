"""Portable new-audio audition page, independent of the runtime game."""
from pathlib import Path
import sys,json,shutil,html
import numpy as np
H=Path(__file__).resolve().parent;R=H.parents[1];D=H/'listen_20261022'
sys.path.insert(0,str(H/'deps'))
import soundfile as sf
D.mkdir(exist_ok=True)
m=json.loads((H/'manifest.json').read_text(encoding='utf-8'))
music=json.loads((H/'music_1022_metrics.json').read_text(encoding='utf-8'))
cards=[]
def card(title,description,filename,ismusic=False):
 cards.append(f'<article><h3>{html.escape(title)}</h3><p>{html.escape(description)}</p><audio controls preload="none" data-music="{int(ismusic)}" src="{filename}"></audio><a href="{filename}" download>WAV 저장</a></article>')
for key in ['enemy_dash','rush']:
 for i,name in enumerate(m[key]['files']):
  dest=f'{key}_{i+1:02}.wav';shutil.copy2(R/'assets/audio/sfx'/name,D/dest)
  card(m[key]['label']+f' · 변형 {i+1}','0.32~0.38초. 게임에서는 음높이 ±4% 및 두 종류 합산 최대 2개 제한.',dest)
demo=np.zeros(48000*3)
for i in range(7):
 x,sr=sf.read(D/f'enemy_dash_{i%4+1:02}.wav');at=round((.3+i*.22)*sr)
 demo[at:at+len(x)]+=x
sf.write(D/'whoosh_overlap.wav',demo,48000,subtype='PCM_16')
card('돌진 연속 재생 예시','0.22초 간격, 최대 두 겹. 실제 게임 녹음 아님.','whoosh_overlap.wav')
for key in m:
 if key.startswith('ultimate_') and key!='ultimate_ready':
  dest=key+'.wav';shutil.copy2(R/'assets/audio/sfx'/m[key]['files'][0],D/dest)
  card(m[key]['label'],'공통 궁극기음 없이 기체별 음원만 재생. 보스 페이즈 전환음 이하로 레벨 제한.',dest)
labels=['중간 보스 2페이즈','최종 보스 2페이즈','진화한 최종 보스','각성 · 카운트다운']
for entry,label in zip(music,labels):
 dest=entry['file'];shutil.copy2(R/'assets/audio'/dest,D/dest)
 card(label,f'{entry["seconds"]:.1f}초 · {entry["bpm"]} BPM · 48마디. 기존 대응 보스 곡의 평균 음량에 맞춤.',dest,True)
 x,sr=sf.read(D/dest,always_2d=True)
 seam='loop_'+dest
 sf.write(D/seam,np.concatenate([x[-2*sr:],x[:2*sr]]),sr,subtype='PCM_16')
 card(label+' · 반복 경계','마지막 2초 → 처음 2초. 중간 이음새를 들어보세요.',seam,True)
for key in ['boss1','boss2']:
 dest='reference_'+key+'.wav';shutil.copy2(R/'assets/audio'/f'music-{key}.wav',D/dest)
 card('기존 '+key+' · 음량 비교','원본은 수정하지 않았습니다. 새 대응 곡과 비교용 복사본입니다.',dest,True)
page='''<!doctype html><html lang="ko"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>STELLARIA · 10월 22일 오디오</title>
<style>body{background:#080f1c;color:#e4eef6;font:16px system-ui;margin:0}main{max-width:1040px;margin:auto;padding:32px 24px}h2,h3,a{color:#91e3dc}p{line-height:1.65;color:#b7c6d5}.grid{display:grid;grid-template-columns:1fr 1fr;gap:22px}article{border:1px solid #293d53;border-radius:12px;padding:20px}audio{display:block;width:100%;margin:12px 0}button{padding:12px 20px;background:#1f354a;color:white;border:1px solid #77bacb;border-radius:6px;position:sticky;top:8px;margin-bottom:20px}@media(max-width:650px){.grid{grid-template-columns:1fr}}</style>
<main><h1>STELLARIA · 새 오디오 2026.10.22</h1><p>돌진 8개 · 궁극기 6종 · 보스 음악 4곡.<br>자동 재생은 없습니다. 음악은 게임 기본 재생 배율 0.245, 효과음은 -3 dB를 적용해 미리듣습니다. 사용자 음량 설정은 여기에 반영되지 않습니다.<br>수치·연결 테스트는 완료했지만 청감 승인은 아직 대기 중입니다. 실제 게임의 음악/효과음 조합도 확인해주세요.</p><button id="stop">모두 정지</button><div class="grid">'''+''.join(cards)+'''</div><p>새 음원: 독자 합성·작곡. 기존 BGM 비교본은 이 프로젝트 원본에서 복사했으며 원본 파일은 변경하지 않았습니다.</p></main>
<script>const all=[...document.querySelectorAll('audio')];all.forEach(a=>{a.volume=a.dataset.music==='1'?.245:Math.pow(10,-3/20);a.addEventListener('play',()=>all.forEach(b=>{if(a!==b){b.pause();b.currentTime=0}}))});document.querySelector('#stop').onclick=()=>all.forEach(a=>{a.pause();a.currentTime=0});</script></html>'''
(D/'index.html').write_text(page,encoding='utf-8')
(D/'README.txt').write_text('전체 압축 해제 후 index.html을 여세요. 자동재생 없음.\n새 음원은 독자 합성·작곡. 기존 BGM 두 곡은 청취 비교용이며 권리는 원본에 따릅니다.\n사람이 듣기 전까지 청감 승인 대기.\n',encoding='utf-8')
for src in ['music_1022_metrics.json','manifest.json'] :shutil.copy2(H/src,D/src)
shutil.make_archive(str(H/'Stellaria_Audio_20261022'),'zip',D)
print('LISTEN_PAGE',D/'index.html','CONTROLS',len(cards))
