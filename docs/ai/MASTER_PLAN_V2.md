# 스텔라리아 마스터 플랜 v2 (2026-12-12)

> 보관 메모 (2026-12-12, Claude): 2026-12-11~12 사용자 메시지 원문·MOBILE_PLAN.md·저장소 상태를 대조한 워크플로(에이전트 13, 요구사항 272개 체크리스트, 비평 3건)의 결과를 그대로 옮긴 실행 계획이다. 이후 진행: P1-06 리퍼 구현 완료(이 파일과 같은 커밋). 진행 상황은 PROJECT_STATE.md와 HANDOFF_LOG.md가 기준이다. 체크리스트 원본(JSON)은 커밋하지 않았다.

사용자 메시지(2026-12-11~12, 원문), MOBILE_PLAN.md의 합의 설계, 체크리스트 272개, 비평 3건을 합친 실행 계획이다. 사용자 말이 기준이다. "(Claude 값)"은 사용자가 정하지 않아 Claude가 정한 수치·해석으로, 사용자와 맞출 대상이다. `[ID]`는 체크리스트 항목, `[+ID]`는 이번에 새로 넣은 항목이다.

## 0. 기준 시점과 정정 사항

- 기준: HEAD `d62f921`(12-12 05:02, 추적 파일 기준 작업 트리 깨끗). 이 계획을 만드는 동안에도 기체 작업이 진행됐으므로, 시작 전에 `git log`로 이후 커밋을 확인하고 끝난 묶음은 '보강만'으로 처리한다.
- 커밋된 것: 0단계 버그·해킹 규칙·강화 확률·난이도 4단계·랭킹 PIN 제거(12-11), 스위프트 개편 `b496130`, 불가능 해금 100만 점 `90d2f2d`, 튜토리얼 1회·다시 보기 `9a9bad1`, 언어 설정 `2f9d69c`, 기체 모듈 구조+스웜 `0ce4f64`, 루멘 `fd26d6b`, 미러 `d62f921`.
- 최신 사용자 지시(12-12): "하던거 한다음에 기체 제작 먼저해줘 일단은 테스트로 다 사용 가능하게 해봐" → 신규 기체가 최우선(1단계). 큰 순서: 싱글(콘텐츠 → 메타 → 모바일) → 계정·클라우드 → 대결(병렬 필드) → 협동(호스트 권한) → 스토어·광고·결제·법무.

### 0-1. 상태 정정 (비평 지적을 코드로 다시 확인함)

| 항목 | 체크리스트 | 정정 | 근거 |
|---|---|---|---|
| DIFF-UNLOCK-IMPOSSIBLE | todo | 완료 | `90d2f2d`; 남은 것은 difficulty.gd:3-4, difficulty_test.gd:4의 옛 주석 |
| TUT-SHOW-ONCE, TUT-REPLAY-BUTTON | todo | 완료 | `9a9bad1`(settings.json guide_seen, 메뉴 '게임 안내 / T'); 플래그는 저장 v2로 옮김 |
| PERK-SWIFT, PERK-SWIFT-2A, SWIFT-FREEZE-BONUS, SWIFT-FREEZE-3HITS, SWIFT-FREEZE-VISUAL | partial | 완료(사용자 체감·외형 확인 대기) | `b496130`, swift_freeze_test 71/0, validation/swift-ice*.png |
| DIFF-EASY-CUTTER-HP | partial | 미해결 | boss_flow.gd:114-121이 max_hp를 100000+extra로 덮어써 cutter_hp 0.5가 사라짐 |
| BUG-CUTTER-NO-TURN | done | 일부 | 오리온 역행 충격파가 차원 추격자를 밀고(ultimates.gd 147-169), 봉인이 warning을 0으로 만들어(run_state.gd 727-732) 경고 1틱 만에 돌진 |
| DIFF-IMP | done | 일부 | 소환 부화체 kind 1(special_enemies.gd 1035/1044/1081), 보스 운석 kind 0(boss_moves.gd 440, boss_special.gd 225)이 불가능에도 나옴; 감염은 30초부터(run_state.gd 1318) |
| BUG-REVIVE-PUSH | done | 일부 | 순간 동결이 `_revived(false)`로 밀쳐내기 생략(사용자 승인 없음) |
| CARD-ENH-GREAT | done | 일부 | 두 등급 위 후보가 없으면 '실패'(run_state.gd ~2049) — 보통 성공보다 나빠짐 |
| CARD-HPSHIELD-CAP | done | 일부 | 거목·강철 환산 설명에 '현재 합계' 없음(card_lines.gd:220) |
| XP-TIER-LADDER, XP-TIER-LOOK | done | 일부 | 5등급뿐(xp_art.gd GRADES 5); 검토된 안은 7등급(1~5 일반, 6~15 희귀, 16~40 레어, 41~100 에픽, 101~250 전설, 251~600 신화, 601+ 신성) |
| UI-REDESIGN | needs_user | todo | 사용자 12-11 14:31Z "그리고 전체적인 UI도 변경해야 돼"(확정 요청). '시안 먼저'는 Claude 방식 |
| SWARM-*, PERK-SWARM, LUMEN-*, PERK-LUMEN, MIRROR-*, PERK-MIRROR | todo | 구현됨(보강 메모 있음, P1-01~P1-03) | `0ce4f64`, `fd26d6b`, `d62f921` |

### 0-2. 사양 정정 (이후 묶음은 이 문구를 따른다)

- ORACLE-SU1: '보스 탄은 멈추기만·반환 피해 30%'는 미승인 Claude 제안. 기본은 사용자 문구 그대로 — 내 보호막이 깨질 때 반경 150 안 모든 적 탄(보스 탄 포함)을 멈추고 각자 쏜 적에게 돌려보냄(죽었으면 그 사망 위치에서 가장 가까운 적). 반환 피해는 (Claude 값).
- MIRROR-SU (3): '막을 때 0.1초 정지'는 넣지 않는다(사용자가 "10초마다 한번 + 윤곽"으로 대신 정함).
- MIRROR-ULT: 설계 기본 효과 "4초 동안 보스 탄 포함 모든 적 탄 반사, 반사 피해 2배"를 유지하고 사용자 추가분(반사탄 유도, 레이저 반사, 점대칭 유령 원반)을 더한다.
- HACK-DMG-SHIP-ATTACK, HACK-DMG-INTERVAL: 현재 공식(내 공격력 × 0.6 × 사격 간격(초) × 출력 탈취)은 Claude 해석이다. 사용자 원문 "원래 운석의 공격력에 곱해서"가 빠져 있어 확인 대상(3-2 #22).
- GRAV-MERGE: 사용자 문구 "주위에 중력장이 있으면 그 중력장과 합쳐지게" 그대로 — 다중 발사 카드로 생긴 것에 한정하지 않음. 그래서 PERK-GRAV 2A '연쇄 붕괴(합체)'는 대체 효과가 필요.
- META-TREE-NODE-PERK: 사용자 문구는 "특전 추가". '선택지 +1'은 Claude 문구라 의미 확인.
- BUG-CUTTER-WARNED-ONLY: 몸통 접촉 피해 제거는 Claude 변경(사용자가 지적한 문제는 돌진 중 방향 전환). 유지하되 사용자에게 알린다.
- PHANTOM-SU (2) 암살: "대쉬 후 1초 안의 다음 공격은 확정 치명타 + 피해 +100%".
- LUMEN-ULT: "다른 기체보다 30% 빠름"의 기준이 없음. 현재 구현 1.3은 오리온(1.30)과 같음(3-2 #1).
- PERK-GRAV 2B 중력 장갑: 기체 주변 적 탄 '속도' 20% 감소(피해 감소 아님).
- ORACLE-ULT: 체력이 가장 높은 적 5(보스 포함)에 표식.
- PERK-SPECTRE 3A 좀비 네트워크: 해킹된 적끼리 연결선이 닿는 적에게 피해.
- REAPER-ULT: 궁 10초 동안 좌클릭(처형 낫)과 회수(좌·우클릭)가 겹침 → 기본: 궁 중 좌클릭 = 처형 낫, 우클릭 = 회수(3-2 #11).
- SWARM-SU2: 방어 드론 3기는 시작 공격 드론 3기에 '추가'(현재 구현) — 확인.
- META-UNLOCK-ACH-ONLY: 기본 제안 리퍼 = 보스를 한 번도 안 맞고 처치, 오라클 = 불가능 5분 생존(불가능은 어려움 100만 점이 먼저라 매우 어려움 — 확인).
- META-UNLOCK-GEM-SPECIAL, META-UNLOCK-GEM-ALT: 제안가 특수 기체 800 보석, 코인 기체의 보석가 300(확인).

### 0-3. 새로 넣은 항목

| ID | 내용 | 출처 |
|---|---|---|
| +SRV-SHIP-IDS | 워커가 기체 6종만 받음(worker.mjs:47 점수, :103 성능) → 신규 기체(스웜·루멘·미러) 판 기록이 지금 400으로 거부·보관됨. 14종 허용, 재배포, worker 테스트 | 비평2 |
| +SHIP-SELECT-METRICS | 선택 화면 DPS·차트가 탄환 기체만 계산(ships.gd preview_weapon) → 광선·드론·원반·낫·특이점·블링크 식, ULT_RATING·충전율 14종, 14종 기준 재정규화, 6종 하드코딩 목록(tutorial_slides.gd:439, guide_zone.gd:12, ship_select.gd SHORT) 정리 | 비평2 |
| +BAL-META-CAP | 메타 강화(기체 레벨+트리+기본 업그레이드) 합계 상한, 제안 +30%(미확정) | 기획안 7·11장 |
| +BAL-TARGETS | 보통 측정 목표: 첫 판 평균 4~6분, 최종 보스 처치율 30%대(기획안 11장, "11번은 보통 기준으로 일단 하고") | 비평1 |
| +PHANTOM-KEEP | "이 팬텀이 지금까지 중에 가장 맘에 들어" — 블링크·잔상 성격 유지, 수치 외 키트 변경은 먼저 보여 줌 | 비평1 |
| +BUG-METEOR-THIN-LINES | 작은 운석 안쪽 선이 1px보다 가늘어 회전 때 반짝임 → 굽기에서 해결, 캡처로 확인 | 기획안 0장 |
| +SWIFT-ULT-HOLD | 절대영도 5초: 적 탄·보스 공격 정지, 적마다 따로 얼고 깨짐(구현됨) | MOBILE_PLAN 4차 |
| +SWIFT-PARRY-WINDOW | 패링 0.5초 모든 피해 차단, 열 때 반경 150 탄 포획, 대기 2초(못 막으면 0.5초)(구현됨) | MOBILE_PLAN 4차 |
| +MIRROR-DISC-IDLE | 적이 없으면 원반이 기체 주위를 돎 | 설계안 |
| +GRAV-SINGULARITY-FORM | 중력탄은 적에 닿거나 최대 거리에서 특이점이 되고 사라질 때 붕괴 폭발(특성 +15%의 기준 폭발) | 설계안 |
| +ORACLE-SHOT-DMG | 오라클 별탄 피해 = 오리온과 같음 | 설계안 |
| +SHIPS-TEST-ALL | 메타 전까지 14종 모두 선택 가능, 메타 단계에서 해금 규칙으로 전환(개발용 스위치는 남김) | 사용자 12-12 |
| +LOC-SETTING | 설정 > 언어(자동 = 기기 지역)와 locale/ 구조(완료 `2f9d69c`) | 사용자 12-12 |
| +LOC-NO-TRANSLATION | 번역은 만들지 않는다(기능만) | 사용자 12-12 |
| +LOC-COMPOSITE | 조합 문구를 tr() + 서식 문자열로(새 화면은 처음부터) | MOBILE_PLAN 4차 |
| +LOC-FONTS | 비라틴 문자 대체 글꼴 | MOBILE_PLAN 4차 |
| +TOOL-REGRESSION | 전체 회귀 실행기를 저장소에(지금은 스크래치의 runall.sh) | 안전장치 |
| +RULE-BOSSLIKE | '보스급' 판정 하나(보스 13·14, 차원 추격자 26, 보물 24)를 신규 규칙(흡인·처형·표식·해킹) 전부가 공유 | 안전장치 |
| +RULE-REVIVE-RECHARGE | 부활형 특전 재사용 규칙 통일 — 현재 일식·군단 희생·순간 동결은 120초 재충전, 최후의 반격은 1회(Claude 관례, 사용자 미지정) | 코드 확인 |
| +SRV-SCORE-AUTH | 클라이언트에 든 행사 토큰으로 누구나 점수 위조 가능 → 계정 세션 인증 + 타당성 검사 | 안전장치 |
| +LEGAL-PRIVACY | 개인정보처리방침, Play 데이터 보안 양식, 계정 삭제 웹 주소 | 출시 요건 |
| +DOC-STALE | MOBILE_PLAN.md:31(툴체인 설치 승인 문구), HANDOFF_LOG:1886 정정 기록 추가, AGENTS.md·CLAUDE.md의 Codex 문구 | 체크리스트 remaining |

## 1. 먼저 정할 구조 (각 1안 권고)

**A1. 기체 모듈 — 이미 시작한 구조를 표준으로**
- `scripts/ships/ship_module.gd`(인스턴스 훅, 기본값 = 아무 변화 없음) + `modules.gd`(id → 스크립트)를 그대로 쓴다. 남은 신규 5종도 같은 방식. 있는 훅: own_gun, fire, step, drone_count, drone_rate, rate_factor, shaped, damage_factor, on_hit, on_kill, on_dash, save_from_death, ultimate 계열, excluded, draw, catch_shot, on_laser.
- 훅 규칙: 새 훅은 ShipModule에 '무변화' 기본 구현을 두고, 훅을 추가한 묶음에서 전체 회귀. 남은 기체가 쓸 훅을 미리 정해 이름을 맞춘다: 대쉬 대체·거리 배율(팬텀), 피격·보호막 파괴(미러 반사, 오라클 (1)), 적 탄 속도 배율(오라클 특성, 그래비톤 2B), 적 이동·공격 허용(블랙홀 붙잡기, 예언 표식 빗나감, 루트 권한 봉인), 입력 동작 `ship_primary`/`ship_secondary`(리퍼 회수·궁 투척), 보스 페이즈 종료(처형), 기체별 처형 상한, 선택 화면 수치(preview_weapon/raw_metrics), 1티어 특전 덮어쓰기(SHIP_PERKS[10] — pairs_for가 이미 지원).
- 데이터 위치: 지금은 기체 하나가 공유 표 8~9곳(ships.gd, ship_kits.gd, start_upgrades.gd, ultimates.gd, synergy.gd SHIP_PERKS, ship_art.gd, icons.gd, sfx director)을 고친다. 순차 작업은 괜찮지만 병렬 worktree에서는 충돌한다. 권고: 8종 완성 묶음(P1-12)에서 신규 기체 데이터를 모듈 상수로 옮기고 공유 표가 모듈에서 읽게 하며, 기존 6종은 3단계 첫 묶음(P3-01)에서 모듈로 옮긴다(스냅샷 동일성 테스트). 그 뒤 `ship_id ==` 새 분기를 막는 정적 검사 테스트를 둔다.
- 공용 전투 시스템은 기체 밖에 둔다: 반사(Parry.send — 스위프트·미러·오라클·불가능 장벽), 부활 체인(`scripts/combat/revive.gd`), 보스 페이즈 API, 차원 추격자 경로 잠금, 보스급 판정, 처형(기체별 상한), 광선(Synergy.fire_beam·잔광), 드론.

**A2. 메타·저장 계층**
- 저장 v2 = `user://profile.json`(진행·재화, 클라우드 대상). settings.json은 기기 설정으로 그대로 둔다.
- 형식 {schema: 2, revision, updated_at, device_id, data, sha256}: 임시 파일에 쓰고 교체(원자적), 회전 백업 3개, 해시가 깨지면 최근 정상 백업으로 복구, 마이그레이션 체인(settings.json의 unlocked_difficulties·guide_seen·ship → v2).
- 규칙은 화면과 분리된 순수 모듈: `scripts/meta/economy.gd`(가격·지급식), `progression.gd`(기체·계정 레벨), `skill_tree.gd`, `chests.gd`, `shop.gd`, `achievements.gd` — 헤드리스 단위 테스트.
- 판과의 연결점은 둘뿐: 출격 때 `Meta.run_mods(profile, ship_id)`(BAL-META-CAP 적용, apply_ship 다음 한 번), 판 끝에 `Meta.settle_run(profile, summary)`(보상·상자·업적 진행). RunState는 프로필을 직접 만지지 않는다 → 봇·멀티·테스트가 그대로 재사용.
- 모든 재화 변화는 ledger(사유·수량·시각)에 남긴다 — 음수 잔액 금지 테스트, 클라우드 병합 근거.
- '하루' 기준: 로그인 중이면 서버 시각, 아니면 기기 시각 + 되감기 방지(마지막으로 본 시각보다 이르면 무시).

**A3. 서버 API (계정·저장·결제·랭킹)**
- Cloudflare Worker + D1을 확장. 새 경로는 `/v2/...`, 기존 `/scores`는 이행 기간 유지. 코드는 `cloudflare/src/*.mjs`로 나누고 node 테스트(tests/*_worker_test.mjs), 스키마 변경은 `cloudflare/migrations/NNNN_*.sql`(적용 전 D1 내보내기 백업).
- 표: accounts(id, public_number, recovery_hash, created_at, deleted_at), identities(provider, subject, account_id), sessions(token_hash, account_id, expires_at, device), saves(account_id, revision, data, updated_at), ledger(account_id, kind, amount, ref, at), purchases(token_hash 유일), friends, rooms.
- 로그인: PC = 구글 OAuth 데스크톱(루프백 + PKCE) → 서버가 ID 토큰을 구글 공개키로 검증. 안드로이드 = Play 게임즈 서버 인증 코드 → 서버가 교환·검증. 서버는 불투명 세션 토큰(해시 저장, 30일 갱신)을 준다.
- 저장: GET/PUT `/v2/save` {revision} — 다른 revision이면 409 + 양쪽 요약 → 클라이언트가 고르게 함.
- 복구: 공개 계정 번호 + 복구 코드(처음 한 번만 보여 줌, 해시 저장). 번호만으로는 복구 불가.
- 삭제: 앱 안 `DELETE /v2/account` + 웹 요청 페이지(Play 정책). 결제 기록은 법정 보관분만 익명화.
- 결제: `/v2/purchases/verify` → Play Developer API(서비스 계정 키는 사용자가 시크릿으로 등록)로 검증 → 서버 원장에 보석 지급(같은 토큰 재사용 거부). 결제로 산 보석은 서버 원장이 기준.
- 랭킹: 계정 단계부터 점수 제출은 세션 인증 + 타당성 검사(시간·난이도 대비 점수 상한).

**A4. 멀티 모델**
- 대결 = 병렬 필드: 각자 자기 기기에서 평소 RunState(같은 시드·난이도로 시작). 방 서버는 진행 요약(점수·레벨·체력%·시간·보스 단계, 초당 2회)과 방해 카드 사건만 중계. 승패는 점수.
- 협동 = 호스트 권한: 방장 기기가 RunState 하나(조종사 여러 명)를 계산. 나머지는 입력(이동·조준·대쉬·궁·패링·선택, 초당 30회)만 보내고 스냅샷(초당 15~20회, 차분 압축, 적 탄은 생성 사건 + 같은 식의 이동)을 받아 보간 표시. 방장 이탈 = 판 종료(1차).
- 전송: Cloudflare Durable Object(방 하나 = 웹소켓 중계, 모바일 NAT 문제 없음). 방 목록·친구는 D1.
- 봇: 7단계의 자동 조종(autopilot)을 조종사로 그대로 쓴다. 협동 봇 = 로컬 조종사, 대결 봇 = 저속 헤드리스 RunState(기기 성능이 모자라면 실측 점수 곡선). 봇 상대로 오프라인에서 먼저 완성하고 네트워크를 붙인다(폰 2대 없이 대부분 시험 가능).
- 다중 조종사 구조 변경은 협동 단계 첫 묶음에서만 한다.

**A5. 플랫폼·입력·UI**
- `scripts/core/platform.gd`: 내보내기 기능 태그(`pc_build`/`mobile_build`) + OS.has_feature("mobile"). 광고·결제·PC 전용 설정·안내 문구는 이것만 본다.
- 입력: 기존 action 이름 유지, 터치 층이 같은 action을 낸다. 마지막 입력 방식(InputMode)이 안내 문구(키캡 ↔ 터치)를 고른다.
- UI: 시안 승인 → Godot Theme 하나 + 부품(버튼·탭·목록 행·재화 표시줄·모달·토스트, 손가락 크기 최소 48dp 상당) → Container 기반 반응형(16:9~21:9) + 안전 영역 여백, 새 문구는 tr() + 서식 문자열. 메타 화면은 처음부터 새 부품으로 만든다(두 번 만들지 않게 UI 시안을 메타보다 먼저 받는다).

**A6. 렌더링·성능·3D**
- 순서 고정: 굽기 → 실제 휴대폰 측정 → 남는 병목만 C++.
- 굽기는 오프라인 도구: 숨김 데스크톱에서 Godot로 렌더해 PNG 아틀라스를 assets에 커밋. 운석(회전 프레임·발광), 기체(3D 모델을 운석과 같은 조명으로 기울기·회전 프레임), 경험치 수정(7등급). 스킨은 재질만 바꿔 다시 굽는다.
- 방벽은 canvas 셰이더(구 음영, 프레넬 테두리, 결정 면, 피격 물결) + 깨짐 조각만 굽기.
- 3D 원본은 기존 xp3d glb 파이프라인(tools/generate_xp_crystals.py, tools/bake_xp.gd)을 넓혀 쓰고, 필요하면 이미 연결된 Blockbench MCP.
- C++은 측정으로 뽑힌 수학 커널만(탄 이동·충돌, 운석 분리·AI, 도형 빌더). 규칙은 GDScript. 커널마다 GDScript판과 같은 입력 비교 테스트(허용 오차 명시), MSVC·NDK 두 빌드.

**A7. 검증 체계**
- 테스트는 모두 헤드리스(창·소리 없음). 렌더·캡처는 tests/Run-Hidden.ps1만.
- `tests/run_all.sh`: 전체 회귀(6병렬, 600초 제한, 요약표, 간헐 실패 1회 재실행 후 표시).
- 계약 테스트 `tests/ship_roster_test.gd`: 14종 모두 속성·대쉬 칸·시작 업그레이드 수·2/3티어 특전·궁·충전율·차트 값을 갖췄는지. P3-01 이후 정적 검사(`ship_id ==` 새 분기 금지).
- 기체 묶음마다 성능 프로브(카드 최대 60초 시뮬레이션 틱 시간, i5-1135G7 + Iris Xe 60 FPS 예산).
- 서버: node 테스트 + `wrangler dev` 로컬 D1 왕복. 실서버는 /health와 읽기만.
- ★ 표시 묶음은 새 맥락 Opus 하위 에이전트가 사용자 원문 대비 검토 → 확인된 지적만 반영 → 커밋(결과를 기다린 뒤 다음 묶음).

## 2. 단계별 묶음

### 2-0. 모든 묶음 공통 절차
1. CURRENT_TASK.json에 묶음 ID 기록 → HANDOFF_LOG 최근 항목과 직전 변경 확인 → 묶음 ID, 구현 모델(Claude Opus 5.5 — 이 세션의 실제 모델), 검토 방식(새 맥락 Opus 하위 에이전트)을 알린다. 모델 전환을 꾸며내지 않는다.
2. 사용자 원문을 문자 그대로 구현. 사용자가 정하지 않은 수치는 파일 상단 상수로 두고 MOBILE_PLAN에 "(Claude 값)"으로 기록.
3. 새 테스트 + 영향 스위트. 공유 파일(run_state, world, synergy, card_effects, boss_*)을 건드리면 run_all 전체.
4. 화면이 바뀌면 Run-Hidden 캡처를 직접 열어 본다. 그림·연출·체감은 TASKS.md의 사람 확인 항목으로 남긴다(VERIFIED는 직접 증거가 있을 때만).
5. 로컬 커밋(푸시 금지, 끝줄 Co-Authored-By), EXE·zip은 요청 시만. HANDOFF_LOG 추가, PROJECT_STATE 갱신, CURRENT_TASK 비우기.
6. 한국어 보고: 한 일, 완료 경계, 남은·미검증 범위, 바뀐 파일과 증거, 다음 묶음·모델, 사용자가 할 일(진행률 %는 쓰지 않음). docs/ai 문서와 코드 주석은 영어.
7. 결정이 필요한 점은 막히는 묶음보다 먼저 3-2 목록으로 한꺼번에 묻고, 답을 기다리는 동안은 기본값(상수)으로 진행해 나중에 상수만 바꾼다. 예외: 설계 패킷(2-1, 3-2의 ★)은 승인 전에 만들지 않는다.

### 2-1. 설계 패킷 (문서·시안만, 사용자 승인 후 구현; 막히기 전에 미리 보낸다)
| 패킷 | 내용 | 보낼 때 | 막는 묶음 |
|---|---|---|---|
| D1 | 시작 업그레이드 4·5번 28종 | 1단계 중 | P3-08~10 |
| D2 | 불가능 보스 패턴(참고 게임별) | 1~3단계 중 | P4-04·05 |
| D3 | 점수·콤보 연동 카드 | 4단계 중 | P5-02 |
| D4 | 균열·구역 수치 | 5단계 중 | P6-02~05 |
| D5 | 경제 수치표(가격·지급·상자·트리·레벨·상한) | 6~7단계 중 | P8-04 이후 |
| D6 | UI 전면 시안·화면 방향·조작 방식 | 6~7단계 중 | P8-01 이후 모든 화면 |
| D7 | 대결 규칙·방해 카드 | 10단계 중 | P11-02 이후 |
| D8 | 기체 레벨 특성 84종 | 8단계 초 | P8-09 |
| D9 | 3D 기체·경험치 외형 | 9단계 초 | P9-06·07 |

### 0단계 — 계획 확정·안전망 (짧음, 1단계 기체 작업과 병렬 가능)

**P0-01 계획 문서화·낡은 문서 정리** `[PROC-REPLAN, PROC-QUEUE, PROC-ORDER, PROC-PACE, PROC-SOLO, TOOL-DOWNLOADS, SCHOOL-ADMIN-MODE, DIFF-UNLOCK-IMPOSSIBLE, TUT-SHOW-ONCE, TUT-REPLAY-BUTTON, +DOC-STALE, +LOC-SETTING]`
- 이 계획을 docs/ai/MASTER_PLAN.md로 교체(프로젝트 규칙대로 영어로 옮겨 저장, 이전 내용은 git 기록), TASKS.md를 묶음 ID로 다시 쓰기, PROJECT_STATE에 0-1 정정표, MOBILE_PLAN에 0-2 정정·0-3 항목과 "(Claude 값)" 표시. PROC-QUEUE(기획안 13장 대기열)는 이 계획으로 대체됨을 기록.
- 주석: difficulty.gd:3-4, difficulty_test.gd:4(불가능 옛 해금), run_state.gd:2583(관리자 모드). HANDOFF_LOG는 옛 줄을 고치지 않고 정정 항목을 덧붙임(:1886 PIN 배포 상태). MOBILE_PLAN.md:31 툴체인 문구(설치 허용, SCons·godot-cpp 설치됨).
- AGENTS.md·CLAUDE.md의 Codex 소유·모델 배정 문구는 사용자 확인 후에만 고친다(3-1 #12).
- 검증: 문서 diff 검토, difficulty_test 재실행.

**P0-02 회귀 실행기·숨김 검증·증거 보강** `[+TOOL-REGRESSION, VERIFY-HIDDEN, RANK-PIN-SERVER-DEPLOY, BUG-METEOR-FLICKER, BUG-REVIVE-ANIM, BUG-OFFMAP-ATTACK, BUG-OFFMAP-ENTER-FIRST, INF-SPEED-ALL, BOSS-FINAL-MINI-DAMAGE, BOSS-FINAL-MINI-NONLETHAL, PIERCER-ULT-BOSSBAR, PERK-LASER-AFTERGLOW, CARD-PCT-BASELINE, CARD-PCT-EQUAL, CARD-REROLL-SPECIAL, CARD-REROLL-IMMEDIATE, CARD-ENH-ODDS, CARD-ENH-ODDS-UI, CARD-ENH-NO-STEP-CAP, HACK-LASER, HACK-DASH, HACK-NO-BOSS-INFECTED, HACK-DEFERRED-DEFAULT, HACK-RELEASE-BLAST, DIFF-SELECT-4, DIFF-UNLOCK-START, DIFF-UNLOCK-HARD, DIFF-EASY, DIFF-NORMAL-CURRENT, DIFF-HARD, PERK-T1-SHARED, CPP-ALLOWED]`
- `tests/run_all.sh`(스크래치 runall.sh를 승격, 로그 validation/regress/<시각>/, 요약표). Run-RenderPerf.ps1·Run-MeteorCapture.ps1를 Run-Hidden.ps1 경유로, TEST_PROTOCOL.md 102-104와 5절(창을 띄우는 옛 절차) 갱신.
- tests/shared_leaderboard_worker_test.mjs 141-149: PIN 이름 변경이 이제 거부되는 것을 기대하게 수정. PIN 거부는 같은 코드를 `wrangler dev`(로컬)로 띄워 확인하고, 실서버는 `npx.cmd wrangler deployments list`와 /health로 배포 버전만 확인해 HANDOFF에 기록(토큰을 다루지 않음).
- 증거 보강(완료 항목, 재작업 없음): 운석 회전 연속 캡처(안쪽 다각형·깜빡임 없음), 부활 연출 캡처, enter_first_test 재실행, 나머지 완료 항목은 마지막 통과 로그를 PROJECT_STATE '증거 표'에 묶음.
- 검증: run_all 1회 전체 통과 기록(간헐: enemy_logic_fixes 병렬 1회 실패 이력 — 단독 재실행 규칙), node 테스트 통과.

**P0-03 서버·랭킹 v2 ★** `[+SRV-SHIP-IDS, RANK-BY-DIFFICULTY, SCHOOL-STUDENT-ID, SCHOOL-EVENT-WORDING, RANK-PIN-CLIENT]`
- 워커: 기체 id 목록 상수 하나(14종)를 점수·성능 검증이 함께 씀. difficulty 필드 검증(easy/normal/hard/impossible, 없으면 normal). 마이그레이션 `cloudflare/migrations/0002_difficulty.sql`(scores.difficulty TEXT NOT NULL DEFAULT 'normal', 인덱스 event_id·difficulty·score). `GET /scores?difficulty=`.
- 클라이언트: 보고서·로컬 scores.json에 difficulty. ranking.gd 난이도 탭. result_flow.gd·run.gd 학번 단계 제거 → 닉네임만. report.gd·ranking.gd·cloudflare/README.md의 행사 문구(참가자, 참가 기록, 학번 · 이름) → 출시용(플레이어, 기록, 닉네임). event_id와 서버 토큰은 그대로 둔다(토큰 재발급·비밀값 취급 없음, 기록은 difficulty 열로 나눔). 안 쓰는 관리자 보조 함수 삭제. 기체 id로 거부·보관된 신규 기체 기록 1회 재전송 경로.
- 배포: D1 내보내기 백업 → 마이그레이션 → `npx.cmd wrangler deploy` → /health·조회 확인. 쓰기 왕복은 `wrangler dev` 로컬 D1에서만(실서버 기록을 더럽히지 않음).
- 테스트: shared_leaderboard_worker_test(14종·난이도·거부), ranking_profile_test, event_flow_test·event_meta_gate_test(학번 제거), 새 tests/rank_difficulty_test.gd.
- 병렬: 1단계와 파일이 거의 안 겹침(run.gd의 학번 UI 부분만 주의). 행사 배지 제거는 업적 대체가 필요해 P8-11.

### 1단계 — 신규 기체 8종 (사용자 우선, 진행 중)

기체 묶음 공통 완료 조건:
- 파일: scripts/ships/<id>.gd, modules.gd 1줄, 공유 표 항목(P1-12 전까지), 임시 2D 그림(3D는 P9-06), 효과음 매핑, tests/<id>_test.gd.
- 내용: 무기·특성·시작 업그레이드 3종(4·5번은 3단계)·궁극기와 충전율·2/3티어 특전 4종·대쉬 칸·속성·선택 화면 문구. 속성은 기존 그룹만(새 속성 카드 묶음 없음) `[SHIP-ATTR]`.
- 부활형 3B: 체력 50%(일식만 40%), 반드시 `_revived()`(밀쳐내기·1초 무적·연출) `[PERK-REVIVE-HP]`.
- 테스트: 설계 수치를 하나씩 검사 + ship_test, ship_card_compatibility_test, ship_sim_test(봇 한 판, 오류 0·처치 발생), card_pair_ship_perk_audit_test, run_all.
- 화면: `tests/ship_play_capture.gd <id>`를 Run-Hidden으로 → PNG 확인. 성능: 카드 최대(발사 수·공속) 60초 틱 시간 표(오리온 대비), 60 FPS 예산 초과 원인은 상한으로.
- 검토 ★(모든 기체 묶음).

**P1-00 기체 모듈 구조** — 완료(`0ce4f64`): ShipModule 훅, modules.gd, 2열 선택 목록, 모든 기체 선택 가능 `[+SHIPS-TEST-ALL]`.

**P1-01 스웜 — 구현됨(`0ce4f64`), 보강만** `[SWARM-WEAPON, SWARM-TRAIT, SWARM-SU, SWARM-SU2, SWARM-ULT, PERK-SWARM]`
- 확인된 사양: 주포 오리온 50%, 드론 3(최대 7), 벌집(6초, 최대 4), 자폭 편대(10초, 300%, 1초 복귀, 받는 피해 +15% 4초), 방어 드론 3기(3회, 6초 재생, 가장 급한 탄 → 가장 빨리 닿는 드론, 탄 하나에 하나, 남는 드론 세 방향 경계, 1회 남은 드론은 덜 위험한 탄, 레이저·몸통 불가), 여왕벌(주포 없음, +2, 드론 발사 +30%), 군단 호출(6초, 2배, +50%, 마지막 돌격), 특전 4종.
- 남은 일: 집중 사격이 '기체와 드론이 1초 안에 같은 적'일 때만 켜져 여왕벌(주포 없음)과 함께면 절대 발동 안 함 → 기본: 드론끼리 같은 적도 포함(3-2 #5). 군집 가속 대상(기체+드론)은 Claude 해석. 군단 희생 120초 재충전은 P1-04 결정을 따름.
- 테스트: swarm_test에 여왕벌+집중 사격 검사 추가.

**P1-02 루멘 — 구현됨(`fd26d6b`), 보강만** `[LUMEN-WEAPON, LUMEN-TRAIT, LUMEN-SU, LUMEN-ULT, PERK-LUMEN]`
- 확인된 사양: 광선 420, 0.1초, 1.5초에 +150%, 대상 변경 시 소실, 과열(최대로 1초 → 3초 화상), 분광(3줄 45%, 증가 2배), 집속 렌즈(+250%, 절반 유지, 최대 증가 중 초당 최대 체력 3%·보스 0.5%), 연쇄 점화(증가분 유지 이동, 초과 피해 이월, 반경 80·100% 폭발), 태양 렌즈 5초, 레이저 특전 없음, 특전 4종(일식 40%).
- 남은 일: 궁 충전 기준(현재 `MODULE_CHARGE` 1.3 = 오리온과 같음) → 3-2 #1 답대로 상수 변경. 일식 120초 재충전은 P1-04 결정을 따름.

**P1-03 미러 — 구현됨(`d62f921`), 보강만 ★** `[MIRROR-DISC, MIRROR-DISC-COUNT, +MIRROR-DISC-IDLE, MIRROR-TRAIT, MIRROR-SU, MIRROR-ULT, PERK-MIRROR]`
- 확인된 사양: 기체 사격 없음, 원반(1 + 발사 수 카드)이 조준한 적 → 가장 가까운 다른 적 → 벽 반사로 계속, 사라지지 않음, 적이 없으면 기체 주위, 공속 = 원반 속도, 한 번에 여러 발·여러 번 카드 유지, 미러 전용 카드 없음. 반사 장갑(보호막이 막은 탄 3배 반환, 대쉬 후 0.2초 패링, 레이저 반사), (1) 0.5초 패링 + 대쉬 1칸 반환, (2) 프리즘(적에게 튕길 때 작은 원반 2개, 1회 공격), (3) 수호 원반(+30%, 10초에 1번 막기, 준비 윤곽, 0.1초 정지 없음 — 0-2대로), 궁 4초(반사탄 유도·레이저 반사·점대칭 유령 원반), 특전 4종(분광 반사 파편 40%, 가속 회전 최대 +40%, 거대 원반 +50%/+60%, 거울 부활 120초 재충전).
- 남은 일: (a) 설계 기본 효과 '궁 동안 반사 피해 2배'가 없음 → 궁 중 반사 피해 = 평소 반사의 2배로 추가(3-2 #8). (b) 궁 4초 전체 무적(`s.invincible`)은 설계·사용자 문구에 없는 Claude 추가 → 기본: 무적을 빼고 '닿는 적 탄·레이저는 반사되며 피해 없음, 몸통 충돌은 정상'으로(3-2 #8). (c) 원반 최대 6개(MAX_DISCS)·프리즘 원반 50%는 (Claude 값)으로 기록. (d) 보스 탄이 궁·패링에서 반사되는지 mirror_test에 검사 추가. (e) 거울 부활 재충전은 P1-04 결정을 따름.
- 테스트: mirror_test(18/0)에 위 (a)(b)(d) 검사 추가, swift_freeze_test 71/0 유지(Parry.send 일반화 회귀).

**P1-04 공용 규칙 정리 ★ (리퍼·그래비톤 전에)** `[BUG-REVIVE-PUSH, BUG-REVIVE-INVULN-1S, BUG-REVIVE-CUTTER, BUG-CUTTER-NO-TURN, BUG-CUTTER-WARNED-ONLY, +RULE-REVIVE-RECHARGE, +RULE-BOSSLIKE]`
- 부활 체인 `scripts/combat/revive.gd`: 치명 피해 처리 순서를 한 곳에(기체 3B 특전 → 최후의 반격 → 부활 카드 → 8단계 트리 부활 노드). 모든 부활은 `_revived(push=true)`. 순간 동결도 얼음이 깨질 때 밀쳐낸 뒤 빙결(사용자 "부활할 때 주위 적을 밀어줘" 그대로; 예외는 사용자 승인 시에만).
- 부활 직후 무적은 정확히 1초(피격 무적 카드가 늘리지 않음). 특전 고유 무적(일식 3초, 순간 동결 2초)은 따로.
- 재사용 규칙: 답이 오기 전까지 현재 관례(3B 부활형 120초 재충전, 미래 시야만 판당 1회, 최후의 반격 1회)를 상수로 한 곳에 모음(3-2 #2).
- 차원 추격자 경로 잠금 `SpecialEnemies.rush_locked(e)`(경고·돌진 단계): 오리온 역행 충격파는 밀지 않음, 봉인은 warning을 자르지 않고 돌진 시작만 봉인 끝까지 미룸(경고선 유지). 넉백 카드·타이탄 들이받기·미러 원반·스웜 자폭·(이후) 그래비톤 흡인 등 모든 이동 원인이 이 검사를 쓴다. 몸통 접촉 피해 없음은 유지(사용자 확인 3-2 #4).
- 보스급 판정 `Bosslike`(보스 13·14, 차원 추격자 26, 보물 24): 이후 흡인·처형·표식·해킹 규칙이 이것만 쓴다.
- 테스트: tests/revive_rules_test.gd(모든 부활 수단: 체력 비율, 밀쳐내기, 정확히 1초, 연출 신호), tests/cutter_lock_test.gd(이동 원인마다 돌진 끝점이 경고선 위), 차원 추격자 치명타 → 부활 → 같은 돌진·바로 이은 재돌진에 재사망 없음 시나리오.

**P1-05 보스 페이즈 API (리퍼 전에)** `[REAPER-EXEC-BOSS 기반, DIFF-IMP-BOSS-PHASE 기반]`
- `BossFlow.end_phase(s, boss, cause)`: 그 페이즈를 처치한 것처럼 끝냄(다음 페이즈 전환 연출·보상 규칙 동일), 마지막 페이즈면 정상 처치. 중간·최종·진화형 모두. 페이즈가 없는 보스급(차원 추격자·보물)은 처치.
- 테스트: boss_integration_test 확장(각 보스·각 페이즈에서 end_phase → 다음 페이즈 체력·패턴 정상, 최종 3페이즈 예시).

**P1-06 리퍼 ★ (크면 A: 낫·피해·회수 / B: 처형·시작 업그레이드·궁·특전)** `[REAPER-SCYTHE, REAPER-OVERCAP, REAPER-DMG, REAPER-EXEC, REAPER-EXEC-BOSS, REAPER-SU, REAPER-ULT, REAPER-ULT-BOSS, PERK-REAPER]`
- 낫: 던지면 떨어진 자리에 머묾, PC 좌·우클릭으로 회수(`ship_primary`/`ship_secondary`), 필드 최대 10(낫 폭풍 15). 흡수, 업적, 대쉬 3.
- 초과 회수: 던져서 10을 넘으면 낫이 멈추는 즉시, 그 자리 효율이 낮은 낫부터 10개가 될 때까지 자동 회수(예: 9개에 9개 더 → 착지 직후 8개). 효율 = 범위 안 적 수 + 다가오는 적 가중 × 남은 지속 피해 가치 (Claude 기준, 3-2 #10).
- 피해: 맞으면 즉시 30% + 0.2초마다 7.5%로 3초. 던질 때·착지·회수 때 즉시 30%가 따로(빠른 회수면 즉시만 90%). 지속 피해는 3초로 갱신될 뿐 늘지 않고, 자리에 있는 낫은 범위 안 적에게 계속 갱신.
- 처형: 체력 10% 이하. 처형 카드 상한 리퍼 60%(다른 기체 50%; execute_threshold에 기체별 상한). 처형마다 최대 체력 1% 회복. 보스는 10% 이하(보스 상한 10%) → `end_phase`(최종 3페이즈 예시), 보스 전체를 죽이지 않음.
- 시작 업그레이드: (1) 상한 80%·보스 20%, (2) 처형마다 궁 1%, (3) 보스가 잃은 체력 1%마다 그 보스에게 주는 피해 +1.5%, 상한 없음.
- 궁 10초: 좌클릭으로 크고 빨간 처형 낫 3개를 하나씩, 10초 안에 안 던진 낫은 사라짐. 맞은 일반 적 즉시 처형. 착지 1초 뒤 서서히 사라짐. 보스는 낫 하나마다 최대 체력 10%(3개 모두 — 사용자 "6번은 아니야") + 일반 낫의 300% 즉시·지속.
- 특전: 2A 회전 낫(자리 낫 범위 +30%), 2B 피의 계약(처형 회복 3%, 최대 체력 -10%), 3A 낫 폭풍(15개, 회수 즉시 피해 2배), 3B 죽음 회피(처형 가능한 적 전부 처형, 처치마다 회복, 50% 부활).
- 테스트 tests/reaper_test.gd: 10/15 상한, 9+9 → 8 회수, 즉시 30%×3, 지속 갱신만, 처형 상한 50/60/80, 보스 10/20% → 페이즈 전환, 궁 미투척 소멸·착지 1초 소멸, 보스 10%×3.

**P1-07 오라클 ★** `[ORACLE-WEAPON, +ORACLE-SHOT-DMG, ORACLE-TRAIT, ORACLE-SU1, ORACLE-SU2, ORACLE-SU3, ORACLE-ULT, PERK-ORACLE]`
- 무기: 대상 움직임을 예측해 앞을 노리는 빠른 별탄, 피해는 오리온과 같음. 빙결, 업적, 대쉬 3.
- 특성: 기체 반경 150 안 적 탄 50% 감속, 벗어나면 원래 속도(적 탄 속도 배율 훅).
- (1) 보호막이 깨질 때(on_shield_break) 반경 150 안 모든 적 탄 정지 → 각자 쏜 적에게 반환(죽었으면 사망 위치 최근접). 보스 탄도 반환, 반환 피해 (Claude 값)(3-2 #13).
- (2) 같은 적 3회 명중 → 1초 75% 감속, 1초 뒤 유도탄 1발. 감속은 그 탄에 맞아야 풀림(1초 지나도 유지). 유도탄은 다른 적은 관통, 목표만 관통 안 함. 목표가 먼저 죽으면 사망 위치로 간 뒤 계속 날아가 맵 밖에서 사라짐.
- (3) 선견: 치명타 시 다음 공격이 예측 지점 3곳으로, 관통, 피해 80%.
- 궁 예언의 별: 체력이 가장 높은 적 5(보스 포함) 표식, 1.5초 뒤 각 1500%, 표식 동안 그 적의 공격은 빗나감.
- 특전: 2A 예지 회피(죽을 만한 탄환이 몸을 통과, 쿨 60초, 탄환만 — 레이저·돌진 불가), 2B 별의 인도(영역 안 피해: 기체에 가까울수록 최대 +50%, 가장자리 +10%, 선형(Claude 값)), 3A 운명 개변(영역 반경 300, 감속 75%), 3B 미래 시야(판당 1회 3초 되감기 부활; 체력은 50% 규칙 — Claude 해석).
- 테스트 tests/oracle_test.gd: 150 경계 감속, 보호막 파괴 반환(죽은 발사자 포함), 75% 감속 해제 조건, 유도탄 관통 규칙·맵 밖 소멸, 선견 3발, 궁 대상 선택(체력 상위 5)·빗나감, 예지 회피 쿨·레이저 제외.

**P1-08 팬텀 ★** `[PHANTOM-WEAPON, PHANTOM-DASH, PHANTOM-TRAIT, PHANTOM-SU, PHANTOM-ULT, PERK-PHANTOM, PERK-T1-PHANTOM, +PHANTOM-KEEP]`
- 무기: 짧은 칼날 2개(사거리 300, 관통 1). 전기, 보석, 대쉬 4.
- 대쉬 = 블링크: 이동선 위 적에게 250%, 0.4초 무적. 특성 잔상: 1.5초 잔상이 적 공격을 끌고 마지막에 터짐.
- 시작 업그레이드: (1) 연속 섬광: 대쉬 +1칸(5칸), 대쉬로 처치 시 1칸 반환, (2) 암살: 대쉬 후 1초 안 다음 공격 확정 치명타 + 피해 +100%, (3) 번개 잔상: 잔상이 0.5초마다 전기 피해, 대쉬 없이 이동만 해도 1.5초마다 잔상.
- 궁 천 개의 섬광: 3초 무적, 자동 블링크 12회(각 300%, 보스 대상 최대 3회).
- 특전: 1티어 = 대시 거리 +40% / 궁극 가속(SHIP_PERKS.phantom[10]), 2A 그림자 분신(잔상이 1초간 공격을 따라 함), 2B 번개 발자국(대쉬 경로 1초 전기), 3A 영혼 분리(미끼 + 3초 투명), 3B 유령화(2초 유령 후 50% 부활).
- 성격 유지(사용자 최애): 수치 조정 외 변경은 먼저 사용자에게.
- 테스트 tests/phantom_test.gd: 블링크 선 판정·무적 0.4초, 대쉬 칸 4/5, 처치 반환, 암살 1초 창, 이동 잔상 1.5초, 궁 12회·보스 3회 상한, 1티어 대체.

**P1-09 그래비톤 ★ (A: 무기·특성·합체·시작 업그레이드 / B: 궁·특전)** `[GRAV-WEAPON, +GRAV-SINGULARITY-FORM, GRAV-TRAIT, GRAV-SU, GRAV-MERGE, GRAV-ULT, GRAV-ULT-END, GRAV-ULT-DOT, PERK-GRAV]`
- 무기: 느린 중력탄(발사 속도 오리온 50%). 적에 닿거나 최대 거리에서 1.5초 특이점(반경 110)이 운석을 끌고 0.25초마다 피해, 사라질 때 붕괴 폭발. 동시 개수 제한 없음(숨은 상한 40). 무속성, 보석, 대쉬 3.
- 특성 붕괴: 끌려온 적 하나당 폭발 피해 +15%.
- 시작 업그레이드: (1) 사건의 지평선: 반경 +40%, 지속 +1초, (2) 중력 렌즈: 걸린 적 받는 피해 +25%, '취약' 표식 표시, (3) 중력 증폭: 안의 적 1마리당 피해 +8%, 반경 +5%, 지속 +0.15초(최대 10마리).
- 합체(사용자 문구 그대로): 새 특이점이 생길 때 닿는 특이점이 있으면 합쳐짐 — 피해 합산(3개 = 300%), 반경은 덜 커짐(기본 r0·√n, 상한 2.5배 — Claude 값, 3-2 #17).
- 궁 블랙홀 5초: 기체 위치에 생겨 따라다님. 반경 450 안 보스급이 아닌 운석이 회전하며 천천히 빨려 듦, 끌려오는 동안 이동·공격 불가, 기체에 몸통 피해 없음. 보스급은 빨아들이지 않고 40% 감속, 공격 가능, 피해 정상. 끌려가는 동안 약한 지속 피해 = 현재 체력 x% + 공격력 y%(기본 0.5초마다 1% + 15% — Claude 값, 3-2 #20). 종료 시 붙잡힌 운석에 기체-운석 거리 비례 최대 500% 피해와 동시에 밀쳐내기(기본 '가까울수록 강함' — 3-2 #19).
- 특전: 2A 대체안(기본 제안 '연쇄 붕괴: 붕괴 폭발이 닿은 다른 특이점을 즉시 붕괴시켜 연쇄 폭발, 단계마다 +20%' — 사용자 확인 3-2 #18), 2B 중력 장갑(기체 주변 적 탄 속도 -20%), 3A 쌍성(궤도 도는 특이점 2개), 3B 사건 역전(즉시 블랙홀 + 50% 부활).
- 흡인·밀쳐내기는 rush_locked·Bosslike를 지킴. 성능 프로브: 특이점 40 + 흡인 대상 다수.
- 테스트 tests/graviton_test.gd: 생성 조건, 상한 40, 합체 피해 합·반경 식, 붕괴 +15%/마리, 취약 표식, 증폭 10마리 상한, 블랙홀 붙잡기·보스 감속·종료 피해·지속 피해.

**P1-10 해킹 고유 공격 완성 (스펙터 전에)** `[HACK-OWN-ATTACK]`
- 남은 7종(블랙홀, 프리즘, 성운 포격, 차원 이동, 저격, 방패, 충격파)이 보라 일반탄 대신 자기 고유 공격으로 해킹 안 된 적을 공격. 피해 공식은 현행(HACK-DMG-*), 다중 대상 공격은 대상 수만큼 이득을 보는 문제를 같이 정리(대상 수로 나누는지 — Claude 값).
- 테스트: hack_tools_test에 7종, 숨김 캡처.

**P1-11 스펙터 ★** `[SPECTRE-WEAPON, SPECTRE-TRAIT, SPECTRE-SU, SPECTRE-ULT, SPECTRE-ULT-INFIGHT, SPECTRE-ULT-DMG, PERK-SPECTRE]`
- 무기: 데이터 탄(80%)이 해킹 표식을 쌓고 5개면 해킹(보스급·감염체 제외), 카드 없이 동시 2마리. 해킹, 보석, 대쉬 3.
- 특성 백도어: 해킹된 운석이 죽을 때 자기 공격을 1번 쏨(P1-10 재사용).
- 시작 업그레이드: (1) 봇넷: 동시 해킹 +2, 지속 -30%, (2) 과부하: 해제 폭발 250%, (3) 루트 권한: 보스에 표식 5개면 3초 공격 봉인 + 받는 피해 +20%(보스마다 30초 1회), 해킹 운석 공격 속도 +40%.
- 궁 시스템 장악 5초: 모든 일반 운석 해킹(보스급·감염체 제외), 해제 폭발 반경 +50%. 궁으로 해킹된 적은 서로도 공격하되 해킹 안 된 적을 먼저 노림(평소엔 서로 공격 안 함). 궁으로 해킹된 적에게 준 피해는 100% 즉시 + 평소 지연 지속 피해(0.25초마다 10%) 그대로 + 해제 시 150% 폭발.
- 특전: 2A 바이러스 확산(죽을 때 이웃에 표식 3개), 2B 원격 제어(해킹 지속 +50%), 3A 좀비 네트워크(해킹된 적끼리 연결선 피해), 3B 백업 복원(해킹 운석 하나 희생해 50% 부활).
- 테스트 tests/spectre_test.gd: 표식 5·동시 2/4, 보스급·감염 제외, 백도어 발사, 과부하 2.5배, 루트 권한 30초 쿨, 궁 즉시 100% + 지연 + 150%, 서로 공격 우선순위.

**P1-12 기체 명단 마감 ★** `[SHIP-ROSTER-8, SHIP-ATTR, SHIP-DASH-CELLS, +SHIP-SELECT-METRICS, PERK-T23-UNIQUE(신규 8종 부분), SHIP-GEM-POWER(측정 준비)]`
- 선택 화면 수치: ShipModule `preview_weapon()`/`raw_metrics()` 훅 — 광선 증가, 드론, 원반, 낫(즉시+지속), 특이점, 블링크의 DPS·사거리·다수 대응 식. ULT_RATING·충전율 14종. 14종 기준 차트 재정규화(기존 6종 차트 변화 캡처로 확인). 2026-12-11 기체안의 차트 목표값과 비교표.
- 6종 하드코딩 목록(tutorial_slides.gd SHIP_ATTRS, guide_zone.gd SHIPS, ship_select.gd SHORT) → Ships.SHIPS·모듈에서 읽기.
- 데이터 이전: 신규 8종의 공유 표 항목을 모듈 상수로 옮기고 공유 표가 모듈에서 읽게(A1).
- 대쉬 칸 표 검사: 오리온3 플레어3 스플리터3 타이탄2 스위프트4(가속 항행 5) 피어서3 루멘3 스웜3 그래비톤3 미러3 팬텀4(연속 섬광 5) 스펙터3 리퍼3 오라클3 — 선택 화면 표시 = 실제.
- 새 tests/ship_roster_test.gd(계약 테스트), 14종 성능 프로브 표, 선택 화면(14종)·각 기체 플레이 캡처.

### 2단계 — 열린 버그 정리 (작음; P2-01·P2-02는 1단계와 파일이 겹치지 않아 별도 worktree에서 먼저 처리 가능)

**P2-01 난이도·카드 버그** `[DIFF-EASY-CUTTER-HP, DIFF-IMP, CARD-ENH-GREAT, CARD-HPSHIELD-CAP]`
- 쉬움 차원 추격자: boss_flow.gd 120에서 (100000 + extra)에 cutter_hp를 곱함. difficulty_test가 spawn_enemy가 아닌 BossFlow.advance 경로로 검사.
- 불가능: kind 0/1/2를 만드는 모든 경로(부화체 special_enemies.gd 1035/1044/1081, 보스 운석 boss_moves.gd 440·boss_special.gd 225, 해킹 소환 hack.gd 326, 피날레 결정 boss_finale.gd 109)를 같은 역할의 비일반 종류로 대체(대체표를 MOBILE_PLAN에 기록; 피날레 결정은 연출용이라 예외 여부를 3-2 #44로 확인). 감염은 0초부터("처음부터").
- 대성공: 두 등급 위 후보가 없으면 한 등급 위로(대성공이 보통 성공보다 나빠지지 않게).
- 거목·강철 환산 설명: '현재 합계 +X% / 최대 +100%'(LIVE 목록에 추가).
- 테스트: difficulty_test(+), special_core_test(+대체 경로), card_lines_test(+문구).

**P2-02 최종 보스 구역 절단 실체화** `[BOSS-FINAL-MINI-REAL]`
- 패턴 #23에서 그림 대신 실제로 축소된 kind 26 개체가 나와 경고선 → 그 선만 돌진, 일반 피해(보호막 먼저, 즉사 아님), 보이는 몸 = 판정, 패턴 끝에 제거. 진화형 반체력 소환(boss_special.gd 153-205) 규칙 재사용.
- 테스트: boss_moves_test(+), 숨김 캡처.

**P2-03 스위프트 마감 확인** `[PERK-SWIFT, PERK-SWIFT-2A, SWIFT-FREEZE-BONUS, SWIFT-FREEZE-3HITS, SWIFT-FREEZE-VISUAL, SWIFT-FREEZE-BREAK, +SWIFT-ULT-HOLD, +SWIFT-PARRY-WINDOW]`
- 코드 변경 최소. 우클릭 충돌 회귀 테스트(카드 위 우클릭 = 강화·미리보기, 그 밖 = 패링, 레벨업 창 중 포함). 저사양에서 냉기 코팅이 안 보이는 기존 동작 수정. 파쇄 '150% 1회 피해' 해석과 패링 수치(300%/600%/보스 절반/12발/2초)는 사용자 체감 확인으로(3-2 #23).

### 3단계 — 특전·시작 업그레이드 완성

**P3-01 기존 6종 모듈 이전 ★** `[PERK-ORION 준비]`
- 오리온·플레어·스플리터·타이탄·스위프트·피어서를 ShipModule로(동작 무변화). 이전 전후 스냅샷(stat_values, metrics, 특전 쌍, 시작 업그레이드, 궁 문구, 제외 카드)이 같아야 함. 새 tests/ship_branch_lint_test.gd(scripts/ships 밖 `ship_id ==`·기체 id 문자열 비교 금지, 허용 목록 비어 있어야 통과).
- 이후 3단계 특전 묶음은 각 기체 파일만 고친다 → P3-02~P3-05는 worktree 병렬 가능.

**P3-02 플레어 특전** `[PERK-FLARE]` — 2A 불길 지대(이동 경로 1.5초 불), 2B 불 전이(불타는 적의 불이 꽤 넓은 반경의 주위 적에게 옮고, 옮은 불도 다시 연쇄 전이; 반경 기본 160px·적마다 재점화 대기 — Claude 값, 3-2 #24), 3A 용의 숨결(화염 빔, 사거리 2배), 3B 불사조(50% 부활 + 모든 적 점화). 테스트 tests/flare_perks_test.gd(연쇄 깊이·반경·무한 루프 없음).

**P3-03 스플리터 특전** `[PERK-SPLITTER]` — 2A 연쇄 번개탄(1회 연쇄), 2B 과충전(3번째마다 4+4), 3A 레일건(관통 레일 140%), 3B 비상 방전(50% 부활 + 주위 2초 기절). 테스트 tests/splitter_perks_test.gd.

**P3-04 타이탄 특전** `[PERK-TITAN]` — 2A 파편 산탄(명중 뒤 파편 2개), 2B 돌격 장갑(대쉬 들이받기 2배), 3A 요새 포격(폭발탄 반경 120), 3B 불굴(50% 부활 + 보호막 가득 + 3초 철벽). 테스트 tests/titan_perks_test.gd.

**P3-05 피어서 특전** `[PERK-PIERCER]` — 2A 다중 반사(창 벽 반사 1회 → 2회), 2B 흡혈 창(관통 1회당 체력 0.5), 3A 차원 창(화면 전체 창), 3B 생명 착취(적 체력으로 50% 부활). 테스트 tests/piercer_perks_test.gd.

**P3-06 특전 마감 ★** `[PERK-ORION, PERK-T23-UNIQUE, PERK-REVIVE-HP, PERK-T1-SHARED]`
- 오리온 세트(돌아오는 탄, 벽 반사탄, 레이저+잔광, 최후의 반격)는 오리온 전용 — pairs_for의 오리온 대체(fallback) 제거.
- 검사: 14종 × 2/3티어 모두 자기 것·서로 중복 없음, 1티어 공용(팬텀만 예외), 3티어 = 무기 변형 1 + 부활형 1, 부활형 14종(불사조, 비상 방전, 불굴, 생명 착취, 일식 40%, 군단 희생, 사건 역전, 거울 부활, 유령화, 백업 복원, 죽음 회피, 미래 시야, 최후의 반격·순간 동결) 체력·밀쳐내기·1초 무적·연출 — revive_rules_test에 전부.
- 특전 아이콘·도감·피해 기록·결과 보고가 14종 세트를 읽는지.

**P3-07 시작 업그레이드 4·5번 설계 패킷(D1, 문서만)** `[SHIP-START-UPG-5]`
- 14종 × 2 = 28종 안(기존 3종과 역할이 겹치지 않게, 수치 포함)을 사용자에게 보여 주고 승인. 1단계 진행 중에 미리 보내 둔다.

**P3-08~P3-10 시작 업그레이드 구현** `[SHIP-START-UPG-5]`
- 승인안을 기체 4~5종씩 세 묶음으로(P3-08 오리온·플레어·스플리터·타이탄·스위프트, P3-09 피어서·루멘·스웜·미러·팬텀, P3-10 그래비톤·스펙터·리퍼·오라클 + 선택 화면 5칸 UI).
- 메타 전에는 5개 모두 선택 가능(+SHIPS-TEST-ALL과 같은 개발 스위치). 4·5번 잠금은 P8-08 트리 노드.
- 테스트: start_upgrades_test가 14종 × 5개, 각 효과 수치 검사.

### 4단계 — 난이도 잔여·불가능 보스

**P4-01 어려움·불가능 운석 특성 강화** `[DIFF-HARD-TRAITS, DIFF-HARD]`
- 종류별 표(모든 특수 종류): 산탄 탄 수 +2, 레이저 굵기·시간, 저격 탄속, 지뢰 반경, 블랙홀 흡인, 소환 부화 수 +1, 방패 판 +1, 그 밖 종류마다 하나. 불가능은 어려움 이상. 값은 Claude 값으로 표에 기록.
- 어려움 돌진 속도가 이동 속도와 겹쳐 ×1.44가 되는 문제: 기본 '돌진 속도는 ×1.25만'(3-2 #43).
- 테스트: difficulty_test에 종류별 배율.

**P4-02 불가능 운석 AI 강화** `[DIFF-IMP]` — 지금은 판단 주기 단축·예측 조준뿐. 포위(빈 방향 막기), 탄 회피, 협공(돌진형 동시 공격 순서) 추가. 테스트: meteor_ai 단위 검사 + 봇 판 생존 시간 비교(불가능 < 어려움).

**P4-03 불가능 보스 설계 패킷(D2, 문서·짧은 캡처)** `[DIFF-BOSS-REFERENCE]`
- 다른 게임 보스 패턴을 참고한 구체안(컵헤드 분홍 패링, 세키로 체간, 엔터 더 건전 블랭크, 동방 스펠카드, FF14 전멸기 등): 각 보스(중간·최종·진화형)의 +1 페이즈, 악랄해진 기존 패턴, 최종 보스의 차원 추격자 소환·즉사기·무적 패턴, 즉사기와 부활의 관계. **승인 전에는 만들지 않는다**(사용자 규칙).

**P4-04 불가능 보스 +1 페이즈·악랄화 ★** `[DIFF-IMP-BOSS-PHASE, DIFF-IMP-BOSS-NASTIER]` — 보스 페이즈 API 위에 난이도 입력을 받는 페이즈 표. 테스트: boss_integration_test(불가능 페이즈 수 +1, 다른 난이도 불변), boss_patterns_test.

**P4-05 불가능 최종 보스 신규 패턴 ★** `[DIFF-IMP-FINAL-SUMMON, DIFF-IMP-FINAL-INSTAKILL, DIFF-IMP-FINAL-INVULN]`
- 소환된 차원 추격자는 경고선 경로만 따름(rush_locked). 무적 패턴은 모든 기체가 보스 공격을 튕기거나 흘려 해제: 공용 반사 API + 대쉬 패링 판정(모바일은 대쉬 버튼). 즉사기는 D2 승인안대로.
- 테스트: 각 패턴 단위 + 14종 모두 무적 해제 가능 검사, 숨김 캡처.

### 5단계 — 점수·카드·경험치

**P5-01 처치 점수** `[SCORE-KILL-STRENGTH, SCORE-KILL-INFECTED, SCORE-COMBO]` — 처치 점수 = 기본 점수 × 적의 실제 강도(체력·공격력: 난이도·시간 성장·강화 포함) × 감염 배율(더 높게) × 콤보 배율(유지). 식과 계수는 Claude 값으로 기록. 테스트 tests/score_rules_test.gd. 불가능 해금(100만 점)이 새 점수 규모에서도 의미 있는지 측정해 보고(100만 점은 사용자 값이라 바꾸지 않음).

**P5-02 점수 연동 카드 (설계 D3 → 구현)** `[CARD-COMBO-SCALING, CARD-SCORE-SCALING]` — 현재 콤보·현재 점수에 비례해 능력치가 오르는 카드(싱글에서도). 능력치·비율·상한·등급은 D3에서 승인. 대결에서의 처리는 D7. 테스트: card_lines_test·card_effects_test(+).

**P5-03 강화 연출** `[CARD-ENH-FX]` — 높은 등급일수록 충전 연출이 길고(run.gd UPGRADE_CHARGE를 등급별로), 실패 시 게이지가 거의 찼다가 떨어짐. 테스트: 시간표 단위 검사 + 숨김 캡처 연속 프레임.

**P5-04 경험치 7등급·곡선** `[XP-TIER-LADDER, XP-TIER-LOOK, XP-DROP-GROWTH, XP-REQ-GROWTH]` — 7등급 구간(1~5 일반 … 601+ 신성)과 신화·신성의 색·디테일 1~2개(2D), 후반 드랍 증가(높은 등급 수정이 실제로 나오게: 단위가 값과 같이 크지 않게), 요구량 재조정(레벨업 속도는 비슷하게). 곡선은 Claude 값(3-2 #40). 테스트: xp 구간·등급 분포 시뮬레이션.

### 6단계 — 균열·구역

**P6-01 균열·구역 수치 패킷(D4, 문서)** — 주기(제안 60~90초)·시작 시점, 유성우 %·경고·보스 처리, 차원 붕괴(면적 vs 변 40%), 현상금 액수, 시간 가속 중첩, 쉬움에서 뺄 사건(감염 급증), 엘리트 상자 종류, 구역 간격·목록.

**P6-02 균열 틀 + 3종** `[RIFT-SYSTEM, RIFT-INFECTED-SURGE, RIFT-RUSH, RIFT-TIMEACCEL, RIFT-DROPPED]` — `scripts/combat/rifts.gd`(무작위 사건 표, 동시 1개, 배너·HUD 남은 시간). 감염 급증(감염 더 자주; 쉬움 제외), 운석 러쉬(더 자주·많이·빠르게), 시간 가속(약 20초, 적 이동·공격 속도 +30%, 경험치·점수 2배). 암흑 지대·중력 폭풍은 표에 없음을 테스트로 고정. 테스트 tests/rift_test.gd.

**P6-03 유성우·차원 붕괴** `[RIFT-SHOWER, RIFT-COLLAPSE]` — 유성우: 기체와 운석 모두에게 맞은 대상 최대 체력 비례 % 피해(경고 표시). 차원 붕괴: 전장 40% 축소 20초, 바깥은 피해 지대(차원 추격자 경로 규칙과 충돌 없게). 테스트(+), 숨김 캡처.

**P6-04 엘리트 침공·현상금** `[RIFT-ELITE, RIFT-BOUNTY, META-RIFT-ELITE-CHEST]` — 엘리트: 접두어 보호막·가속·흡혈 정예 3~5기(분열 없음), 모두 잡으면 상자(상자 지급은 P8-10 연결, 그 전엔 사건 기록만). 현상금: 운석 하나 표시, 20초 안 처치 시 코인 보너스(코인은 P8-04 연결, 그 전엔 결과에 '대기 보상'으로 표시). P6-03과 병렬 가능.

**P6-05 구역 전환** `[ZONE-TRANSITION]` — 몇 분마다 구역 전환(예: 성운 → 블랙홀 지대 → 차원 경계): 배경색·운석 구성 표 교체, 전환 연출. 테스트: 시간별 구역·구성, 숨김 캡처.

### 7단계 — 밸런스 측정·조정

**P7-01 자동 조종·측정 하네스 ★** — tests/sim.gd 봇을 `scripts/sim/autopilot.gd`(카드·특전·스페셜 선택 정책 포함)로 승격, tests/balance_matrix.gd(14종 × 4난이도 × 시드 N, 헤드리스 병렬) → validation/balance/*.json·표(생존 시간, 최종 보스 처치율, DPS, 점수, 받은 피해). 이 조종사는 11·12단계 봇이 그대로 쓴다.

**P7-02 보통 기준 조정** `[BAL-NORMAL-BASELINE, BAL-VERIFY, +BAL-TARGETS, HACK-DMG-SHIP-ATTACK, HACK-DMG-INTERVAL, SCORE-COMBO]` — 목표: 보통 첫 판 평균 4~6분, 최종 보스 처치율 30%대(사람 첫 판 기준이라 사용자 플레이 기록·성능 보고 데이터도 함께 봄). 해킹 피해 공식은 3-2 #22 답을 반영. 결과표와 바꾼 수치를 MOBILE_PLAN에.

**P7-03 기체 간 균형·보석 기체** `[SHIP-GEM-POWER]` — 종합 성능(측정표의 가중 합, 식을 문서화)으로 보석 기체 스펙터·팬텀·그래비톤이 나머지 평균의 105~110%, 그 밖 기체는 평균 ±5% 안. 차트 재계산. 팬텀은 성격 유지(+PHANTOM-KEEP).

### 8단계 — 메타·경제

**P8-00 UI 시안 패킷(D6) — 7단계 동안 미리 승인받기** `[UI-REDESIGN]` — 전체 화면(메뉴, 기체·난이도 선택, 전투 HUD, 카드·특전, 일시정지, 결과·상자 열기, 랭킹, 도감, 설정, 상점, 트리, 업적)을 모바일 우선으로 Godot 안에서 시안 화면으로 만들어 숨김 캡처 PNG로 보여 줌(실제 해상도·글꼴). 화면 방향(가로 고정 제안)·조작 방식(떠 있는 조이스틱 + 자동 사격 제안)도 함께. 승인 전에는 새 화면을 짓지 않는다.

**P8-01 UI 부품 키트** `[+LOC-COMPOSITE]` — 승인 디자인의 Theme + 부품(버튼·탭·목록 행·재화 표시줄·모달·토스트, 손가락 크기), tr() + 서식 문자열, `scripts/core/platform.gd`(A5). 테스트: 부품 크기·글꼴 최소값 검사, 캡처.

**P8-02 저장 v2 ★** `[SAVE-V2, TUT-SHOW-ONCE, DIFF-UNLOCK-START, DIFF-UNLOCK-HARD, DIFF-UNLOCK-IMPOSSIBLE]` — A2대로. settings.json의 guide_seen·unlocked_difficulties·ship를 profile로 이전(옛 키는 한 버전 동안 읽기만). 테스트 tests/save_v2_test.gd: 마이그레이션 고정 파일, 해시 깨짐 → 백업 복구, 쓰기 중단 모의, 왕복 동일성, revision 증가.

**P8-03 경제 수치 패킷(D5, 문서)** — 코인 지급식(보통 분당 약 100, 난이도 배율 0.7/1.0/1.5/2.5), 가격표(코인 기체 1,000코인 = 300보석, 특수 기체 800보석, 무작위 기본 업그레이드 30, 지정 60부터, 트리 초기화 10, 프리셋 50/100/200/400 — 기획안 제안), 기본 업그레이드 16종·상한(기획안 목록: 공격력, 공격 속도, 치명 확률, 치명 피해, 최대 체력, 보호막, 보호막 재생, 이동 속도, 대시, 경험치 획득, 자석 범위, 궁극기 충전, 특전 게이지, 보스 피해, 받는 피해 감소, 코인 획득), 상자 등급 규칙·내용, 트리 노드 표, 기체 레벨 능력치, 계정 레벨 보상, 일일 상점 규칙, 메타 상한, PC 보석 배율, 무과금 도달 시간표.

**P8-04 코인·첫 판 보장·코인 기체 해금 ★** `[META-COIN-NAME, META-COIN-RATE, META-COIN-SHIP-PRICE, META-COIN-FIRST-RUN, META-UNLOCK-ORION-ONLY, META-UNLOCK-COIN-SHIPS, +SHIPS-TEST-ALL]` — 이름은 모든 화면에서 '코인'. 판 끝 지급(튜토리얼 제외), 첫 판 끝나면 보유 1,000 이상 보장(저장당 1회). 새 저장은 오리온만, 선택 화면에 해금 방법·해금 버튼. 코인 기체: 플레어·스플리터·타이탄·스위프트·피어서·루멘·스웜·미러. 개발 스위치(모두 해금)는 출시 빌드에서 꺼짐. 테스트 tests/meta_coins_test.gd.

**P8-05 보석·보석 상점** `[META-GEM-CURRENCY, META-SHOP-GEM, META-UNLOCK-GEM-ALT, META-UNLOCK-GEM-SPECIAL]` — 보석 = 코인과 별개, 무료 획득(상자, 계정 레벨, 업적, 하루 1회 보상). 상점: 지정 기본 업그레이드, 특수 기체(스펙터·팬텀·그래비톤, 코인 불가), 코인 기체의 보석가, 꾸미기 탭. 결제는 13단계. 테스트(+).

**P8-06 기체 레벨·스킬 포인트·계정 레벨** `[META-SHIPLV-MAX30, META-SHIPLV-XP, META-SHIPLV-STATS, META-SHIPLV-SKILLPOINT, ACCT-LEVEL-XP, ACCT-LEVEL-REWARD]` — 기체마다 레벨(최대 30), 판 결과(생존 시간·보스·점수)로 그 기체에 경험치, 레벨당 능력치 상승(D5), 레벨업마다 스킬 포인트 1(기체당 최대 30 — 30번째 출처 3-2 #28, 기본: 기체를 얻을 때 1점). 계정 레벨은 기체 경험치를 얻을 때 함께, 레벨 보상 코인·보석. 테스트 tests/progression_test.gd.

**P8-07 기본 성능 업그레이드** `[META-BASEUP-16, META-BASEUP-RANDOM, META-BASEUP-SPECIFIC, ACCT-LEVEL-TICKET, LEGAL-PROB-DISCLOSURE]` — 16종(% 상승, 종류별 최대 레벨), 무작위 구매(최대가 아닌 것 중 무작위 1종 +1), 상점 지정 구매(더 비쌈), 계정 5레벨마다 뽑기권 1장. 무작위 구매 화면에 확률 표시(보석은 결제로도 얻으므로 확률 공개 대상). 테스트: 분포·상한·가격 상승.

**P8-08 스킬 트리 ★** `[META-TREE-POOLED, META-TREE-SIZE, META-TREE-BRANCHES, META-TREE-NODE-PERK, META-TREE-NODE-STARTUP, META-TREE-RESET, META-TREE-PRESETS, +BAL-META-CAP]` — 포인트는 모든 기체 합산(오리온 30 + 플레어 28 = 58), 트리 하나를 모든 기체가 공유, 전체 비용 = 30 × 기체 수(14종 420, 기체가 늘면 노드도), 갈래 공격·유틸리티·생존·방어, 특수 노드(특전 추가 — 의미 3-2 #25, 기체별 기본 업그레이드 추가 = 시작 업그레이드 4·5번 해금 — 3-2 #26), 보석 초기화(부담 없는 값), 프리셋 기본 1 → 보석으로 5까지(점점 비싸짐), 메타 합계 상한 적용. 테스트 tests/skill_tree_test.gd.

**P8-09 기체 레벨 특성(설계 D8 → 2~3묶음)** `[META-SHIPLV-TRAITS]` — 5레벨마다 기체당 6개, 14종 84개. D8 승인 후 기체 4~5종씩 구현. 테스트: 레벨별 해금·효과.

**P8-10 상자** `[META-CHEST-BOSS, META-CHEST-OPEN-AFTER, META-CHEST-CONTENTS, META-RIFT-ELITE-CHEST]` — 보스 처치 시 7등급(일반 ~ 신성) 상자, 판이 끝난 뒤 결과 화면에서 열기(포기한 판 처리 3-2 #32), 내용물(보석·코인·기체 경험치·뽑기권) 등급 비례, 엘리트 침공 상자 연결. 테스트: 등급 규칙·내용 분포·판 종료 경로별 보존.

**P8-11 업적·행사 배지 교체** `[META-ACH-SYSTEM, META-UNLOCK-ACH-ONLY, SCHOOL-EVENT-BADGES]` — 업적 목록·진행·보상(보석, 리퍼·오라클 해금 — 조건 3-2 #12). badges.gd·report.gd 배지·랭킹 배지 탭·금 배지 순번 제거(event_badges_test 대체). 구글 플레이 연동은 P10-06. 테스트 tests/achievements_test.gd.

**P8-12 일일 상점** `[META-SHOP-DAILY, META-SHOP-DAILY-ITEMS, META-SHOP-DAILY-COINS]` — 6칸, 매일 갱신, 할인 최대 50%, 1칸은 항상 50%. 품목: 할인 기체(미보유, 리퍼·오라클 제외), 특정 기체 경험치, 기본 성능 업그레이드(무작위 +1). 코인으로도 구매(품목 3-2 #33). 날짜 기준은 A2. 테스트: 같은 날 같은 목록, 할인 규칙.

**P8-13 광고 보상의 PC 경로·PC 보석** `[PC-AD-REWARDS-FREE, PC-MORE-GEMS, ADS-DAILY-GEMS, ADS-DOUBLE-XP]` — 보상 규칙 자체(하루 1회 보석 조금, 다음 판 기체 경험치 2배)를 지금 만들고, PC는 광고 없이 버튼으로 받음(하루 횟수 3-2 #36). PC는 플레이 보석 배율(제안 1.5배). 모바일 광고 경로는 P13-01.

**P8-14 꾸미기 틀·테마** `[META-COSM-THEME]` — 보석으로 테마 구매·적용(틀 + 테마 1~2종). 기체 스킨은 3D 뒤(P9-11).

**P8-15 경제 시뮬레이션·결과 화면 정리 ★** `[IAP-F2P]` — 무과금으로 모든 기체·성장·콘텐츠에 도달하는 시간표를 시뮬레이션으로 증명, 코인 실측(보통 10분 ≈ 1,000). 결과 화면: 보상·상자 열기, 판 끝 광고 없음 자리 고정.

### 9단계 — 모바일 이식·최적화·비주얼 (P9-01은 언제든 앞당겨 병렬 가능)

**P9-01 안드로이드 툴체인·APK** `[TOOL-JDK17, TOOL-ANDROID-SDK-NDK, AND-EXPORT, PC-BUILD-SPLIT, TOOL-SCONS-GODOTCPP]` — 공식 배포처에서 JDK 17(Temurin), Android SDK cmdline-tools·platform-tools·build-tools·플랫폼·NDK(Godot 4.6.3 문서가 요구하는 버전) 설치·버전 기록. 내보내기 프리셋: Windows(pc_build), Android 디버그 APK·출시 AAB(mobile_build, 출시 키는 사용자 보관). godot-cpp 출시·안드로이드 빌드 확인. 검증: 헤드리스 내보내기로 APK 생성.

**P9-02 터치 조작 ★** `[MOB-TOUCH-MOVE, MOB-TOUCH-DASH, MOB-TOUCH-ULT, MOB-TOUCH-PERK, MOB-TOUCH-SWIFT-PARRY, MOB-TOUCH-REAPER]` — 멀티터치 이동(승인 방식), 수동 조준의 모바일 처리(자동 조준 기본), 대쉬 버튼 + 방향 지정, 궁 버튼, 특전 창 열기 버튼·특전 설명 탭, 스위프트 패링 버튼(카드 화면 동작과 구분), 리퍼 회수 버튼·궁 처형 낫 투척. 테스트: InputEventScreenTouch/Drag 주입 헤드리스 테스트.

**P9-03 화면 개편 1: 전투·카드** `[MOB-TOUCH-CARD-BUTTONS, MOB-TOUCH-STAGE-PREVIEW, MOB-TOUCH-HOVER, MOB-TOUCH-PANELS, MOB-SAFE-AREA]` — 카드 선택·새로고침(↻)·강화(▲) 손가락 크기, 다음 단계 미리보기 = 길게 누르기, 호버 정보 = 탭/길게 누르기, 키보드 전용 창(메뉴·일시정지·도감·확률·속성·결과 전환·출격 포기) 화면 버튼, 안드로이드 뒤로 가기, 노치·둥근 모서리·내비게이션 바 안전 영역.

**P9-04 화면 개편 2: 나머지 화면** `[MOB-UI-SCREENS, MOB-TOUCH-PC-ONLY, MOB-TOUCH-KEY-LABELS, +LOC-FONTS, +LOC-NO-TRANSLATION]` — 메뉴·기체/난이도 선택·결과·랭킹·도감·설정·튜토리얼을 승인 디자인으로, F11·F3·키 재설정·M 음소거는 모바일에서 숨기거나 대체, 키·마우스 안내 → 터치 안내, 비라틴 대체 글꼴(번역 자체는 만들지 않음).

**P9-05 운석 굽기 ★** `[PERF-ORDER, PERF-BAKE, +BUG-METEOR-THIN-LINES]` — 운석 몸체·발광을 회전 프레임 아틀라스로(3D 입체감·회전·발광 모양 유지). 깜빡임 회귀 금지(일반 운석 발광은 윤곽 모든 점, 건너뛰기는 보스만)와 1px 미만 선 반짝임 해소를 연속 캡처로 확인. 성능 전후 표.

**P9-06 3D 기체·방벽 ★** `[VIS-SHIP-3D, VIS-BARRIER-3D, TOOL-MCP-ASK]` — 14종 3D 모델(운석과 같은 조명·면 처리), 기울기·회전 프레임 굽기, 선택 화면·튜토리얼·안내·전투 등 기체가 보이는 모든 곳 교체, 스킨 교체 가능한 구조. 방벽은 셰이더 + 깨짐 조각. 외형 시안(D9)을 사용자에게 먼저 보여 줌. Blockbench MCP는 이미 연결됨 — 다른 MCP가 필요하면 그때 사용자에게 알림.

**P9-07 3D 경험치 수정** `[VIS-XP-3D, VIS-QUALITY]` — 7등급(색·디테일 유지)을 assets/xp3d 실험 기반으로 확정(사용자 외형 확인) → 굽기 → xp_art 연결. 그래픽 품질 항목(부활 연출·3D 기체·방벽·경험치) 일괄 확인.

**P9-08 그 밖 최적화** `[MOB-PORT-OPTIMISE]` — 탄 묶어 그리기, 근처 경험치 합치기, 게임 화면만 낮은 해상도·UI는 원 해상도, 적 탄 상한(모바일 160), 30/60 FPS 선택, 발열 시 자동 품질 하향. 목표 FPS·기기 등급은 3-2 #46.

**P9-09 실제 휴대폰 측정** `[PERF-REAL-PHONE]` — 사용자가 APK를 설치해 성능 기록을 켜고 한 판(보고는 기존 성능 보고 경로 /performance로 올리거나 파일로 전달). 결과로 C++ 대상 목록 확정.

**P9-10 C++ 커널 ★** `[CPP-SCOPE, CPP-DIFFTEST, CPP-PLATFORMS]` — 측정으로 뽑힌 수학 커널만 GDExtension으로, 규칙은 GDScript. 커널마다 GDScript판과 같은 입력 비교 테스트(허용 오차 명시), PC(MSVC)·안드로이드(NDK) 둘 다 같은 결과, .gdextension 등록, 없을 때 GDScript로 되돌아가는 경로.

**P9-11 기체 스킨** `[META-COSM-SHIP]` — 보석으로 스킨 구매·적용, 재질 교체 후 다시 굽기.

**P9-12 모바일 완성 점검** `[MOB-PORT-PHONE]` — 안드로이드 휴대폰판 전체 흐름(PC 유지) 점검, 사용자 실기기 체감 확인.

### 10단계 — 계정·클라우드 저장

**P10-01 서버 계정 기반 ★** — A3의 표·세션·계정 번호·복구 코드·속도 제한, node 테스트, 마이그레이션·배포.
**P10-02 PC 구글 로그인** `[ACCT-PC-GOOGLE]` — 루프백 + PKCE, 서버 ID 토큰 검증, 계정 정보 보존.
**P10-03 안드로이드 Play 게임즈 로그인** `[ACCT-ANDROID-GPGS]` — 공식·유지되는 Godot 4 플러그인(버전 고정), 서버 인증 코드 교환.
**P10-04 클라우드 저장 ★** `[ACCT-CLOUD-SAVE]` — 코인·보석 포함 진행을 서버에 저장, 재설치·기기 변경 복원, revision 충돌 선택 화면, PC·모바일 공유 여부(3-2 #47).
**P10-05 번호 복구·계정 변경·삭제** `[ACCT-NUMBER-RECOVERY, ACCT-CHANGE, ACCT-DELETE, +LEGAL-PRIVACY]` — 고유 번호 표시 + 복구 코드, 계정 전환·연결 변경, 삭제(서버 데이터 포함, 앱 안 + 웹 요청 경로).
**P10-06 플레이 업적·랭킹 인증** `[META-ACH-GOOGLEPLAY, +SRV-SCORE-AUTH]` — 업적 id 매핑(사용자가 콘솔에 만든 업적), 점수 제출을 세션 인증 + 타당성 검사로.

### 11단계 — 대결 (병렬 필드)

**P11-01 대결 규칙 패킷(D7, 문서)** — 종료 조건(시간 제한 등), 2v2 팀 점수(제안 합산), 방해 카드 목록·효과·지속, 상대 진행 보기 항목, 점수 연동 카드의 대결 처리.
**P11-02 로컬 대결(봇 상대) ★** `[MP-VS-MODES, MP-VS-SCORE-DECIDES, MP-SCORE-SEPARATE, MP-VS-NO-SCORE-MULT, MP-BOT-VERSUS]` — 1v1·1v1v1·1v1v1v1·2v2, 점수로 승패, 점수는 플레이어별(점수 배율 스페셜·콤보는 각자 점수에), 대결에서는 점수 배율 스페셜이 나오지 않음, 봇 상대.
**P11-03 방해 카드·진행 보기** `[MP-VS-SABOTAGE, MP-VS-PROGRESS-VIEW]` — 레벨업 때 일반 카드 3장 위에 등급 없는 방해 카드, 상대 진행 표시.
**P11-04 방·실시간 서버 ★** `[MP-ROOMS, MP-NO-DUPLICATE-SHIP]` — 누구나 방 생성, 공개 설정 시 방 목록, 최대 4명, 같은 기체는 한 명만, 재접속.
**P11-05 친구** `[MP-FRIENDS]` — 계정 번호로 친구 요청·목록·초대, 친구와 같이 플레이.
**P11-06 온라인 대결 통합** — 실제 기기 2대 이상 시험(사용자).

### 12단계 — 협동 (호스트 권한)

**P12-01 다중 조종사 구조 ★** — RunState가 조종사 여러 명(적 조준은 가장 가까운 조종사, 피해·부활·카드는 조종사별), 기존 단일 기체 경로는 조종사 1명으로 동일 동작(전체 회귀 필수).
**P12-02 로컬 협동(봇) ★** `[MP-COOP-SHARED-LEVELS, MP-COOP-CARD, MP-COOP-PERK-PAUSE, MP-COOP-SPECIAL-VOTE, MP-COOP-DIFFICULTY-SCALE, MP-COOP-CONTRIBUTION, MP-BOT-COOP]` — 게임 레벨·특전 레벨 팀 공유, 레벨업 카드는 플레이어마다 다르고 모두 골라야 진행, 특전 창은 모두가 열었을 때만 멈춤, 스페셜 카드는 공용·투표(3회 유지, 동률 무작위), 인원 수에 따라 난이도 상승(배율 3-2 #50), 끝나면 플레이어별 기여도(가한 피해 등), 봇과 협동.
**P12-03 호스트 권한 네트워크 ★** — A4의 입력·스냅샷·보간, 방장 이탈 처리.
**P12-04 온라인 협동 통합** — 실제 기기 2대 이상 시험(사용자).

### 13단계 — 스토어·광고·결제·법무·출시

**P13-01 광고 ★** `[ADS-REWARDED-ONLY, ADS-NONE-AFTER-RUN, ADS-DAILY-GEMS, ADS-DOUBLE-XP, LEGAL-AD-CONSENT, PC-NO-ADS-IAP]` — 사용자가 골라 보는 보상형만(하루 1회 보석, 다음 판 기체 경험치 2배), 판 끝 광고 없음, UMP 동의(테스트 ID로 먼저), PC 빌드에는 광고 코드 자체가 없음.
**P13-02 결제 ★** `[IAP-GEM-PACKS, LEGAL-RECEIPT-VALIDATION, PC-NO-ADS-IAP]` — 모바일에서 보석 묶음 구매, 서버 영수증 검증 후 지급, 원장, 라이선스 테스터로 시험, PC에는 결제 없음.
**P13-03 법무·스토어 자료** `[LEGAL-PROB-DISCLOSURE, LEGAL-STORE-RATING, +LEGAL-PRIVACY]` — 유료 확률형(무작위 기본 업그레이드 등) 확률 공개 최종 점검, IARC 답변 초안, 개인정보처리방침·데이터 보안 양식 초안, 스크린샷·설명.
**P13-04 출시** `[GP-RELEASE]` — 사용자 업로드 키로 서명한 AAB → 내부 테스트 → 비공개 → 프로덕션.

## 3. 사용자에게 필요한 것

### 3-1. 사용자가 직접 할 일 (계정·콘솔·기기·비밀값 — Claude는 비밀번호·키를 입력하거나 보지 않는다)

| # | 언제 | 할 일 |
|---|---|---|
| 1 | P0-03, 10~12단계 배포 때 | 배포가 인증 오류로 막히면 cloudflare 폴더에서 `npx.cmd wrangler login`. 11단계 전에 Cloudflare 요금제에서 Durable Objects 사용 가능·한도 확인(비용 승인) |
| 2 | P9-01 이후 | 안드로이드 폰에서 개발자 옵션 → USB 디버깅 켜기(또는 출처 모를 앱 설치 허용), Claude가 만든 APK 설치 |
| 3 | P9-09 | 성능 기록을 켜고 10분 정도 한 판, 폰 기종 알려 주기 |
| 4 | P9-01 / P13-04 | 출시용 업로드 키를 직접 만들고(Claude가 keytool 명령 제공) 파일·비밀번호를 안전하게 보관·백업, Godot 내보내기 창에 직접 입력(로컬 저장) |
| 5 | 10단계 전 | 구글 플레이 콘솔 개발자 계정 등록(1회 25달러, 본인 인증), 앱 생성, 패키지 이름 확정(출시 후 바꿀 수 없음 — 그 전 디버그 APK는 임시 이름), Play 앱 서명 사용 |
| 6 | P10-03 | Play 게임즈 서비스 설정: Google Cloud 프로젝트 연결, OAuth 클라이언트(안드로이드: Claude가 알려 주는 SHA-1 등록, 웹: 서버 인증 코드용), 테스터 추가 → 클라이언트 ID를 Claude에게, 웹 클라이언트 비밀은 직접 `npx.cmd wrangler secret put GOOGLE_WEB_CLIENT_SECRET` |
| 7 | P10-02 | Google Cloud에서 OAuth 동의 화면(앱 이름·지원 이메일·개인정보처리방침 주소) + '데스크톱 앱' 클라이언트 만들기 → ID를 Claude에게 |
| 8 | P10-06 | 플레이 콘솔에 업적 만들기(Claude가 이름·설명·아이콘·매핑표 제공) |
| 9 | P13-01 | AdMob 계정·앱 등록, 보상형 광고 단위 생성(앱 ID·단위 ID 전달), 개인정보·메시지(동의 양식) 설정. 그 전엔 구글 공식 테스트 ID 사용 |
| 10 | P13-02 | 콘솔에 보석 묶음 상품 만들기(Claude 제안 ID·가격), API 액세스에서 서비스 계정 연결 후 키를 직접 `npx.cmd wrangler secret put PLAY_SERVICE_ACCOUNT`, 라이선스 테스터 추가, 결제 프로필(세무·사업자 등록 필요 여부는 사용자 확인) |
| 11 | P13-03~04 | 스토어 등록 정보 승인, 개인정보처리방침 게시 위치·연락 이메일, IARC 설문·데이터 보안 양식 제출(Claude 초안), 광고 포함 표시, 단계별 출시 승인 |
| 12 | P0-01 | CLAUDE.md·AGENTS.md의 Codex 관련 문구를 정리해도 되는지 답하기 |
| 13 | 11·12단계 | 기기 2대 이상(폰 2대 또는 폰 + PC)으로 온라인 대결·협동 시험 |

### 3-2. 열린 결정 (Claude 기본값으로 진행하다가 답에 맞춰 상수만 바꿈; ★는 승인 전 제작 금지)

| # | 결정 | Claude 기본값 | 필요 시점 |
|---|---|---|---|
| 1 | 루멘 궁 "30% 빠름"의 기준 | 다른 기체 중 가장 빠른 충전율 × 1.3(지금 1.69 — 문자 그대로 '모든 기체보다 빠름'). 대안: 기본 × 1.3 = 1.3(현재, 오리온과 같음) | 지금(P1-02) |
| 2 | 부활형 특전 재사용 | 3B 부활형은 120초 재충전(현 관례), 미래 시야는 판당 1회(설계), 최후의 반격은 지금처럼 판당 1회 — 하나로 통일할지 질문 | P1-04 |
| 3 | 순간 동결 부활 밀쳐내기 | 넣음(문자 그대로) | P1-04 |
| 4 | 차원 추격자 몸통 접촉 피해 없음(Claude 변경) | 유지 | P1-04 |
| 5 | 스웜 집중 사격 조건 | 기체+드론 또는 드론끼리 1초 안 같은 적 | P1-01 |
| 6 | 스웜 방어 드론 | 공격 드론 3기에 추가(현재) | P1-01 |
| 7 | 미러 (3) 0.1초 정지 | 넣지 않음 | P1-03 |
| 8 | 미러 궁: 설계 기본 효과(반사 피해 2배)와 Claude가 넣은 4초 전체 무적 | 2배 추가, 전체 무적은 빼고 닿는 탄·레이저만 무해 반사(몸통 충돌은 피해) | P1-03 |
| 9 | 미러 분광 반사 파편·프리즘 원반·원반 상한 | 파편 40%, 작은 원반 50%, 원반 최대 6(현재 구현) | P1-03 |
| 10 | 리퍼 초과 회수 효율 기준 | 범위 안 적 + 다가오는 적 × 남은 지속 피해 | P1-06 |
| 11 | 리퍼 궁 중 입력 | 좌클릭 처형 낫, 우클릭 회수 | P1-06 |
| 12 | 업적 기체 조건 | 리퍼 보스 무피격 처치, 오라클 불가능 5분 생존(대안: 어려움 최종 보스 무피격) | P8-11 |
| 13 | 오라클 (1) 보스 탄·반환 피해 | 보스 탄도 반환, 반환 피해 = 그 탄 피해의 300% | P1-07 |
| 14 | 별의 인도 감소 곡선 | 선형(+50% → +10%) | P1-07 |
| 15 | 미래 시야 부활 체력 | 3초 전 위치, 체력 50% | P1-07 |
| 16 | 그래비톤 합체 범위 | 모든 새 특이점(문자 그대로) | P1-09 |
| 17 | 합체 반경 식 | r0 × √n, 최대 2.5배 | P1-09 |
| 18 | 그래비톤 2A 대체 특전 | 붕괴 폭발이 닿은 특이점을 연쇄 붕괴, 단계마다 +20% | P1-09 |
| 19 | 블랙홀 종료 피해 방향 | 기체에 가까울수록 강함(최대 500%) | P1-09 |
| 20 | 블랙홀 지속 피해 nn | 0.5초마다 현재 체력 1% + 공격력 15% | P1-09 |
| 21 | 차원 추격자·보물 운석 | 보스급 규칙(흡인 안 됨, 처형은 보스 상한, 페이즈 없으니 처치) | P1-04 |
| 22 | 해킹 피해 공식 | 현재 식 × (그 운석 공격력 ÷ 같은 종류 기본 공격력): 강해진 운석일수록 세게, 연사·단발 공정성 유지 | P7-02 이전 아무 때 |
| 23 | 스위프트 파쇄 150% 해석·패링 수치 | 현재(1회 150% + 3초 40% 감속, 300%/600%/보스 절반/12발/2초) | P2-03 체감 후 |
| 24 | 플레어 2B 전이 반경 | 160px, 연쇄 제한 없음, 적마다 재점화 1초 대기 | P3-02 |
| 25 | 트리 '특전 추가' 의미 | 한 티어에서 A·B 둘 다 갖게 하는 노드(대안: 선택지 +1) | P8-08 |
| 26 | 시작 업그레이드 4·5번 노드 | 공용 노드 2개(모든 기체의 4·5번 해금), 출격당 1개 선택 | P8-08 |
| 27 | 시작 업그레이드 28종 내용 ★ | D1 승인안 | P3-07 |
| 28 | 기체 레벨 능력치·30번째 포인트 | 레벨당 공격력·최대 체력 +1%, 기체를 얻을 때 1점 | P8-06 |
| 29 | 기체 레벨 특성 84종 ★ | D8 승인안 | P8-09 |
| 30 | 기본 업그레이드 16종·상한 | 기획안 목록, 종류별 10레벨, 레벨당 1~3% | D5 |
| 31 | 가격표 | 기획안 제안(위 P8-03) | D5 |
| 32 | 상자 등급 규칙·포기한 판 | 중간 보스 일반~레어, 최종 레어~전설(진화형·높은 난이도·무피격이면 상승), 포기해도 이미 얻은 상자는 보존 | D5 |
| 33 | 일일 상점 코인 품목 | 기체 경험치·무작위 기본 업그레이드는 코인 가능, 기체는 보석만 | D5 |
| 34 | 계정 레벨 보상량 | D5 표 | D5 |
| 35 | 메타 강화 합계 상한 | +30% | D5 |
| 36 | PC 광고 보상 하루 횟수·PC 보석 배율 | 모바일과 같은 횟수, 1.5배 | D5 |
| 37 | 균열 수치(주기·시작, 유성우 %, 붕괴 면적/변, 현상금, 시간 가속 중첩, 쉬움 제외, 엘리트 상자) | D4 표(주기 60~90초, 붕괴는 변 기준 40%, 시간 가속 배율은 다른 배율과 곱) | P6-01 |
| 38 | 구역 전환 간격·목록 | 4분마다, 성운 → 블랙홀 지대 → 차원 경계 | P6-01 |
| 39 | 점수 연동 카드 ★ | D3 승인안 | P5-02 |
| 40 | 경험치 드랍 곡선 | 5분마다 처치당 경험치 ×1.5, 요구량도 같이 | P5-04 |
| 41 | 불가능 보스 패턴 ★ | D2 승인안 | P4-03 |
| 42 | 즉사기와 부활 | D2에서 제안 | P4-03 |
| 43 | 어려움 돌진 속도 이중 곱(×1.44) | 돌진은 ×1.25만 | P4-01 |
| 44 | 불가능 피날레 결정(kind 0) | 연출용이라 예외로 둠 | P2-01 |
| 45 | UI 시안·화면 방향·조작 방식 ★ | 가로 고정, 떠 있는 조이스틱 + 자동 사격 | P8-00 |
| 46 | 모바일 목표 FPS·기기 등급 | 중급 폰 60, 저사양 30 모드 | P9-08 |
| 47 | PC·모바일 진행 공유 | 공유하되 PC에서 번 보석은 PC 배율 기록(남용 시 조정) | P10-04 |
| 48 | 계정 복구 | 번호 + 복구 코드(번호만으로는 불가) | P10-01 |
| 49 | 대결 규칙(종료 조건, 2v2 점수, 방해 카드, 진행 보기) ★ | D7 승인안(제안: 10분 제한 또는 전원 사망, 2v2 합산) | P11-01 |
| 50 | 협동 점수·투표·인원 난이도·기여도 | 점수 개인별, 스페셜은 투표(점수 배율 스페셜은 개인 점수에만), 인원당 적 체력 +60%·출현 +25% | P12-02 |
| 51 | 봇 강도·대결 봇 방식 | 쉬움/보통/어려움 3단계, 실시뮬레이션(느리면 점수 곡선) | P11-02 |
| 52 | 출시 시점 | 기본은 이 순서(멀티 뒤 출시). 원하면 13단계를 10단계 뒤로 당겨 멀티 전에 출시(의존성 문제 없음) | 10단계 전 |
| 53 | 꾸미기 수량·종류 | 테마 2, 기체당 스킨 1 | P8-14 |

### 3-3. 사람만 판단할 것 (헤드리스로 대신 못 함)
- 14종 기체의 손맛·수치, 특전 체감, 스위프트 패링·빙결 체감, 불가능 보스 난이도, 균열 재미, 경제 속도.
- 외형: 신규 기체 2D 임시 그림, 3D 기체·방벽·경험치, UI 시안, 강화 연출.
- 실기기: 터치 조작, 휴대폰 성능·발열, 온라인 대결·협동.

## 4. 위험과 안전장치

| 위험 | 안전장치 |
|---|---|
| run_state.gd(2,600줄)·world.gd(4,300줄) 집중 수정으로 회귀·충돌 | 모듈 훅(A1), P3-01 이후 `ship_id ==` 금지 정적 검사, 공유 파일을 건드리면 run_all 전체, 병렬 worktree는 파일이 안 겹치는 묶음만(0단계, P2-01·02, P3-02~05, P6-03·04, P9-01, 설계 패킷), 공유 훅 추가는 main에서 단독 묶음으로 |
| 신규 기체 무기(광선·드론·원반·특이점 40·낫 15)의 성능 저하 | 기체마다 60초 틱 시간 프로브·상한, P1-12 14종 표, 60 FPS 예산 |
| 사용자 말과 다른 해석이 굳어짐 | 문자 그대로 원칙, "(Claude 값)" 표시, 3-2 일괄 질문, ★ 패킷은 승인 전 제작 금지, ★ 묶음은 원문 대비 하위 에이전트 검토 |
| 이미 끝났다고 표시한 항목의 숨은 결함(0-1 표의 여러 건) | 0-1 정정표 유지, 묶음 끝마다 "남은 것" 칸을 비우지 않음, 증거 표(P0-02) |
| 저장 깨짐·마이그레이션 실패로 진행·결제 재화 손실 | 원자적 쓰기, 백업 3개, 해시, 고정 파일 마이그레이션 테스트, 옛 키 한 버전 유지, 결제 보석은 서버 원장 |
| 경제 남용(기기 시계 조작, PC 보석) | 서버 시각, 되감기 방지, ledger, PC 배율 기록, 메타 상한 |
| 점수 위조·계정 탈취 | 세션 인증 + 타당성 검사(+SRV-SCORE-AUTH), 번호 + 복구 코드, 속도 제한, 비밀값은 사용자만 등록 |
| 서버 변경이 실서버를 망가뜨림 | 마이그레이션 전 D1 백업, `wrangler dev` 로컬 왕복, 실서버는 읽기 확인만, v1 경로 이행 기간 유지 |
| 써드파티 플러그인(Play 게임즈·결제·AdMob)이 Godot 4.6.3과 안 맞음 | 공식·유지되는 출처만, 버전 고정·기록, P9-01 직후 빈 프로젝트에서 시험 빌드 |
| C++ 결과가 GDScript와 다름, 기기마다 다름 | 차등 테스트(허용 오차), MSVC·NDK 두 빌드 비교, 확장이 없으면 GDScript 경로 |
| 협동 다중 조종사 구조 변경의 큰 회귀 | 협동 단계에서만, 조종사 1명 = 기존 동작 동일성 테스트, 봇으로 오프라인 먼저 |
| 네트워크 비용·지연 | 대결은 요약만 중계, 협동은 차분 압축·탄 사건화, Durable Objects 사용량 확인(3-1 #1) |
| 창이 떠서 사용자 게임 방해 | 테스트 헤드리스, 렌더는 Run-Hidden만, 사용자 프로세스·에디터를 건드리지 않음 |
| 간헐 실패 테스트(enemy_logic_fixes 병렬) | run_all이 1회 재실행·표시, 단독 재실행 통과 기록 |
| 긴 계획·여러 세션으로 맥락 손실 | CURRENT_TASK 선점, HANDOFF·PROJECT_STATE 갱신, 묶음을 한 세션 크기로, 이 계획의 묶음 ID로 TASKS 관리 |
| 출시 요건 누락(개인정보·삭제·확률 공개) | +LEGAL-PRIVACY, P8-07 확률 화면, P10-05 삭제 경로, P13-03 점검표 |

## 부록. 묶음 순서 요약
0단계 P0-01~03(병렬) → 1단계 스웜·루멘·미러 보강(P1-01~03) → P1-04 → P1-05 → 리퍼(P1-06) → 오라클(P1-07) → 팬텀(P1-08) → 그래비톤(P1-09) → P1-10 → 스펙터(P1-11) → P1-12 → 2단계 P2-01~03(P2-01·02는 1단계 중 병렬 가능) → 3단계 P3-01 → P3-02~05(병렬 가능) → P3-06 → P3-07(D1은 1단계 중 미리) → P3-08~10 → 4단계 P4-01~05(D2는 미리) → 5단계 P5-01~04 → 6단계 P6-01~05 → 7단계 P7-01~03 → 8단계 P8-00(7단계 중 미리)~P8-15 → 9단계 P9-01(언제든 미리)~P9-12 → 10단계 P10-01~06 → 11단계 P11-01~06 → 12단계 P12-01~04 → 13단계 P13-01~04.

(같은 내용 사본: C:\Users\김은준PC\AppData\Local\Temp\claude\1912b5317074d09e\c268e9b9-4a71-4e4b-9a13-54d8597c57d8\scratchpad\masterplan\plan.md — 체크리스트 272개 ID가 모두 묶음 범위 목록에 들어 있음을 스크립트로 확인함.)