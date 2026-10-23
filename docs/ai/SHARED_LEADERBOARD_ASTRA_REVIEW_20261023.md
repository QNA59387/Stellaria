# 공유 리더보드 Astra 후속 검증 — 2026-10-23

상태: 로컬 보완 및 자동 검증 완료, 서비스 배포/실사용 검증 미완료. NOT VERIFIED.
후속 사용자 결정/전체 통계 구현: SHARED_LEADERBOARD_FULL_REPORT_20261023.md. 학번·이름 포함 공개 선택은 완료됐으며 아래 개인정보 선택 대기는 해소됐다.
모델: Codex GPT-6, 사용자 Astra 전환 확인. reasoning effort는 별도로 확인되지 않음.
이 문서는 앞선 SHARED_LEADERBOARD_20261023.md의 구현 완료/검증 수치를 보완한다.

## 수정한 문제

- JSON 숫자 변환 때문에 정상 기록이 큐/캐시에 들어가지 못하던 문제.
- 실패한 GET 재시도가 요청을 보내지 않던 문제와 GET 도중 새 기록의 전송 정체.
- 저장 확인 응답의 타입/ID 검증, 디스크 쓰기 성공 후 메모리 상태 변경.
- 큐 용량 초과 시 미전송 기록 삭제 방지, 손상 큐 보존, 중단된 파일 교체의 백업 복구.
- localhost 유사 도메인으로 HTTP 인증정보가 전송될 수 있던 URL 검증 및 리다이렉트 차단.
- 서버 인증의 prototype 속성 우회 차단, Content-Length 없이도 요청 본문 크기 제한.
- 서버 보고서 필드 화이트리스트/타입 검증 및 내부 DB 오류의 일반화된 503 응답.
- 과거 로컬 기록의 행사 랭킹 혼입 방지. 서버 삭제는 tombstone을 남겨 재전송 부활 방지.
- 로컬 훈장 순서를 전체 행사 순위처럼 게시하지 않도록 제거.
- 네트워크 갱신이 관리자 PIN/편집 중 입력을 지우지 않도록 보호.
- 400/413/422로 거부된 기록을 큐 파일의 rejected 영역에 보존하고 다음 기록 전송. 상태에 거부 건수 유지.
- 실제 HTTPRequest 두 개와 loopback 테스트 서버로 제출/조회/재시작을 검증하는 테스트 추가.
- Cloudflare 로컬 설정/시크릿 파일 gitignore 추가.

## 직접 검증

- 공식 Funplay MCP: 올바른 Stellaria_Godot_Development 프로젝트, Godot 4.6.3, 포트 8765, scenes/main.tscn의 MainMenu 확인. 게임 실행 중 아님. 에디터 조회만 수행.
- 최종 shared_leaderboard_test: 37/0 — validation/quiet-shared_leaderboard_test-499bcfa503d349f6a75f8d45e6a297bb.log
- 최종 shared_leaderboard_http_test: 7/0 — validation/quiet-shared_leaderboard_http_test-8e145698b74c44829b6e75953c154218.log
- Worker Node 테스트: 9/0, rtk node tests/shared_leaderboard_worker_test.mjs.
- 최종 event_flow: 54/0 — validation/quiet-event_flow_test-30aac9a682ad4cd8a2ee3d65fb8e7a62.log
- 최종 ui_input_gate: 119/0 — validation/quiet-ui_input_gate_test-9cca4734187b4e01b2ed65b9364f48cd.log
- score_store: 40/0. 원본 Arcade 저장소 차등 검사: 23/0 (격리 임시 폴더 접근 권한 승인 후).
- 전체 진단 실행: 68개 중 48개 통과, 20개 실패. 개별 로그/출력은 validation/20261023-shared-leaderboard-regression.json에 보관. 이는 변경 전 기준선과 비교한 회귀 판정이 아니라 현재 작업 트리의 진단이다.
- 실패에는 누락된 Pretendard 폰트, 기존 게임 수치와 테스트 기대값 불일치, FakeRun.ship_id 누락, 설정 저장 등이 포함된다. 샌드박스/동시 실행 영향이 있는지는 개별 재검증이 필요하다. 전부 기존 문제라고 단정하거나 테스트 기대값을 바꿔 통과 처리하지 않았다.
- Godot 테스트 공통 인증서 저장소 경고 존재. 실제 외부 HTTPS 연결이 검증됐다는 의미가 아니다. 테스트는 창/소리 없이 실행했다.

## 출시 전 남은 사항

1. 개인정보: 현재 이름 필드는 기존 학번+이름을 포함할 수 있다. 닉네임 전용/학번 마스킹 등 사용자 결정 후 적용해야 하며 실제 참가자 정보는 아직 전송하지 않았다.
2. Cloudflare 전용 staging 계정/DB/시크릿 설정 및 배포 승인 필요. 실제 D1·HTTPS·두 PC·부하·관리자 운영 검증은 미실시.
3. 클라이언트의 행사 토큰은 추출 가능하다. 강한 부정 점수 방지는 제공하지 않으며 공개 운영 전 rate limit/서버 발급 세션 정책이 필요하다.
4. 현재 서버는 점수 상위 2,000건만 반환한다. 2,000건 초과 시 다른 부문 순위의 완전성을 보장하지 않는다. 페이지네이션/부문별 서버 랭킹 및 전체 행사 훈장 순서가 남아 있다.
5. 로컬 저장 직후 큐 등록 전 종료 또는 큐 파일 쓰기 실패 시, 로컬 기록은 남지만 자동 재등록 복구 기능은 없다. 과거 기록을 무단 일괄 업로드하지 않는다. 거부된 기록도 자동 수정/재제출하지 않는다.
6. 원격 관리자는 Worker API만 구현됐다. 인게임 관리자 PIN은 로컬 기록에만 적용한다.
7. 내보낸 빌드의 프로젝트 루트 JSON 포함은 확인되지 않았다. 가장 안전한 현재 경로는 user://leaderboard.json이며, 번들 설정 사용 시 export include filter에 leaderboard.json을 명시하고 별도 확인해야 한다.
8. 새 schema에는 deleted 컬럼이 있다. 이전 스키마로 DB를 이미 만들었다면 ALTER TABLE 마이그레이션 후 적용해야 한다. 기존 DB에 CREATE IF NOT EXISTS만 재실행해서는 추가되지 않는다.

## 범위/인계

주요 변경: scripts/meta/leaderboard_outbox.gd, shared_leaderboard_client.gd, result_flow.gd, scripts/ui/ranking.gd, cloudflare/worker.mjs 및 schema.sql/.gitignore, shared_leaderboard 테스트 3종과 문서.
기존 App/main_menu 연결 코드는 유지. 다른 에이전트의 게임플레이/오디오 변경은 되돌리지 않았으며 커밋/배포하지 않았다.
전체 큐 22/31 (71%) 유지, P5/P6 완료 승격 없음.
다음 단계: 개인정보 표시 방식 결정 → 남은 데이터 규모/운영 정책 보완 → 승인된 staging 배포와 실기 검증. Astra는 보안/경계조건 보완, 일반 회귀는 Sol, 실제 개인정보/계정 승인은 사용자 담당.
