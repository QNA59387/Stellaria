# Claude 인수인계 — 성장 흐름 기본 틀 (2026-10-07)

후속 3회차 특수 운석 공통 구조와 돌진2종은 `docs/PHASE3_SPECIAL_FRAMEWORK.md` 참조. 이 문서의 성장 흐름 범위와 분리한다.

## 이번 Codex 작업 범위

완성품이 아니라 다음 두 원본 기능의 작동 가능한 기본 틀이다.

- 경험치 구슬 합체: 1초마다 130px 셀 검사, 같은 셀 6개 이상, 플레이어 자력 범위 밖, 최대 동시 합체 4개, 1.4초 이동, 경험치 합계 보존.
- 일반 상자: 카드 1회 선택 → 1.55초 공개 대기(전투 시간 정지) → 확정 → 카드 1회 적용. 다른 카드 재선택과 중복 확정 차단.

핵심 파일:

- `scripts/core/progression_flow.gd`: 상태 없는 규칙 모듈. 합체와 공개 타이머 상수/처리.
- `scripts/core/run_state.gd`: `gem_merges`, `chest_selected`, `chest_reveal_timer`, 명시적 select/confirm API.
- `scripts/core/run.gd`: 최소 공개 UI와 확정 버튼.
- `scripts/combat/world.gd`: 합체 중인 작은 구슬의 임시 표현.
- `tests/progression_scaffold_test.gd`: 데이터 보존/근접 제외/조기·중복 확정 방지 10개 검사.

## 의도적으로 남긴 작업

- 상자 공개 애니메이션, 카드 뒤집기, 등급색·사운드·포커스/키보드 UX의 최종 품질.
- 합체 구슬의 등급별 크기·색·광원과 대량 구슬 성능 프로파일링.
- 상자 선택 중 ESC, 창 크기별 레이아웃, 마우스 연타·프레임 경계 입력의 전체 QA.
- 특별 등급7 상자와 스페셜 카드는 5회차 범위이므로 이 모듈에 섞지 말 것.
- 실제 사람이 한 판 완주하는 난이도·체감·오디오 볼륨 검수.
- 최종 UI·연출 품질 개선. 정식 Funplay MCP로 테스트 씬을 다시 실행해 선택 카드 잠금, 공개 완료 문구, 확정 버튼 배치와 활성 상태를 확인했다. 캡처는 `validation/progression_scaffold_mcp.png`(임베디드 1228×690). HTTP 직접 호출은 하지 않았다.

## 수정 시 지켜야 할 불변조건

- 합체 전후 `value` 총합은 정확히 같아야 한다. 수집 중(`attract>0`)이거나 플레이어 가까이 있는 구슬은 합체에 예약하지 않는다.
- `cards`가 존재하는 동안 전투 `elapsed`는 증가하지 않는다. 상자 공개 타이머만 증가한다.
- `chest_selected`는 한 번만 정해지고 `CHEST_CONFIRM_TIME` 전에는 적용되지 않는다.
- 확정 후 `cards`/상자 상태가 초기화되며 같은 카드를 다시 적용할 수 없다.
- `choose_card()`의 상자 호환 경로는 결정적 장시간 봇을 위한 것. 실제 UI는 `select_chest_card()`와 `confirm_chest_card()`를 사용한다.
- `res://addons/funplay_mcp/`와 인증/연결 코드는 수정하지 않는다.

## 현재 검증

- progression_scaffold: 10/10
- phase1: 155/155
- phase2: 27/27
- phase2_followup: 51/51
- card_effects: 88/88
- 총 영향 검사 331개 통과. 편집기 로드와 시각 테스트 씬 headless 런타임 종료 코드0.
- Funplay MCP 전체 GDScript 37개 오류0, 런타임 브리지 정상, 게임 오류 로그0. `ready_for_capture=true` 확인 후 실제 화면 캡처 완료.

## 2회차 통합 기준점

- `tests/phase2_end_to_end_test.gd`: 5분 게임 시간 동안 전투, 합체, 상자 선택/공개/확정, 성장, 직접 처치 도감, 자원 상한을 함께 통과한 뒤 사망·정지·새 상태 초기화를 확인한다.
- 현재 결과: 9/9, 343처치, Lv.17, 상자1회. 무적 수집 봇이므로 사람 생존 난이도·체감 검증은 아니다.
- `tests/phase2_result_visual.tscn`: 결과 화면용 고정 fixture. Funplay 캡처 `validation/phase2_result_mcp.png`.
- 결과 화면의 오래된 ‘1회차 최소 루프’ 문구는 ‘2회차 기본 루프’로 바로잡았다.
- 로그의 Windows root certificate store 메시지는 기존 headless 환경 메시지이며 게임 스크립트 오류와 구분한다.

Claude 작업 시작 시 위 검사부터 다시 실행하고, 실패한 불변조건을 우선 수정한 뒤 UI/연출을 확장할 것.
