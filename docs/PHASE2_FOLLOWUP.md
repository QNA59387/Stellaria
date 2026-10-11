# 2회차 원본 대조·후속 구현 — 2026-10-06

후속 갱신: `CARD_EFFECTS_PROGRESS.md`에서 아래 미이식 40개의 효과 처리 연결과 검증을 진행했다. 아래 86/40 숫자는 이 문서 작성 당시 기준이며, 최신 상태는 후속 기록을 우선한다.

권장 모델: Astra High. 이번 작업은 2회차 잔여 구현의 첫 묶음이다. 2회차 전체 완료 아님.
원본 기준은 보존본 `reference/arcade`이다. 최신 다운로드 원본과 해시 재비교는 수행하지 않았다.

## 이번에 원본과 다른 부분을 수정한 항목

- 카드 추첨: 원본 `upgrades.rarity_distribution/choices/tier_probabilities` → `scripts/core/card_rules.gd`. **이미 이식됨**. 카드 수를 곱하지 않고 등급을 먼저 추첨, 같은 카드 제외, 실행 RNG로 셔플, 3장 평균 주변확률 계산. 잔여 한 장뿐인 등급도 처리한다.
- 신성 해금: 원본 `config.DIVINE_LEVEL=8` → 카드와 상자의 공통 이용 가능 풀. **이미 이식됨**. Lv.8 전 신성 제외.
- 행운: 원본 `1+floor(elapsed/60)*0.2+luck`과 10레벨 추첨의 최소 레어·행운 ×10 → RunState. **이미 이식됨(규칙)**. 원본 룰렛 애니메이션은 미이식.
- 기본 사격: 원본 engine.shot/tick → fire_bullet/tick. **일부 이식됨**. 추가 발사 최대 7발, 간격 0.12rad, 관통 횟수와 같은 적 재명중 방지, 플라즈마 피해/크기, rage 피해 조건 적용. 유도/폭발/화상 등은 아래 미이식 효과에 남는다.
- 일반 접촉 피해: 원본 config.CONTACT_DAMAGE → ID 0/1/2/3/24 = 14/8/24/17/30. **이미 이식됨(5종)**. 기존 전체 14 고정 오류 수정.
- 일반 스폰: 기본 0/1/2/3 중 대형 가중치 0.3 복원. **일부 이식됨**. 원본 전체 운석 풀과 사격 운석 비율은 미이식.
- 분열: 원본 기본 경험치 6과 자식 생성 시 20개 상한 복원. **이미 이식됨(처치 규칙)**. 기존 XP 12 오류 수정.
- 보물: 직선 횡단 이동, 7~9초 수명, 크기 변화, 만료 시 보상/발견 없음, 처치 시 HP 15 회복. **이미 이식됨(기본 행동)**.
- 상자: 90초 섹터별 가중치·chest_luck, 열 수 없는 상자를 유지. **일부 이식됨**. 일반~신성 7등급에 조건부 적용. 원본 스페셜 확률·공개/확정 연출은 미이식(스페셜은 5회차).
- 상자 외형: 원본 PNG 7종 → assets/ui/chests → World. **일부 이식됨**. 원본 이미지와 비율 유지, 48px 범위로 표시. 원본 애니메이션/정확한 크기/레이어 일치까지 완료 아님.
- 카드 도감: 원본 카드 데이터 → H 요약의 전체 목록 버튼. **일부 이식됨**. 126개 이름·등급·효과·중첩, 전체/보유 필터, 스크롤/ESC 복귀. 원본 레이아웃 복원과 메뉴 진입은 미이식.
- 확률 화면: 실제 이용 가능 풀의 3장 평균 확률, 레벨/행운/해금 설명. **이미 이식됨(일반 추첨 표시)**. 상자별 확률 상세 UI는 미이식.

## 카드 효과 대응 — 126개 전체

아래 상태는 **카드의 게임 효과 연결** 기준이며, 모든 카드의 시각·사운드·밸런스 완료를 의미하지 않는다. 기존 phase1의 126개 카드 검사는 통계 저장만 확인하므로 그 통과만으로 효과 완료를 판정하지 않았다.

### 이미 이식됨 — 86개

- 55개: `power_0..4`, `rapid_0..4`, `engine_0..4`, `hull_0..4`, `velocity_0..4`, `study_0..4`, `critical_0..4`, `repair_0..4`, `magnet_0..4`, `shield_0..4`, `shield_charge_0..4`. 기존 11개 기본 효과가 전투에서 소비된다.
- 12개: `chest_luck`, `greater_chest_luck`, `plasma`, `leech`, `double`, `pierce`, `rage`, `revive`, `heart`, `luck`, `aegis`, `nebula`. 이번에 추첨/전투/복합 효과 연결.
- 19개: `celestial_luck`, `pulse_cell`, `lucky_shard`, `alloy`, `aim_module`, `charge_core`, `vacuum`, `scatter`, `reactor`, `medbay`, `bastion`, `stellar_drive`, `solar_forge`, `astral_fortress`, `lucky_constellation`, `void_cannon`, `nova_engine`, `immortal_hull`, `star_luck`. 위와 같은 효과 키/원본 수치를 재사용한다.

### 미이식 — 40개

데이터·추첨·소유/통계 누적은 존재하지만 아래 카드의 실제 고유 효과는 아직 연결되지 않았다. 현재 추첨 풀에도 남아 있으므로 2회차 완료로 판정할 수 없다.

- 버프 드롭 5개: `supply_0..4`.
- 탄환/명중 15개: `missile`, `cascade`, `incendiary`, `shrapnel`, `execute`, `knockback`, `rebound`, `burst`, `seek`, `chain`, `thermal`, `flare`, `hunter`, `arc`, `boss`(보스전 검증은 4회차).
- 지속/주기/보조 16개: `freeze`, `drone`, `orbit`, `nova`, `gravity`, `twin`, `sun`, `time`, `storm`, `meteor`, `judgment`, `singularity`, `glacier`, `gravity_well`, `vanguard`, `eternal_orbit`.
- 복합/위성 4개: `creation`, `ruler`, `cataclysm`, `celestial_orbit`.

## Godot 확장 기능

- 부동소수점 시간 간격에서도 빠른 탄환이 통과하지 않는 구간 충돌과 첫 접촉 순서 계산. 원본 카드 수치와 별개인 엔진 안정성 보강.
- Python 확률 결과를 기준값으로 비교하는 결정적 검사와 960x540 독립 창 시각 검사.
- 카드 규칙 모듈 분리. 원본 게임 규칙 자체는 확장 기능으로 분류하지 않는다.

## 다음 작업과 모델

1. **Astra High** — 남은 카드 40개를 원본 효과별로 묶어 구현. 먼저 탄환 명중/상태 효과 공통 구조(화상, 폭발, 유도, 도탄, 연쇄), 이후 보조/주기/복합/드롭 효과. 3회차 특수 적에서 같은 상태 처리를 재사용한다.
2. **Astra High** — 원본 파라미터 대조, 이번 확률/관통/부활의 영향 검사, Funplay 실제 전투. 변경 없는 검사를 매번 전부 반복하지 않는다.
3. **Sol Medium** — 규칙 확정 후 사운드 매핑·단순 UI 연결처럼 범위가 분명한 구현 묶음에 선택 가능. 복잡한 효과 설계·완료 판정은 Astra High 권장.
4. **Astra High + 사람 플레이** — 남은 일반 적/상자 연출 후 한 판 완주·재시작 검증. 완료 기준을 충족한 뒤에만 2회차 완료로 변경.

Luna Medium은 확정된 문구/간격 수정 정도에 한정하는 편을 권장한다. 모델 전환은 작업 시작 전에 사용자에게 표시한다.
