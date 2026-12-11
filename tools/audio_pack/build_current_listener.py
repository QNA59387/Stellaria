"""Build a zero-install browser page for every WAV currently in the game pack."""
from pathlib import Path
import html
import os

ROOT = Path(__file__).resolve().parents[2]
AUDIO = ROOT / "assets/audio/sfx"
OUT = Path(__file__).resolve().parent / "listen_current"
OUT.mkdir(exist_ok=True)
files = sorted((p for p in AUDIO.rglob("*.wav") if "09_generated_light_source" not in p.parts), key=lambda p: str(p).lower())
groups = {}
for path in files:
    group = path.relative_to(AUDIO).parts[0]
    groups.setdefault(group, []).append(path)

CATEGORY_NAMES = {
    "01_전투": "플레이어 기본 공격과 피격",
    "02_위험": "적 공격과 위험 경고",
    "03_기동방어": "기동·방어·생존",
    "04_특성스킬": "기체 특수 공격과 특성",
    "05_성장보상": "카드·성장·보상",
    "06_보스": "보스 전투",
    "07_UI": "메뉴와 UI",
    "08_환경": "환경과 배경",
    "09_generated_light": "개선된 최신 효과음",
}
EXACT_NAMES = {
    "orion_disrupt": "오리온 집중 교란 특수탄",
    "shoot_refined": "오리온 기본 공격 증폭",
    "flame_clean": "플레어 화염 기본 공격",
    "ship_special_clean": "기체 특수 공격",
    "enemy_single_clean": "단발 운석 공격",
    "enemy_rapid_clean": "연사 운석 공격",
    "enemy_scatter_clean": "산탄 운석 공격",
    "pulse_core_clean": "성운 포격 공격",
    "blackhole_absorb_clean": "블랙홀 탄환 흡수",
    "blackhole_collapse": "블랙홀 붕괴",
    "warning_general": "일반 위험 경고",
    "warning_lethal": "치명적 공격 경고·저격 경고 원본",
    "card_roll_clean": "고등급 카드 등장 예고",
    "card_flip": "카드 공개·뒤집기",
    "card_rare": "고등급 카드 확정",
    "card_hover": "카드에 마우스 올리기",
    "dash": "플레이어 대시",
    "enemy_dash": "적 돌진",
    "rush": "차원 추격자 돌진",
    "sniper": "저격 운석 발사",
    "laser": "레이저 발사",
    "boss_skill": "보스 특수 공격",
    "boss_laser": "보스 레이저",
    "boss_phase": "보스 단계 전환",
    "boss_defeated": "보스 처형·격파",
    "ultimate_orion": "오리온 궁극기",
    "ultimate_flare": "플레어 궁극기",
    "ultimate_splitter": "스플리터 궁극기",
    "ultimate_titan": "타이탄 궁극기",
    "ultimate_swift": "스위프트 궁극기",
    "ultimate_piercer": "피어서 궁극기",
}

def korean_label(path: Path) -> str:
    stem = path.stem
    # Variant numbers do not change the gameplay meaning of a cue.
    split = stem.rsplit("_", 1)
    variant = split[-1] if split[-1].isdigit() else ""
    base = split[0] if variant else stem
    if base in EXACT_NAMES:
        suffix = " · 변형 %s" % variant if variant else ""
        return EXACT_NAMES[base] + suffix
    category = CATEGORY_NAMES.get(path.relative_to(AUDIO).parts[0], "게임")
    return "%s 효과음%s" % (category, " · 변형 %s" % variant if variant else "")

parts = ["""<!doctype html><meta charset='utf-8'><title>STELLARIA 전체 효과음</title>
<style>body{margin:0;background:#07101b;color:#eaf6ff;font:15px system-ui}header{position:sticky;top:0;background:#0b1727ee;padding:18px 26px;border-bottom:1px solid #36cfff}main{padding:18px 26px}h2{color:#67ddff;margin-top:28px}.row{display:grid;grid-template-columns:280px 1fr;gap:18px;align-items:center;padding:8px 12px;margin:5px 0;background:#0d1c2b;border-left:3px solid #8c6cff}.name{overflow-wrap:anywhere}audio{width:100%;height:34px}small{color:#9db0c4}</style>
<header><b>STELLARIA 전체 효과음</b> <small>— 하나를 재생하면 이전 소리는 자동 정지</small></header><main>"""]
for group, paths in groups.items():
    parts.append(f"<h2>{html.escape(CATEGORY_NAMES.get(group, group))}</h2>")
    for path in paths:
        # Query by mtime so a browser refresh cannot reuse an older WAV after a
        # same-name listening revision.
        rel = Path(os.path.relpath(path, OUT)).as_posix() + "?v=" + str(path.stat().st_mtime_ns)
        label = korean_label(path)
        source = path.relative_to(AUDIO).as_posix()
        parts.append(f"<div class='row'><div class='name'><b>{html.escape(label)}</b><br><small>{html.escape(source)}</small></div><audio controls preload='none' src='{html.escape(rel)}'></audio></div>")
parts.append("""</main><script>document.addEventListener('play',e=>{if(e.target.tagName==='AUDIO')document.querySelectorAll('audio').forEach(a=>{if(a!==e.target)a.pause()})},true)</script>""")
(OUT / "index.html").write_text("\n".join(parts), encoding="utf-8")
print(f"listed {len(files)} WAV files in {OUT / 'index.html'}")
