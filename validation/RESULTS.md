# 1회차 검증 결과

> 아래는 초기 기반 프로젝트의 과거 검사 기록입니다.
> 최소 플레이 루프의 현행 결과는 PHASE1_RESULTS.md를 참고하세요.

2026-09-24 / Godot 4.6.3 stable official / Windows / Compatibility.

- 소스 스냅샷 생성: 192개 파일 SHA-256 일치, 원본 변경 없음.
- 카탈로그: 운석 27, 카드 130, 배지 12.
- headless editor import: 종료 코드 0, 스크립트 파싱 오류 없음.
- foundation_test.gd: FOUNDATION_CHECKS: PASS (0 failures).
  카탈로그 로드, 좌표/속도 Y 변환, 입력 액션, 화면 비율 설정,
  메뉴 버튼 signal로 열기, ESC 이벤트 처리로 복귀 검증.
- 실제 OpenGL 실행: NVIDIA GeForce RTX 5070, 종료 코드 0.
- Godot 4.6.3 실행기 버전: `4.6.3.stable.official.7d41c59c4`.
- Funplay MCP 플러그인 활성 상태에서 4.6.3 editor import 종료 코드 0,
  플러그인 GDScript 파싱 오류 없음. MCP 클라이언트 연결은 이 검사 범위에 포함하지 않음.
- Funplay MCP를 공식 v0.10.0 릴리스 ZIP으로 갱신. 배포 SHA-256 일치,
  plugin.cfg 0.10.0, editor import 및 FOUNDATION_CHECKS 통과.
- main-menu.png / foundation-preview.png: 실제 Godot 프레임을 저장해 눈으로 확인.
  한글과 원본 로고 표시 확인. 폰트에 표시되지 않은 구분 기호는 / 및 x로 교체.
- 실제 사용자 마우스로 클릭/F11 및 다른 해상도 수동 검증은 아직 수행하지 않음.
- 게임 전체 플레이/Windows 단독 배포본은 이번 회차 범위가 아님.

환경 제한: Godot가 Windows 인증서 저장소를 읽을 때 경고 출력.
실제 렌더링에서 Compatibility 셰이더 캐시 초기화 경고가 출력됐지만 종료 코드 0이며
화면 캡처 저장은 완료됨.
네트워크 통신/사용자 저장은 아직 검증하지 않았으므로 성공으로 표시하지 않음.
원본과 실행 가능한 메뉴의 로직 오류와는 구분함.

재실행(상위 작업 폴더에서):

```powershell
rtk proxy .\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe --headless --path Stellaria_Godot --editor --import --quit
rtk proxy .\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe --headless --path Stellaria_Godot --script res://tests/foundation_test.gd
rtk proxy .\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64_console.exe --path Stellaria_Godot -- --capture-phase1
```

editor 가져오기 로그 import.log / 기능 검증 foundation.log / 렌더링 render.log.
