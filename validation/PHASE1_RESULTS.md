# 1회차 최소 루프 검증 · 2026-09-24

## 재개 후 확인
- phase1-resume-tests.log: PHASE1_CHECKS PASS (40 checks, 0 failures), 종료 코드 0.
- foundation-resume.log: FOUNDATION_CHECKS PASS (0 failures), 종료 코드 0.
- 결정적 180초 시뮬레이션: 283 처치 / 구슬 279 / 카드 13회 / 적 19 / 탄환 1.
- 보호막 10으로 피해 10000 전체 차단, 10초 잠금, 콤보 보존.
- 대각 정규화, 30/60Hz 이동 일치, 경계, 클릭 목적지, 키보드 우선.
- 고속 탄환 구간 충돌, 자동 사격, 구슬·레벨·중복 없는 카드 선택·효과 적용.
- 카드/일시정지/사망 중 시간 정지, 카드 소진 시 멈춤 방지.
- 메뉴 버튼 진입, 결과 → 재시작 초기화, 결과 → 메뉴 복귀.

## 중단 전 정식 Funplay 및 실제 렌더 검증
- get_project_info/get_scene_info/get_scene_tree로 대상 확인.
- enter_play_mode 및 send_runtime_input Enter로 MainMenu → Run 전환 확인.
- get_script_errors: 게임 scripts 5개 오류 0, tests 3개 오류 0.
- capture_runtime_view로 자연 피격 사망 결과 화면 확보.
- phase1_visual.tscn 실행: D/ESC/1 이벤트, 마우스 카드 선택, 입력 소비 검사 PASS.
- get_console_logs severity=error: 게임 로그 0줄.
- phase1-combat-1280.png, phase1-cards-960.png, phase1-live.png 등을 육안 확인.

## 한계 및 정정
- phase1_visual.txt에는 960×540 캡처라고 쓰여 있으나, 당시 임베디드 실행의
  실제 이미지 해상도는 1280×720이었다. 파일명은 변경 요청을 나타낼 뿐 실제 해상도 증거가 아니다.
  독립 창 960×540 및 비16:9에서 조준·입력·UI 검증은 아직 완료되지 않았다.
- 180초 검사는 봇 무적 사용, 시뮬레이션 시간 기준. 실제 사람이 3분 생존한 결과가 아니다.
- 재개 세션에 Funplay 도구가 없어 새 MCP 검증은 하지 않았고 로컬 검사를 재실행했다.
- headless 인증서 저장소 읽기 오류는 환경 로그로 지속된다. 테스트 exit 0이며
  스크립트 오류는 없지만 네트워크 관련 기능까지 정상이라고 결론 내리지 않는다.
- 처음 기본 로그 경로 접근 오류로 엔진 프로세스가 중단된 기록이 있었다.
  명시적 프로젝트 validation 로그 경로로 재실행해 검사를 완료했다.
- 전체 원본 기능·밸런스·장시간 행사·저장·공유 서버는 검사 범위 밖이다.

## 회귀 검사 재실행
프로젝트 디렉터리에서 PowerShell:

```powershell
rtk proxy ..\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe --headless --path . --log-file validation/foundation-regression.log --script res://tests/foundation_test.gd
rtk proxy ..\.tools\godot-4.6.3\Godot_v4.6.3-stable_win64.exe --headless --path . --log-file validation/phase1-regression.log --script res://tests/phase1_test.gd
```

GUI 입력·화면 검사는 정식 MCP에서 tests/phase1_visual.tscn을 custom scene으로 실행하거나
Godot 편집기에서 해당 테스트 씬을 열고 F6. 완료 후 main.tscn을 F5로 실행한다.
테스트 씬에는 고정 배치/강제 경험치/강제 사망이 있으며 일반 게임 진입점에서는 실행하지 않는다.

매 회차 시작과 종료에 누적 회귀 검사를 수행하고 실패를 먼저 해결한다.
