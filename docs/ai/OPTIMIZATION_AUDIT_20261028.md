# Stellaria 전반 최적화 감사 — 2026-10-28

담당: Codex GPT-5.6 Sol medium. 이 문서는 진단과 실행 순서이며, 이번 카드 작업에서 최적화 코드를 한꺼번에 적용하지 않는다. 수치는 현재 플레이 기록과 코드 구조를 근거로 한 예상 범위이지 보장값이 아니다. 모든 변경은 동일한 `final3` fixture와 실제 플레이 기록으로 전후 비교해야 한다.

## 확인된 기준선

- 실제 긴 플레이 1: 평균 93.6 FPS, 하위 5% 43.4 FPS. 최종 보스 3페이지 평균 43.2 FPS, draw call 최대 2,712.
- 이전 상세 표본: 최종 보스 3페이지 평균 40.04 FPS, world draw 10.06 ms, 그중 운석 반복 6.79 ms와 `outline_flash` 4.69 ms가 가장 컸다.
- 470초 이후 표본: 평균 36.10 FPS, draw call 2,414, world 10.25 ms, 운석 5.94 ms, 장판·궤적 2.59 ms.
- 개체 수가 적을 때도 140~150 ms 멈춤이 있어 지속 부하와 별개로 첫 리소스/셰이더 사용, UI 재구성, 할당 급증도 의심된다.
- 최근 경량 `final3` headless 표본은 13.93 ms wall, render CPU 2.72 ms, GPU 2.62 ms, simulation 0.22 ms, draw call 1,359였다. 한 장면·한 PC 표본이라 실제 긴 플레이의 병목이 해결됐다는 증거는 아니다.
- 현재 장점: 탄환-운석 충돌에는 160 px 공간 그리드가 있고, 운석 몸체/윤곽 일부는 별도 레이어와 배치 배열을 사용하며, 카드 화면은 무조건 매 프레임 재그리던 문제를 이미 줄였다.

## 우선순위와 예상 효율

|순위|방안|현재 적용 지점|예상 효율|위험/비용|
|---:|---|---|---|---|
|1|운석 몸체·피격 윤곽·적탄·단순 파편을 `MultiMeshInstance2D` 또는 소수의 `RenderingServer` canvas item으로 묶기|`world.gd` 운석/outline/hostile draw|P3 draw call 40~75% 감소, 렌더 2~6 ms 절감 가능|높음. 그리기 순서·개별 색·피격 플래시를 instance custom data로 옮겨야 함|
|2|최종 보스 3페이지 시각 예산제|윤곽 플래시, 장판, 궤적, glow, 파편|혼잡 프레임 15~35%, 최저 FPS 크게 개선|중간. 중요한 경고는 절대 줄이면 안 됨|
|3|정적/저주기/매프레임 레이어 분리|현재 `World.queue_redraw()`가 전체 동적 그림을 갱신|world draw 1~4 ms, CPU 제출량 감소|중간~높음. 레이어별 dirty 규칙 필요|
|4|런 시작과 보스 진입 전 리소스·셰이더·폰트·오디오 프리웜|140~150 ms 간헐 멈춤|첫 사용 hitch 50~90% 완화 가능|낮음~중간. 로딩 시간이 조금 늘어남|
|5|배열 복제/필터/슬라이스 제거와 객체 풀|`run_state.gd`의 매프레임 `duplicate/filter/slice`, 효과·피격 숫자|GC/RefCount 급증 완화, 혼잡 CPU 10~25%, 긴 spike 감소|중간. 역순 제거 또는 swap-remove의 순서 의미 검증 필요|
|6|충돌 공간 그리드 범위 확대|현재 주탄→운석만 주로 그리드 사용|다수전 simulation 10~35%|중간. 체인·폭발·소환수·접촉·장판별 셀 범위 필요|
|7|카드/UI 노드 풀과 텍스트 레이아웃 캐시|레벨업, ESC 보유 강화, 도감|카드 진입 hitch 30~70%, 안정 FPS보다 체감 멈춤 개선|중간|
|8|저해상도 glow/후처리 SubViewport|넓은 반투명 glow·vignette 중첩|GPU fill 10~30%|중간. 화질 비교 필요|
|9|원거리/화면 밖 LOD·culling|운석 세부선, 트레일, 파편, 체력바|혼잡 렌더 10~25%|낮음~중간|
|10|GDScript 데이터 구조 압축 또는 선택적 GDExtension|수천 개 Dictionary/문자열 키 접근|CPU 10~40% 가능하나 마지막 수단|매우 높음. 먼저 1~9를 측정해야 함|

## 구체적인 적용 목록

### 렌더링·GPU

1. 반복 도형을 종류/재질/블렌드별 버킷으로 나눠 한 번에 제출한다. 운석 본체, 동일 탄, 경험치 결정, 단순 트레일, 파편이 1차 대상이다.
2. MultiMesh는 화면 영역을 4~9개 구역으로 나눠 사용한다. 하나의 거대한 MultiMesh는 개별 culling이 안 되므로 전체 화면 밖 인스턴스까지 그리는 부작용을 피한다.
3. 피격 색·감염 색·회전·스케일·수명은 `INSTANCE_CUSTOM`/instance color로 전달하고 개별 CanvasItem/Material 생성을 금지한다.
4. `outline_flash`는 모든 선을 매 프레임 재생성하지 말고, 기본 윤곽 mesh를 캐시한 뒤 플래시 강도만 shader parameter/instance data로 바꾼다.
5. 최종 보스 P3 예산: 위험 판정 경고는 60 Hz 유지, 장식용 glow/파편/잔상은 30 Hz, 멀리 있거나 작은 것은 15 Hz 또는 생략한다.
6. 같은 위치에 겹치는 트레일은 거리/각도 기준으로 병합하고, 최근 N개만 고품질로 유지한다.
7. 큰 반투명 원·vignette·안개는 1/2 또는 1/4 해상도 SubViewport에서 합성해 fill-rate를 줄인다.
8. 동일 texture/material을 연속 그리도록 정렬하고 additive/alpha 전환 횟수를 줄인다. 재질은 공유하며 런타임 복제를 피한다.
9. 화면 밖 체력바, 이름, 트레일, 파편, 소환수 장식은 조기에 건너뛴다. 화면 가장자리 진입 경고처럼 게임 정보인 요소는 예외다.
10. GPU particle이 적합한 순수 장식 파편/불꽃은 CPU Dictionary 목록 대신 GPUParticles2D 또는 버킷 shader로 이전한다.

### 시뮬레이션·CPU

1. `Array.duplicate()` 후 erase하는 루프는 역순 인덱스 삭제나 swap-remove로 바꾼다. 순서가 판정 우선순위인 배열은 역순 삭제만 사용한다.
2. 매 프레임 `filter`, `slice`, 익명 함수 생성을 없애고 재사용 typed Array/PackedArray에 직접 채운다.
3. 총알·적탄·경험치·트레일·장판·파편·피격 숫자는 최대치를 미리 예약한 풀에서 재사용한다. 단순 Dictionary 신규 생성/해제를 줄인다.
4. 기존 탄환 공간 그리드를 폭발/체인/소환수/플레이어 접촉/보스 장판 후보 검색에도 공유한다. 한 프레임 중 적 목록이 바뀌었을 때만 재구축한다.
5. 거리 제곱 비교로 `distance_to`/sqrt를 줄이고, 루프 안의 `load`, 문자열 조합, Dictionary 기본값 계산을 밖으로 뺀다.
6. 보스 패턴의 sin/cos, 고정 다각형, 카드 텍스트 측정, 운석 기본 vertex는 사전 계산한다.
7. 효과 업데이트 주기를 분리한다. 판정과 입력은 60 Hz, 장식 animation은 30 Hz, 먼 배경은 15~20 Hz로 보간한다.
8. 비활성 UI/도감/ESC 탭/튜토리얼 패널은 process와 redraw를 끈다. 신호 기반 갱신으로 polling을 줄인다.
9. `Engine.get_frames_drawn`, 서버 통계처럼 값을 반환하는 RenderingServer 조회는 계측 모드에서만 실행한다. 서버 동기화 조회를 일반 매프레임 경로에 넣지 않는다.
10. GDScript 최적화 후에도 script self time이 남으면 가장 뜨거운 충돌/배치 채우기만 C# 또는 GDExtension/Packed 구조로 이전한다. 전체 게임 재작성은 금지한다.

### 로딩·hitch·메모리

1. 메인 메뉴→기체 선택 동안 보스 P3 shader, 카드 tier shader, 주요 폰트 glyph, 특수탄, BGM/SFX를 보이지 않는 작은 프리웜 패스로 한 번 사용한다.
2. 카드 3장과 리롤 교체는 Control/CardView를 파괴·생성하지 말고 내용만 바꾼다. 글꼴 크기 맞춤 결과를 `(font,text,width,size)` 키로 캐시한다.
3. 보스 전환 중 리소스 `load()`를 금지하고 모든 경로를 preload/cache한다. 오디오는 스트림 재사용, 동시 voice와 cooldown 상한을 유지한다.
4. 품질 단계별로 GPU 메모리/효과 최대치를 명시한다. 자동 품질은 단일 느린 프레임이 아니라 1~2초 이동평균과 hysteresis로만 바꾼다.
5. 검증/캡처/GIF는 배포 export에서 제외한다. 프로젝트 작업 폴더 용량과 실행 메모리는 별개지만 export 필터와 `.pck` 구성을 확인한다.
6. 디버그 성능 기록과 상세 섹션 타이머는 개발 빌드 또는 명시적 기록 모드에서만 켠다.

## 권장 구현 회차

1. **계측 고정**: 동일 seed의 일반 난전, 카드 화면, 보스 P2, P3를 60초씩 기록하고 p50/p95/p99, 최대 stall, draw call, section self time을 저장한다.
2. **낮은 위험 hitch 패치**: 프리웜, UI 풀, 텍스트 캐시, 매프레임 임시 배열 제거. 체감 멈춤을 먼저 줄인다.
3. **P3 예산/LOD**: 경고 판정은 보존하고 장식 update/draw 빈도와 상한만 조절한다.
4. **렌더 배치 1차**: 적탄·경험치·단순 파편 MultiMesh. 화면과 판정이 달라지지 않는 군부터 옮긴다.
5. **렌더 배치 2차**: 운석 몸체와 outline/flash를 cached mesh+instance data로 전환한다. 가장 큰 기대 효과지만 시각 회귀 검사가 필요하다.
6. **충돌/데이터 구조**: 공간 그리드 확대, 풀, packed data. 앞 단계 후 simulation이 실제 병목일 때만 진행한다.
7. **마지막 수단**: 선택적 GDExtension. 위 단계 후에도 목표 하드웨어의 p95가 16.7 ms를 넘을 때만 한다.

각 회차 통과 조건은 평균 FPS가 아니라 `p95 frame ≤ 16.7 ms`, `p99/최대 stall 개선`, `P3 draw call 감소`, 경고 가독성·판정 동일성이다. 한 수치가 좋아지고 다른 수치가 악화되면 완료로 간주하지 않는다.

## 공식 Godot 근거

- [General optimization tips](https://docs.godotengine.org/en/4.5/tutorials/performance/general_optimization.html): 먼저 계측하고 알고리즘/데이터 구조와 사전 계산을 우선한다.
- [Optimization using MultiMeshes](https://docs.godotengine.org/en/stable/tutorials/performance/using_multimesh.html): 대량 반복 인스턴스를 한 draw primitive로 처리할 수 있으나 개별 culling이 안 되는 한계가 있다.
- [MultiMeshInstance2D](https://docs.godotengine.org/en/stable/classes/class_multimeshinstance2d.html): 2D 반복 렌더와 투명 영역 fill-rate 절감에 적합하다.
- [Optimization using Servers](https://docs.godotengine.org/en/stable/tutorials/performance/using_servers.html): 낮은 수준의 CanvasItem/RenderingServer 경로와 매프레임 동기 조회의 stall 위험을 설명한다.
- [Godot profiler](https://docs.godotengine.org/en/latest/tutorials/scripting/debug/the_profiler.html): frame/physics/script의 inclusive/self time을 분리해 병목을 확인한다.

