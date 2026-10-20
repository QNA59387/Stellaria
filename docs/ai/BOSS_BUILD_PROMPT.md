# 보스 제작 프롬프트 (Opus용) — 2026-10-20

Sonnet 5.5가 기획만 하고 제작은 하지 않았습니다. 이 파일은 Opus 세션에 그대로 붙여 넣거나, "이 파일을 읽고 진행해"라고 지시하면 됩니다.

## 붙여 넣을 프롬프트

```
Stellaria Godot 프로젝트에서 보스 재설계를 제작해 줘. 기획은 이미 끝났고 사용자가 확정했어.

먼저 읽을 것 (순서대로):
1. CLAUDE.md, AGENTS.md
2. docs/ai/PROJECT_STATE.md, CURRENT_TASK.json, TASKS.md, TEST_PROTOCOL.md
3. docs/ai/BOSS_DESIGN.md  ← 설계의 전부. 패턴 20개, 단계 강화 규칙, 최종 보스 수정 연출, 보스바 단계, GIF 절차, 작업 순서 W1~W9.
4. 코드: scripts/combat/boss_flow.gd, boss_special.gd, special_enemies.gd, scripts/ui/boss_bar.gd, scripts/core/run.gd (보스 HUD 부분), run_state.gd

작업 규칙 (사용자 확정):
- 한 번에 W 하나씩. 각 W가 끝나면 멈추고 보고하고 사용자 확인을 받은 뒤 다음으로. 특히 W3, W5, W6은 GIF를 보여 주고 확인받는다.
- 패턴마다 전용 공격 애니메이션(보스 몸 동작)이 있어야 한다. 공용 반동 재사용 금지.
- 단계가 오르면 이전 패턴이 더 강해져야 한다 (BOSS_DESIGN.md 2절 규칙: 예고·폭발 지연 단축, 범위 확대, 탄 수 증가, 색 램프, 화면 떨림 증가).
- 패턴은 20개로 한정. 새로 늘리지 말고, 겹치는 게 보이면 합치는 것을 제안한다.
- 패턴마다 GIF를 만들어 사용자에게 보여 준다 (BOSS_DESIGN.md 8절). 패턴당 기본 / 강화 두 종.
- 패턴 선택은 랜덤 + 직전 패턴 기반 가중치(연계 ×2.5, 같은 패턴 연속 금지, 대 → 대 금지, 대 뒤 경 70%). 런 RNG만 사용.
- 최종 보스 처치: 막대 2 소진 → 슬로모션 + 번쩍 → 중앙 이동 → 회복 수정 5개. 수정 하나당 2초마다 15,000의 5%(750) 회복, 10초 유지, 부수면 막음, 수정 체력은 최근 10초 DPS × 1.6(최소 600)이어서 가장 빠른 경우 약 50% 회복. 연출은 한 번만.
- 최종 보스 체력바 2개 (15,000 + 15,000), 중간 보스 3,000 유지.
- 패턴 단계가 바뀔 때마다 보스바 외형이 바뀐다 (7절).

창 규칙: 게임 창을 절대 띄우지 마. 시각 확인은 `godot --path . --no-window --resolution 1280x720 --audio-driver Dummy --disable-vsync -s tests/<x>_capture.gd -- <prefix>`로 PNG 프레임을 저장하고 직접 읽어서 판단. 테스트는 --headless. 엔진 경로: ../.tools/godot-4.6.3/Godot_v4.6.3-stable_win64.exe.

프로젝트 규칙 (CLAUDE.md 그대로):
- 편집 전 CURRENT_TASK.json에 작업을 선점. 공식 Funplay MCP만 사용. addons/funplay_mcp/, reference/arcade/, .funplay/ 수정 금지. 인증 토큰 복사 금지.
- 증거 없이 VERIFIED 표시 금지. 구현과 검증을 구분.
- 의미 있는 단위마다 로컬 커밋 (push 절대 금지). 커밋 메시지 끝에 모델 공동 저자 줄.
- HANDOFF_LOG.md, PROJECT_STATE.md 갱신. 작업 후 CURRENT_TASK.json 정리.
- 최종 보고는 한국어: 한 일, 완료 경계, 미확인 범위, 변경 파일과 증거, 큐 진행(현재 22/31), 다음 작업과 모델, 사용자 할 일.
- 쓸데없는 문구 금지(자명한 UI 문구 삭제 원칙). 효과 요청은 문자 그대로 읽는다. 보스 패턴 변경은 사용자와 먼저 논의하고, 설계를 바꾸고 싶으면 먼저 묻는다.

시작: W1. 끝나면 보고하고 멈춘다.
```

## 참고: 알고 있어야 할 현재 코드 사실

- `BossFlow.PHASES = {13:2, 14:3}`, `PHASE_THRESHOLDS = {13:[0.5], 14:[0.67, 0.34]}`, `MID_BOSS_HEALTH = 3000`, `FINAL_BOSS_HEALTH = 30000`. 최종 보스를 막대 2개로 나누려면 이 표들, 보스바(`boss_bar.gd`의 `phase`, `phases`, `marks`), 도감 텍스트(`CODEX_PHASES`), 보상 로직이 모두 영향을 받음.
- 적 탄 상한: `BossFlow._shot`의 `s.hostile.size() >= 240`.
- 최종 보스 3단계의 아레나 축소는 `BossSpecial.advance`(`boss_arena_radius`), `constrain_player/boss`가 담당. 패턴 #17 구역 소멸이 이를 대체.
- 관측자 방패 조각(`e.plates`, 8개 × 10,000)과 `eye_plate_*` 함수가 이미 있음. 패턴 #19, #16이 이를 재사용.
- 흡수 코어: `BossSpecial.core`/`hit_core`. 8초 안에 파괴하지 못하면 `overdrive_timer`.
- 소환: `BossSpecial.summon`, 연결 레이저는 `tether`.
- 모서리 쓸기: `BossFlow.start_corner_sweeps`.
- 카드 가중치(`card_rules.gd`, 카드별 power)는 이 작업과 별개이며 사용자 답이 아직 없음. 건드리지 않는다.

## 사용자가 해야 하는 것

- 각 W 끝의 GIF를 확인하고 승인/수정 의견을 준다.
- 최종 균형(W9)은 사용자가 5분 이상 직접 플레이해서 판단한다.
