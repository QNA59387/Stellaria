# 3회차 부화 운석 ID21 기본 틀 · 2026-10-07

## 원본 대응

근거는 보존본 `reference/arcade/config.py`, `engine.py`, `visuals.py`, `tests/test_new_meteors.py`다. 이번에도 Downloads 최신본과 해시를 다시 대조한 것은 아니다.

- 이미 이식됨(행동 기본 틀): HP120/속도48/반경32/점수400/최초75초, 접촉 피해20, 대표색 #8be573.
- 이미 이식됨: 비사격 풀 가중치0.5, 최초 및 반복 부화 간격5.625초, 소형 ID1을 좌/중앙/우 3기씩 최대3회 생성한다.
- 이미 이식됨: 개체 상한20을 지키며, 공간 부족으로 자식 수가 줄어도 원본처럼 부화 횟수는 소모한다.
- 이미 이식됨: 본체 사망 시 반경 기준 좌우 위치에 전용 부화체2기를 추가한다. 부화체는 ID1 전투 규칙을 공유하고 `hatchling` 표식과 전용 외형을 가진다.
- 이미 이식됨: 첫 부화 전에 직접 처치하면 기본 경험치12, 한 번이라도 부화한 뒤에는6. 사망 생성 여부와 경험치 판정을 섞지 않는다.
- 이미 이식됨: 직접 처치한 본체만 ID21 도감 해금. 생성된 ID1을 ID21 처치로 세지 않는다.
- 일부 이식됨(표현): 원형 진행 게이지, 마지막1초 맥동 고리와 ‘부화 준비’, 남은 부화 횟수 점, 연두색 부화체 외곽선·코어.
- 미이식: 원본의 완전한 광원/확산 파편 연출과 hatch 전용 사운드. 현재 이벤트/피드백 경계만 마련했다.

원본 문서 일부에는 4.5초·2기라는 과거 설명이 남아 있으나, 최신 실행 코드·패널·회귀 검사는 5.625초·3기·최대3회를 사용하므로 실행 코드를 기준으로 했다.

## 구현 위치

- `scripts/combat/special_enemies.gd`: ID21 초기화·70% 추적 이동·부화 타이머·공용 `hatch()`.
- `scripts/combat/enemy_combat.gd`: 75초 해금과 가중치0.5.
- `scripts/core/run_state.gd`: 동작 연결 목록, 조기 처치 XP, 사망 시2기 생성.
- `scripts/combat/world.gd`: 진행 경고와 부화체 전용 실루엣.
- `tests/hatching_enemy_test.gd`: 규칙22개.
- `tests/hatching_enemy_visual.tscn`: 실제 Run 렌더 경로를 쓰는 MCP 확인 씬.

## 검증

총422개 통과: hatching22, special_enemies28, enemy_combat65, step1_verify28, card_effects88, phase1 155, phase2 27, phase2_end_to_end9.

- 5분 통합 봇은 950처치/Lv.29/상자7개로 종료·새 게임 경로까지 통과했다. 무적 봇이며 사람 생존 난이도 검증은 아니다.
- 정식 Funplay MCP로 `validation/hatching_enemy_mcp.png`를 캡처해 경고 본체와 부화체 구분을 확인했다. GDScript44개 오류0, 실행 오류 로그0.
- 확인 후 테스트 실행은 종료했고 Godot 에디터는 유지했다. HTTP 직접 호출 없음.
- headless Windows 인증서 저장소 메시지는 기존 환경 오류이며 각 테스트 종료 코드0과 구분한다.

## 다음 단계

혜성 ID20 후속은 `docs/PHASE3_COMET.md`에서 이어 기록한다. 전체 특수 운석 검토나 성능/밸런스 종합 수정은 Astra High 또는 향후 Claude 검토 범위로 남긴다.
