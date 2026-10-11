# 3회차 충격파 운석 ID25 기본 틀 · 2026-10-07

## 원본 대응

근거는 보존본 `reference/arcade/config.py`, `engine.py`, `visuals.py`, `panels.py`다.

- 이미 이식됨: HP140/속도58/반경30/점수480, 접촉 피해24, 원본 지정색 `#84DAFF`, 170초 자연 생성과 비사격 풀 가중치0.5.
- 이미 이식됨: 화면 안 체류3초 뒤 공격 가능, 이동을 유지한 채 1초 경고, 공격 시작 시 4초 쿨다운.
- 이미 이식됨: 경고가 끝난 현재 위치와 현재 몸체 반경에서 충격파를 생성해 초당160으로 반경200까지 확장한다. 운석이 먼저 죽어도 이미 생성된 파동은 유지된다.
- 이미 이식됨: 고리의 이전·현재 반경 사이를 플레이어가 교차할 때 기본28×시간 난이도 피해를 한 번만 준다. 원본의 플레이어 반경8.5와 추가 허용폭6도 유지한다.
- 이미 이식됨: 경고와 파동은 전역 감속만 적용하고 지역 감속장을 무시한다. 운석 이동·공격 쿨다운은 전역·지역 감속을 모두 적용한다. 파동 동시 상한24, 일시정지·카드 모달 정지, 피해 무적, 직접 처치 도감 해금을 연결했다.
- 일부 이식됨: 하늘색 이중 몸체 고리, 반경200 경고 범위·진행 고리, 방출 파동의 이중 고리. 최종 광원·화면 흔들림·전용 사운드와 사람 회피 체감은 미이식이다.

## 구현 위치

- `scripts/combat/special_enemies.gd`: 경고·쿨다운·파동 생성·확장·단일 교차 피해.
- `scripts/core/run_state.gd`: 파동 수명 주기와 구현 종류 등록.
- `scripts/combat/enemy_combat.gd`: 170초 자연 생성과 가중치.
- `scripts/combat/world.gd`: 원본 색상, 이중 몸체 고리, 경고와 확장 파동.
- `tests/shockwave_enemy_test.gd`: 원본 규칙30개.
- `tests/shockwave_enemy_visual.tscn`: 실제 Run 렌더 경로 Funplay MCP 확인 씬.

## 검증

- 전용30개와 누적 영향 회귀625개, 합계655개 검사 모두 실패0.
- 180초 결정 검사398처치/구슬389/카드21회, 5분 성장 검사718처치/카드34회/상자3개, 5분 통합 검사591처치/Lv.22/상자4개. 자동 봇이므로 사람 생존 난이도 검증은 아니다.
- 정식 Funplay MCP `get_project_info`: Godot4.6.3, `Stellaria_Godot_Development`, `res://scenes/main.tscn`, GDScript 프로젝트 확인.
- Funplay MCP 전체 GDScript58개 컴파일 오류0, 런타임 오류0. `validation/shockwave_enemy_mcp.png`에서 경고 상태와 방출 파동, 수정된 원본 하늘색을 확인했다.
- 테스트 실행은 종료했고 Godot 에디터는 유지했다. HTTP 직접 호출 없음.

## 다음 단계

레이저 ID9·증폭 ID10·저격 ID22 후속은 `docs/PHASE3_RANGED_SUPPORT_BATCH.md`에 기록했다. 다음 권장 모델은 Sol Medium이며 남은 고급 특수 운석4종을 묶어 구현한다. 전체 특수 운석 종합 검토는 Astra High 또는 향후 Claude 검토 범위로 남긴다.
