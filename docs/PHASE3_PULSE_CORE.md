# 3회차 맥동 성핵 운석 ID18 기본 틀 · 2026-10-07

## 원본 대응

근거는 보존본 `reference/arcade/config.py`, `engine.py`, `visuals.py`, `panels.py`다.

- 이미 이식됨: HP220/기본속도110/반경32/점수750/최초200초, 접촉 피해26, 대표색 #ffbd47.
- 이미 이식됨: 화면 안 체류3초 뒤 공격 가능, 이동을 유지하면서 공격 가능 시 0.9초 경고를 시작한다.
- 이미 이식됨: 경고 종료 순간 운석 중심과 플레이어 중심 거리가 190 미만이면 기본32×시간 난이도 피해를 준다. 플레이어 반경을 더하지 않는 원본 경계 판정이다.
- 이미 이식됨: 동시에 반경 방향으로 일반 적 탄환24발을 균등 발사한다. 탄환 반경5, 기본 피해32, 기존 적 탄환 속도·최대240개·중력 흡수·카드 제거 경로를 공유한다.
- 이미 이식됨: 공격 시작 시 쿨다운3.4초. 경고0.9초 동안에도 쿨다운은 진행된다. 경고 시간은 전역/지역 감속 영향을 받지 않고 이동·쿨다운만 감속된다.
- 이미 이식됨: 일시정지·카드 모달 정지, 기존 피해 무적 존중, 직접 처치 도감 해금, 200초 자연 생성.
- 일부 이식됨: 황금 본체·맥동 코어, 반경190 경고·수축 고리·폭발 고리, 일반 분홍 탄환 표현. 최종 광원·화면 흔들림·전용 사운드는 미이식이다.

## 구현 위치

- `scripts/combat/special_enemies.gd`: 준비 시간, 이동 중 경고, 범위 피해, 24방향 탄막, 쿨다운.
- `scripts/core/run_state.gd`: 원본 raw 경고 시간 전달과 구현 풀.
- `scripts/combat/enemy_combat.gd`: 200초 자연 생성.
- `scripts/combat/world.gd`: 맥동 코어와 반경190 경고 표현.
- `tests/pulse_core_enemy_test.gd`: 규칙26개.
- `tests/pulse_core_enemy_visual.tscn`: 실제 Run 렌더 경로 Funplay MCP 확인 씬.

## 검증

이번 실행 총624개 통과: pulse_core26, void_mine27, temporal27, explosive23, special28, enemy_combat65, echo21, comet21, hatching22, card_effects88, step1_verify34, phase1 155, phase2 27, phase2_followup51, phase2_end_to_end9.

- 180초 누적 검사는 396처치/구슬389/카드21회, 기본 5분 검사는 750처치/카드37회/상자4개, 통합 5분 검사는 641처치/Lv.23/상자4개로 종료 코드0 통과했다. 테스트 봇의 HP 보호를 사용하므로 실제 생존 난이도 검증은 아니다.
- 정식 Funplay MCP에서 `validation/pulse_core_enemy_mcp.png`를 캡처해 이동 중 반경190 경고와 24방향 탄막을 확인했다. GDScript56개 오류0, 실행 오류 로그0이다.
- 확인 후 테스트 실행은 종료했고 Godot 에디터는 유지했다. HTTP 직접 호출 없음.
- 실제 사람이 24방향 탄막 사이를 회피할 수 있는지, 다중 성핵의 화면 과밀도, 전용 사운드·최종 연출은 미검증이다.

## 다음 단계

충격파 ID25 후속은 `docs/PHASE3_SHOCKWAVE.md`에 기록했다. 다음 권장 모델은 Sol Medium이며 레이저 ID9의 고정 조준 경고와 선분 피해를 하나의 제한된 작업으로 구현한다. 전체 특수 운석 종합 검토는 Astra High 또는 향후 Claude 검토 범위로 남긴다.
