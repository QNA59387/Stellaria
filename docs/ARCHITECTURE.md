# 구조 결정

## 현행 상태 · 2026-09-24 1회차 완료

회차 번호는 MIGRATION_STATUS.md의 총 6회차 계획을 따른다.
아래 초기 설계의 '예정', '아직 F11/메뉴만 동작', '7~8회차' 등은 과거 계획이다.
현재 App → Run(Node2D) → World(Node2D) / HUD(CanvasLayer) 구조가 구현됐다.
RunState(RefCounted)는 한 판의 상태·전투 계산을 소유하고 Run 폐기 시 함께 해제된다.
UI는 Run의 상태 신호를 구독한다. 기본 엔티티는 현재 RunState의 Dictionary 배열이며,
개별 Player/Enemy/Pickup 노드 및 별도 Audio 노드까지 구현된 것은 아니다.
현재의 데이터/행동 분리를 유지하면서 후속 회차에서 필요에 따라 분리한다.
구현/미이식 상세는 FEATURE_MATRIX.md가 아래 초기 설계보다 우선한다.

## 실행 환경

Godot 4.6.3 Standard + GDScript, Compatibility 렌더러.
2D 행사 PC 실행과 이관 단순성을 우선합니다. 버전은 이번 검증 기준으로 고정하며
최신 버전이라는 의미는 아닙니다. 추가 플러그인·C#·Python 런타임 의존 없음.

1280×720 논리 좌표, canvas_items + keep로 비율 유지.
텍스트는 대상 해상도로 렌더링하고 검은 여백을 허용합니다.
최소 창 960×540. UI는 Container/Anchor를 사용하고 캔버스 텍스트 좌표로 배치하지 않습니다.
참고: https://docs.godotengine.org/en/stable/tutorials/rendering/multiple_resolutions.html

## 좌표와 입력

Godot은 좌상단 원점, +Y 아래. Arcade는 좌하단 원점, +Y 위.
기존 위치는 (x, 720-y), 속도는 (vx, -vy), 각도는 -angle로 한 번 변환합니다.
Godot 내부 계산은 Godot 좌표로 통일합니다. 변환 후 다시 뒤집지 않습니다.
원본 플레이어 범위 x=18..1262, y=24..625는 Godot y=95..696입니다.
시간 단위 초, 속도 단위 픽셀/초, 각도 라디안. 물리 60Hz, timer는 delta 사용.

WASD/방향키 이동, 좌클릭 목적지 이동, 마우스 주변 적을 골라 자동 사격.
카드/버튼 클릭은 Control이 먼저 소비하고 남은 입력만 월드에서 받습니다.
UI 위 우클릭은 카드 하나 재추첨, 1/2/3 카드, P 확률, ESC 도감/복귀,
H 튜토리얼, M 음소거, F11 전체 화면, F3 성능, R 랭킹, Q 포기, TAB 보고서 전환.
아직 F11/메뉴/복귀만 동작하며 나머지는 입력 이름만 등록했습니다.
자동 사격을 마우스 클릭 사격으로 변경하지 않습니다.

## 책임 분리와 후속 폴더

App autoload는 입력/프로젝트 설정/정적 카탈로그만 소유합니다.
새 Run 장면이 한 판 상태(난수 시드, 시간, 점수, 스폰, 전투)를 소유하고
Run을 폐기하면 상태도 사라져야 합니다. App에 거대한 게임 루프를 넣지 않습니다.

후속 Run 트리: World(Node2D: Player, Enemies, Projectiles, Pickups, Hazards),
HUD(CanvasLayer), ModalUI(CanvasLayer: Cards, Codex), Audio(Node).
대미지/처치/레벨 이벤트를 signal로 보내 UI와 이펙트가 구독합니다.
카드/배지/운석 기본 정의는 데이터에서, 적용 중첩·타이머는 Run에서 관리합니다.
현재 data/source_catalog.json은 중간 형식. 기능 이관 때 검증된 Resource로 변환 가능.

충돌 레이어: 1 플레이어, 2 적, 3 플레이어 탄환, 4 적 탄환, 5 드롭, 6 위험 영역.
빠른 저격 탄환은 이전 위치→새 위치 구간 검사를 사용해 뚫고 지나감을 방지할 예정.
장판의 피해 판정과 시각 효과는 분리하고 보스 사망 시 소유한 위험 영역을 정리합니다.
다량 탄환은 프로파일 결과에 따라 풀링/배치, 처음부터 모든 효과를 Node로 만들지 않습니다.

## 저장과 네트워크

개발 user:// 이름은 Stellaria_Godot_Development. Arcade 저장에 접근하지 않습니다.
기록 서비스 인터페이스에서 로컬 보존→전송 대기열→재시도 순서를 유지할 예정.
기존 id/name/score/time/date/level/badges/badge_orders 및 상세 통계 필드를 보존합니다.
서버에 쓰는 검증은 별도 테스트 event에서만 수행하고 운영 토큰은 소스에 포함하지 않습니다.
IME는 Godot LineEdit로 처리하되 실제 한글 입력/확정 중복을 7~8회차에 확인합니다.

## 회차 완료 규칙

추가 기능만 구현하고 해당 실행 검증 후 MIGRATION_STATUS와 FEATURE_MATRIX 갱신.
읽을 소스 위치, 실제 통과 명령, 남은 버그를 기록합니다.
회차가 바뀌어도 이미 통과한 전체 원본 분석을 반복하지 않습니다.
