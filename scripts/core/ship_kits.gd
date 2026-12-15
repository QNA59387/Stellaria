extends RefCounted
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const ShipModules = preload("res://scripts/ships/modules.gd")
## Each ship's own gun and trait (user request 2026-10-22: different attack styles and a trait per ship, the examples were not meant
## literally). RunState asks this table when it fires, moves shots, takes a hit or kills; the world draws each ship's shots its own way.
##
##   오리온   standard twin shots            trait 집중: 3 s without being hit -> attack +30%, max health +30%, speed +15% (until the next hit)
##   플레어   fireballs                       trait 불씨: hitting a burning enemy adds 0.3 s to its burn (up to 8 s)
##   스플리터 two taps 0.07 s apart           trait 분열: after three 1+1 attacks, the fourth is 4+4
##   타이탄   shotgun: 5 heavy pellets       trait 장갑: contact damage taken x0.4, ramming deals 6x attack once per contact; hit -> +30% speed for 2 s
##            (2026-10-23: a narrower fan, no range limit; each pellet does 10 at the base attack up close, falling to 5 by 245 px and staying 5)
##   스위프트 rapid taps: twice as fast, light trait 질주: a kill gives 4 stamina
##   피어서   a lance that starts slow and     trait 관통 가속: each enemy a shot has passed through adds +12% to it
##            accelerates (Brawl Stars mage)

## rate: fire rate factor; damage: per shot; pellets: extra shots per volley; spread: fan factor; speed: start speed factor;
## radius: hitbox radius (drawn to match); life: seconds before it fades (0 = normal); accel: speed gained per second (px/s^2);
## max_speed: the cap for an accelerating shot.
const WEAPONS := {
	# 오리온 raised 2026-10-23 (the user: plain, the lowest damage, a weak ultimate): +35% damage, +10% rate.
	"orion": {"rate": 1.1, "damage": 1.15, "pellets": 0, "spread": 1.0, "speed": 1.0, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	# 플레어 as Brawl Stars' Ember (user request 2026-10-23): a short cone of flame, five tongues that pass through every enemy and set it
	# alight; short reach, so it has to come close.
	"flare": {"rate": 1.1, "damage": 0.6, "pellets": 4, "spread": 2.2, "speed": 1.5, "radius": 10.0, "life": 0.65, "accel": 0.0, "max_speed": 0.0, "pierce": 99, "ignite": 2.5},
	# 1.7 trigger pulls/s; every pull has its own 0.07 s follow-up in RunState.
	"splitter": {"rate": 0.85, "damage": 0.9, "pellets": 0, "spread": 1.8, "speed": 1.0, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"titan": {"rate": 0.6, "damage": 10.0 / 10.5, # the user's 10 -> 5 per pellet stays at the new base attack 10.5
		 "pellets": 4, "spread": 1.1, "speed": 1.45, "radius": 7.5, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "falloff": [110.0, 245.0, 0.5]},
	"swift": {"rate": 2.0, "damage": 0.80, "pellets": 0, "spread": 0.7, "speed": 1.3, "radius": 3.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	# The Piercer carries the full seeker source-card effect by default, so its own lance is reduced (summon damage unchanged).
	# 2026-10-28 (Claude, user delegated): 10%, not 15% -- seekers need kills and add nothing against a boss, where 15% left
	# single-target DPS at 62.4 against Orion's 91.6; crowds still gain about 10% from the seekers.
	"piercer": {"rate": 0.8, "damage": 2.3 * 0.90, "pellets": 0, "spread": 0.8, "speed": 0.35, "radius": 5.0, "life": 0.0, "accel": 1500.0, "max_speed": 1100.0, "bounce": 1},
	# 스웜 (2026-12-12): the main gun is half of 오리온's; the drones do the work (scripts/ships/swarm.gd).
	"swarm": {"rate": 1.1, "damage": 1.15 * 0.5, "pellets": 0, "spread": 1.0, "speed": 1.0, "radius": 3.5, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	# 루멘 fires no bullets (scripts/ships/lumen.gd): these numbers only let the ship screen's chart compare it -- the beam held on
	# one target (BEAM_DPS 1.6 x attack a second, ramping to x2.5; about x2.2 on average): 1.6 x 2.2 / 2 = 1.76; reach 420.
	"lumen": {"rate": 1.0, "damage": 1.76, "pellets": 0, "spread": 0.0, "speed": 1.0, "radius": 4.0, "life": 420.0 / 304.75, "accel": 0.0, "max_speed": 0.0, "ignite": 3.0},
	# 미러 fires no bullets either (scripts/ships/mirror.gd): about 2.6 disc hits a second in a crowd, a little fewer on one target.
	"mirror": {"rate": 1.2, "damage": 1.0, "pellets": 0, "spread": 0.0, "speed": 1.0, "radius": 13.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "pierce": 2},
	# 리퍼 throws scythes (scripts/ships/reaper.gd, rate as here): on one target a throw is worth its hit (1.8) x (90% of instants +
	# the bleed's 37.5% a second spread over the throws) -- 1.134; they pass through everything.
	# 스펙터: hack grenades (2026-12-13 user; scripts/ships/spectre.gd shapes them): 1.2 a second, big (radius 10) and slow (about
	# 340 px/s, slowing to a stop at 400); 100% on the one touched and a 50% blast round it (that one too) -- 150% on one target, 90%
	# of the old data shots' single-target damage, with the blast and five hacked meteors on top.
	"spectre": {"rate": 0.6, "damage": 1.0, "pellets": 0, "spread": 1.0, "speed": 340.0 / 304.75, "radius": 10.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	# 그래비톤 fires its own gravity shells (scripts/ships/graviton.gd): one every 2.5 s (2026-12-13 user: very slow, strong shots); on
	# one target a shell is worth its hit (300%), six singularity ticks (40%) and the collapse (135% +15%) -- 6.95x.
	"graviton": {"rate": 0.2, "damage": 6.95, "pellets": 0, "spread": 0.0, "speed": 1.4, "radius": 9.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "pierce": 3},
	# 팬텀 (2026-12-13 user): four daggers 0.07 s apart, then 0.5 s, reach 300; each bounces between enemies three times
	# (scripts/ships/phantom.gd throws them). "rate" here is daggers a second / 2 (4 per 0.71 s), so the selection screen reads the
	# same DPS as play: 5.6 daggers x 47% -- about 4% over the old two blades, as a gem ship; the bounces and the blink do the rest.
	"phantom": {"rate": 2.0 / (3.0 * 0.07 + 0.5), "damage": 0.47, "pellets": 0, "spread": 0.3, "speed": 1.6, "radius": 6.0, "life": 300.0 / (304.75 * 1.6), "accel": 0.0, "max_speed": 0.0},
	# 오라클: 오리온's gun with fast star shots that lead their target (scripts/ships/oracle.gd turns each shot).
	"oracle": {"rate": 1.1, "damage": 1.15, "pellets": 0, "spread": 1.0, "speed": 1.7, "radius": 4.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"reaper": {"rate": 0.8, "damage": 1.8 * 1.134, "pellets": 0, "spread": 0.0, "speed": 1.0, "radius": 16.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "pierce": 4},
	"nova_core": {"rate": 0.45, "damage": 3.8, "pellets": 0, "spread": 0.0, "speed": 2.0, "radius": 12.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "pierce": 99},
	"valkyrie": {"rate": 0.9, "damage": 1.65, "pellets": 0, "spread": 2.0, "speed": 1.0, "radius": 14.0, "life": 0.7, "accel": 0.0, "max_speed": 0.0, "pierce": 99},
	"eclipse": {"rate": 1.8, "damage": 0.95, "pellets": 0, "spread": 0.8, "speed": 1.8, "radius": 7.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "pierce": 3, "ignite": 2.0},
	"bastion": {"rate": 1.35, "damage": 1.25, "pellets": 0, "spread": 0.6, "speed": 1.2, "radius": 5.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"virus": {"rate": 1.95, "damage": 0.88, "pellets": 0, "spread": 0.8, "speed": 1.35, "radius": 5.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"chronos": {"rate": 1.85, "damage": 1.08, "pellets": 0, "spread": 0.6, "speed": 1.4, "radius": 5.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"colossus": {"rate": 0.90, "damage": 1.45, "pellets": 0, "spread": 0.8, "speed": 1.15, "radius": 7.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"seraphim": {"rate": 0.62, "damage": 1.45, "pellets": 0, "spread": 0.0, "speed": 2.0, "radius": 9.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0, "pierce": 4},
	"venom": {"rate": 0.55, "damage": 2.75, "pellets": 0, "spread": 0.4, "speed": 1.5, "radius": 6.5, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
	"flasker": {"rate": 0.60, "damage": 1.90, "pellets": 0, "spread": 0.6, "speed": 1.3, "radius": 8.0, "life": 0.0, "accel": 0.0, "max_speed": 0.0},
}

## The text shown on the selection screen.
const TRAITS := {
	"orion": ["집중", "3초 동안 맞지 않으면 공격력 +30%, 최대 체력 +30%, 이동 속도 +15% (맞을 때까지)"],
	"flare": ["불씨", "불꽃이 닿으면 2.5초 불붙임, 불타는 적을 맞히면 화상 시간 +0.3초 (최대 8초)"],
	"splitter": ["분열", "두 발씩 연발하며, 네 번째 공격은 4발씩 두 번 연발"],
	"titan": ["장갑", "충돌 피해 60% 감소, 들이받으면 공격력 6배 피해 (닿을 때 한 번), 맞으면 2초간 이동 속도 +30%"],
	"swift": ["질주", "처치 시 스테미나 +4, 냉기 위 적에게 피해 +30% (얼어붙은 적은 2배)"],
	"piercer": ["관통 가속", "탄이 적을 하나 뚫을 때마다 그 탄의 피해 +12%, 처치 시 추적 소환수 생성"],
	"swarm": ["벌집", "처치할 때마다 6초 동안 작은 드론 합류 (최대 4대, 드론 피해의 50%)"],
	"lumen": ["과열", "광선이 최대 위력으로 1초 비추면 대상이 3초 동안 불탐"],
	"spectre": ["백도어", "해킹된 운석이 죽을 때 자기 공격을 한 번 더 남김 (가까운 적에게 아군탄 3발)"],
	"graviton": ["붕괴", "특이점이 끝날 때 붕괴 폭발 · 끌어당긴 적 하나마다 폭발 피해 +15%"],
	"phantom": ["잔상", "순간이동한 자리에 1.5초 잔상이 남아 적 탄을 끌어들이고 받아 내며, 사라질 때 터짐"],
	"oracle": ["예지 영역", "기체 반경 150 안의 적 탄은 50% 느려지고, 벗어나면 원래 속도"],
	"reaper": ["처형", "체력 10% 이하인 적을 즉시 처형하고 최대 체력 1% 회복 · 보스는 10%에서 그 체력 칸이 끝남"],
	"mirror": ["반사 장갑", "보호막으로 막은 탄은 3배 피해로 쏜 적에게 돌아감 · 대쉬 후 0.2초 안에 닿은 탄과 레이저는 받아쳐 돌려보냄"],
	"nova_core": ["정지 과충전", "가만히 있으면 공격·차징 속도가 점차 빨라짐 (최대 +45%) · 풀 차징 레이저는 적 탄환 격추"],
	"valkyrie": ["철벽 방어 & 표식 도끼", "방어막 보유 시 받는 피해 -30% · 적 표식 도끼(최대 4, 주변 적 광역 타격) 및 본인 회전 도끼(최대 8)"],
	"eclipse": ["빛·어둠 교차 공명", "어둠→빛 표식 타격 시 강화 유턴 복귀 / 빛→어둠 표식 타격 시 3연쇄 곡선 어둠탄 생성"],
	"bastion": ["요새 건설", "시작 포탑 1대 + 60초마다 +1(최대 8) · 우클릭 건설 모드(솔로 30% 슬로우 · 포탑 위 우클 철거 반환) · 휠로 강화 궁↔궁 포탑 전환"],
	"virus": ["전염성 악성코드", "스택당 취약 +7%·감속 +7%·지속 피해(보스 적용) · 처치 시 반경 260 내 적 3명에게 전염"],
	"chronos": ["시간의 잔영", "3초 전 궤적을 따라오는 과거 분신이 함께 사격 · 우클릭으로 분신과 위치 교대 + 양쪽 빙결 폭발"],
	"colossus": ["거인의 체격 & 광폭화", "최대 체력 비례 피해·치명타 증가 · 정지 시 지속 회복 · 체력 30% 이하 광폭화(공속+50%·이속+30%) · 피격으로만 궁 충전"],
	"seraphim": ["자비의 곡사 & 추가 생명력", "본인 최대 체력 100%·팀원 50% 추가 생명력 · 빔 적중 시 가까운 팀원에게 치유 곡사탄 발사"],
	"venom": ["전염 표식", "2단계 굴절 폭발에 휘말린 적에게 5초 표식 · 표식 적은 주변 185px 적에게 독 자동 전이"],
	"flasker": ["중첩 맹독 장판", "겹친 유리병 장판마다 0.5초 공격 피해 중첩(2배·3배) + 비중첩 독 · 우클릭으로 일반 장판 일제 기폭"],
}
const WEAPON_TEXT := {
	"orion": "쌍열 기본탄", "flare": "화염 방사 (근거리 부채꼴, 적을 꿰뚫고 불붙임)", "splitter": "넓은 산개탄", "titan": "산탄 (5발, 사거리 무제한, 가까울수록 강함: 발당 10 -> 5)",
	"swift": "연사 (두 배 빠르고 가벼운 탄)", "piercer": "가속 창 (점점 빨라지고 벽에 한 번 튕김)",
	"swarm": "약한 주포 + 드론 3대 (최대 7대)",
	"lumen": "지속 광선 (사거리 420, 같은 대상을 비추면 1.5초에 걸쳐 피해 +150%)",
	"mirror": "튕기는 원반 (조준한 적 → 가장 가까운 적 → 벽, 공격 속도만큼 빨라짐)",
	"oracle": "적이 갈 곳을 노리는 빠른 별탄",
	"spectre": "유도 해킹 유탄 (사거리 400, 멀리 갈수록 느려짐, 닿거나 멈추면 폭발: 맞은 적 100% + 반경 70에 50%) · 1타 바이러스 (이동·공격·탄속 30% 느려짐, 영구), 2타 해킹 (동시 5마리, 보스 제외)",
	"graviton": "느리고 무거운 중력탄 (2.5초에 한 발, 맞은 적 300%) → 1.5초 특이점 (반경 110, 0.25초마다 40%, 운석을 끌어당김, 닿는 특이점과 합쳐짐)",
	"phantom": "단검 4연투 (사거리 300, 적 사이를 3번 튕김, 튕길 때 75%) · 0.5초 쉬고 다시 · 대쉬는 지나간 자리를 베는 순간이동 (250%)",
	"reaper": "떨어진 자리에 남는 낫 (던질 때·떨어질 때·돌아올 때 즉시 30%, 3초 출혈) · 우클릭으로 회수",
	"nova_core": "차징 관통 플라즈마 레이저 (차징량에 비례해 굵기·판정·피해 증가, 100% 시 적 탄 격추)",
	"valkyrie": "근중거리 180도 도끼 베기 + 회전 도끼 · 우클릭(꾹 눌러 연사)으로 가까운 적 자동 조준 도끼 투척",
	"eclipse": "우클릭 빛/어둠 전환 · 빛: 단일 초고속 화염 레이저+잔상 / 어둠: 다수·집중 S곡선 광역 관통탄",
	"bastion": "저화력 주포 + 일반 포탑 5종(사격·빙결·장판·연쇄·회복, 최대 8) + 영구 궁 포탑 3종(인페르노·EMP·벙커, 최대 4)",
	"virus": "고속 데이터 펄스(악성코드 최대 5중첩) · 우클릭 [강제 실행]으로 화면 전체 스택 일제 폭파",
	"chronos": "크로노 빙결탄 + 3초 전 과거 분신 동시 사격 · 우클릭 [시간 도약]으로 분신과 위치 교대",
	"colossus": "중량 거신포 (최대 체력 비례 피해·치명타 증가 · 우클릭 없음 · 피격 300당 궁극기 100%)",
	"seraphim": "관통 제한 없는 성광 빔 (적마다 20%씩 약해짐 · 체력 재생 비례 피해 · 팀원 적중 시 치유/추가 생명력 · 적 적중 시 팀원 곡사 치유)",
	"venom": "2단계 굴절 독침 (사거리 끝 폭발 후 최인접 적 자동 굴절 추격·폭발 · 5초 독 전이 표식)",
	"flasker": "맹독 유리병 투척 (겹치면 공격 피해 2배 중첩 장판 생성 · 우클릭 일반 장판 일제 기폭)",
}

static func weapon(ship_id: String) -> Dictionary:
	return WEAPONS.get(ship_id, WEAPONS.orion)

## Cards a ship is never offered (2026-10-23: they do nothing for it); the codex lists them under 사용 불가능 for that ship.
## The ship's kit traits (ShipModules.kit: the KIT table of scripts/ships/<id>.gd; P3-01). Works for any object with a ship_id
## (CardValue's probe copies have no module).
static func traits(s: Object) -> Dictionary:
	var id: Variant = s.get("ship_id")
	return ShipModules.kit(id if id is String else "")

## Cards a ship is never offered by effect or by id (KIT excluded_effects / excluded_ids: 플레어, 타이탄, 피어서).
static func excluded(ship_id: String, card: Dictionary) -> bool:
	var kit: Dictionary = ShipModules.kit(ship_id)
	if String(card.get("effect", "")) in kit.get("excluded_effects", []): return true
	return String(card.get("id", "")) in kit.get("excluded_ids", [])

## Moves an accelerating shot's speed on (the piercer's lance).
static func accelerate(bullet: Dictionary, dt: float) -> void:
	var accel := float(bullet.get("accel", 0.0))
	if accel <= 0.0: return
	var speed: float = Vector2(bullet.velocity).length()
	var faster := minf(float(bullet.get("max_speed", 900.0)), speed + accel * dt)
	if speed > 0.001: bullet.velocity = Vector2(bullet.velocity) / speed * faster

## The attack factor from the ship's trait at this moment (오리온's 집중).
static func focused(s: RefCounted) -> bool:
	var wait: float = 2.0 if float(s.meta_trait("mech_focus_fast")) > 0.0 else 3.0
	return bool(traits(s).get("focus", false)) and float(s.elapsed) - float(s.last_hit_at) >= wait

static func attack_factor(s: RefCounted) -> float:
	# 완벽주의자 makes the focus +50% in all (not +30% and +50% on top).
	var factor := (StartUpgrades.value(s, "su_orion_perfect", "focus_attack", 1.3) + float(s.meta_trait("mech_focus_atk"))) if focused(s) else 1.0
	if StartUpgrades.active(s, "su_swift_combo"): factor *= StartUpgrades.value(s, "su_swift_combo", "damage_factor", 0.9)
	return factor

## The fire-rate factor of the trait and the starting upgrade (완벽주의자 in focus, 광속 콤보 by the combo).
static func rate_factor(s: RefCounted) -> float:
	var factor := 1.0
	if focused(s): factor *= StartUpgrades.value(s, "su_orion_perfect", "focus_rate", 1.0)
	if StartUpgrades.active(s, "su_swift_combo"):
		var up: Dictionary = StartUpgrades.find("su_swift_combo")
		var steps := mini(int(up.combo_max), int(s.combo) / int(up.combo_step))
		factor *= 1.0 + float(up.combo_rate) * float(steps)
	if bool(traits(s).get("storm", false)) and float(s.ult_storm) > 0.0: factor *= 1.3
	return factor

## 완벽주의자: the first hit taken in focus is halved (the hit then ends the focus as usual).
static func focus_guard(s: RefCounted, amount: float) -> float:
	if focused(s): return amount * StartUpgrades.value(s, "su_orion_perfect", "focus_guard", 1.0)
	return amount

static func speed_factor(s: RefCounted) -> float:
	var factor := 1.0
	if float(s.ult_fortress) > 0.0: factor = 1.3 # 철벽 요새: +30% speed to ram with (2026-10-23)
	elif focused(s): factor = 1.15
	if StartUpgrades.active(s, "su_swift_cruise"):
		var up: Dictionary = StartUpgrades.find("su_swift_cruise")
		factor = 1.0 + float(up.ramp_speed) * clampf(float(s.cruise_time) / float(up.ramp_time), 0.0, 1.0)
	elif float(traits(s).get("hurt_rush", 0.0)) > 0.0 and float(s.trait_speed_until) > float(s.elapsed): factor = float(traits(s).hurt_rush)
	if bool(traits(s).get("storm", false)) and float(s.ult_storm) > 0.0: factor *= 1.3
	return factor

## Each tick: 오리온's 집중 adds 30% maximum health while it holds (regeneration fills it) and takes it back when hit.
static func step(s: RefCounted) -> void:
	var want := 0.0
	if focused(s): want = (float(s.max_hp) - float(s.focus_hp_bonus)) * 0.3
	var change := want - float(s.focus_hp_bonus)
	if absf(change) < 0.001: return
	s.max_hp = float(s.max_hp) + change
	s.focus_hp_bonus = want
	s.hp = minf(float(s.hp), float(s.max_hp)) # the room only, no heal (a free 30% heal after every quiet spell would be farmed)

## A shotgun pellet's damage by how far it has flown (타이탄): full up to falloff[0] px, then down to falloff[2] of it at falloff[1].
static func range_factor(bullet: Dictionary) -> float:
	var falloff: Array = bullet.get("falloff", [])
	if falloff.is_empty(): return 1.0
	var travelled := float(bullet.get("travel", 0.0))
	var u := clampf((travelled - float(falloff[0])) / maxf(1.0, float(falloff[1]) - float(falloff[0])), 0.0, 1.0)
	return lerpf(1.0, float(falloff[2]), u)

static func contact_taken_factor(s: RefCounted) -> float:
	return StartUpgrades.value(s, "su_titan_heavy", "contact_taken", 0.4) if bool(traits(s).get("heavy_hull", false)) else 1.0

static func ram_damage(s: RefCounted) -> float:
	if not bool(traits(s).get("heavy_hull", false)): return 25.0
	# 초중 장갑: x2 while the shield holds at least 1.
	var bonus: float = StartUpgrades.value(s, "su_titan_heavy", "ram_bonus", 1.0) if float(s.shield) >= 1.0 else 1.0
	return s.attack_damage() * 6.0 * bonus * (1.0 + float(s.meta_trait("mech_ram_dmg")))

static func on_hurt(s: RefCounted) -> void:
	s.last_hit_at = s.elapsed
	var rush_time := float(traits(s).get("hurt_rush_time", 0.0)) # 타이탄: faster for a moment after a hit
	if rush_time > 0.0: s.trait_speed_until = s.elapsed + rush_time

static func on_kill(s: RefCounted, enemy: Dictionary) -> void:
	var kill_dash := float(traits(s).get("kill_stamina", 0.0)) # 스위프트: a kill refills dash
	if kill_dash > 0.0 and not bool(enemy.get("hatchling", false)):
		s.stamina = minf(s.max_stamina(), s.stamina + kill_dash + StartUpgrades.value(s, "su_swift_cruise", "kill_stamina", 0.0))
	# 전투 충전: a kill while the shield holds refills 5 (never past the maximum, not while broken).
	if StartUpgrades.active(s, "su_titan_charge") and float(s.shield) >= 1.0 and float(s.shield_lock) <= 0.0:
		s.shield = minf(s.stat("shield"), float(s.shield) + StartUpgrades.value(s, "su_titan_charge", "kill_shield", 0.0))
	# 연쇄 발화: a burning enemy that dies bursts; enemies it kills burst again (each death is its own call).
	if StartUpgrades.active(s, "su_flare_chain") and float(enemy.get("burn_time", 0.0)) > 0.0: _chain_blast(s, enemy)

static func _chain_blast(s: RefCounted, dead: Dictionary) -> void:
	var up: Dictionary = StartUpgrades.find("su_flare_chain")
	var radius: float = float(up.chain_radius)
	s.Effects.visual(s, "chain_blast", dead.pos, radius)
	for enemy: Dictionary in s.enemies:
		if enemy.hp <= 0 or int(enemy.id) == int(dead.id): continue
		if Vector2(enemy.pos).distance_to(dead.pos) > radius + float(enemy.radius): continue
		var boss: bool = int(enemy.kind) in [13, 14]
		var amount: float = s.attack_damage() * float(up.chain_boss_attack) if boss else float(enemy.max_hp) * float(up.chain_share)
		s.Effects.hit(s, "chain", enemy, amount, false, true, "blast")
		enemy.burn_time = maxf(float(enemy.get("burn_time", 0.0)), float(up.chain_burn))
		enemy.burn = maxf(float(enemy.get("burn", 0.0)), s.attack_damage() * 0.25)

## A hit by one of the ship's own shots: the flare's ember and the piercer's growing lance.
static func on_bullet_hit(s: RefCounted, bullet: Dictionary, enemy: Dictionary) -> void:
	# 집중 교란: 주포의 세 번째 명중마다 맞은 지점 반경 75의 운석은
	# 이동/충돌은 유지하고 공격만 1초 봉쇄한다.
	if StartUpgrades.active(s, "su_orion_twin") and bool(bullet.get("disrupt", false)):
		var up: Dictionary = StartUpgrades.find("su_orion_twin")
		for target: Dictionary in s.enemies:
			if target.hp <= 0 or Vector2(target.pos).distance_to(enemy.pos) > float(up.disrupt_radius): continue
			var duration := 0.5 if int(target.kind) in [13, 14] or bool(target.get("boss", false)) else float(up.disrupt_time)
			target.seal_until = maxf(float(target.get("seal_until", 0.0)), float(s.elapsed) + duration)
			target.seal_length = maxf(float(target.get("seal_length", 0.0)), duration)
			_interrupt_attacks(s, target)
	# The ship's own gun on a hit: 플레어's flame sets it alight, 피어서's lance grows (ShipModule.gun_hit).
	if s.ship_module != null: s.ship_module.gun_hit(bullet, enemy)
	# 집중 연소: the same enemy burned again and again takes up to +80% (a gap or another target starts over).
	if StartUpgrades.active(s, "su_flare_focus"):
		var up: Dictionary = StartUpgrades.find("su_flare_focus")
		if float(s.elapsed) - float(enemy.get("flare_focus_at", -9.0)) > float(up.focus_window): enemy.flare_focus = 0
		enemy.flare_focus_at = s.elapsed
		var bonus: float = minf(float(up.focus_max), float(up.focus_step) * float(enemy.get("flare_focus", 0)))
		enemy.flare_focus = int(enemy.get("flare_focus", 0)) + 1
		if bonus > 0.0: s.Effects.hit(s, "main", enemy, float(bullet.damage) * bonus, false, true, "burn")

static func _interrupt_attacks(s: RefCounted, target: Dictionary) -> void:
	# Movement remains available, but every active attack state stops immediately (a boss drops its move too: a zeroed warning
	# alone made BossFlow fire a telegraphed move at once, and a move under way played on).
	if int(target.kind) in s.BossFlow.KINDS and int(target.get("move", 0)) != 0: s.BossFlow._cancel_move(s, target)
	target.warning = 0.0; target.dash = 0.0; target.laser = 0.0
	target.attack = maxf(float(target.get("attack", 0.0)), 0.3)
	for key: String in ["pattern", "pattern_step", "move_id", "charge", "beam"]: target.erase(key)
	var uid := int(target.id)
	for collection_name: String in ["pending_boss_volleys", "boss_hazards", "boss_marks", "boss_zones", "boss_fields", "boss_teleports", "boss_clones", "boss_slashes"]:
		var collection: Array = s.get(collection_name)
		for item: Dictionary in collection.duplicate():
			if int(item.get("owner", item.get("boss_id", -999999))) == uid: collection.erase(item)

## How much more the ship's next hit on `enemy` would do from ice (Freeze, 2026-12-11): frozen x2, and 스위프트's hits on a chilled
## enemy (cold zone, 냉기 궤적) x1.3. Reading it counts no hit; Effects.impact applies the rule itself.
const FROZEN_BONUS := 1.3 # the chill share (Freeze.CHILL_DAMAGE)
static func frozen_factor(s: RefCounted, enemy: Dictionary) -> float:
	if s.Freeze.frozen(enemy): return s.Freeze.FROZEN_DAMAGE
	return s.Freeze.chill_factor(s, enemy)

## 피어서's growth per enemy passed (+15% since 2026-10-23, was +12%).
const PIERCE_GROWTH := 1.15

## Extra shots this volley (스플리터's every fifth; 삼중 분열 makes every volley one more and drops the fifth's bonus).
static func extra_shots(s: RefCounted) -> int:
	return int(s.ship_module.extra_shots()) if s.ship_module != null else 0 # 스플리터's 분열 (scripts/ships/splitter.gd)

## 녹뢰 광선: every fifth attack (volley, not bullet) a green beam through every enemy on the aim line. It is a sure critical whose
## final damage is 250% of the shot with the base critical multiplier; critical-damage cards raise it further (the base multiplier is
## divided out once, never counted twice).
static func splitter_beam(s: RefCounted, shot_damage: float) -> void:
	if not StartUpgrades.active(s, "su_splitter_beam"): return
	var up: Dictionary = StartUpgrades.find("su_splitter_beam")
	if int(s.volleys) % int(up.beam_every) != 0: return
	var amount: float = beam_damage(s, shot_damage)
	var from: Vector2 = s.player
	var direction: Vector2 = Vector2(s.aim).normalized() if Vector2(s.aim).length_squared() > 0.0 else Vector2.UP
	var reach := 2200.0
	for enemy: Dictionary in s.enemies + s.boss_cores:
		if enemy.hp <= 0: continue
		var offset: Vector2 = Vector2(enemy.pos) - from
		var along: float = offset.dot(direction)
		if along <= 0.0 or absf(offset.cross(direction)) >= float(enemy.radius) + 10.0: continue
		s.Effects.hit(s, "main", enemy, amount, true, true, "crit")
	s.beams.append({"from": from, "to": from + direction * reach, "life": 0.22, "max": 0.22, "colour": Color(0.35, 1.0, 0.45)})
	# The echo (2026-10-24): the line glows on for ECHO_TIME s and hurts what crosses it every ECHO_TICK s.
	s.beam_echoes.append({"from": from, "to": from + direction * reach, "life": ECHO_TIME, "tick": 0.0, "damage": amount * ECHO_SHARE})

const ECHO_TIME := 1.0
const ECHO_TICK := 0.2
const ECHO_SHARE := 0.12 # of the beam per tick: five ticks make 60%

## Whether this volley is 녹뢰 광선's (it then fires the beam instead of its shots).
static func beam_volley(s: RefCounted) -> bool:
	return StartUpgrades.active(s, "su_splitter_beam") and int(s.volleys) % int(StartUpgrades.find("su_splitter_beam").beam_every) == 0

static func step_echoes(s: RefCounted, dt: float) -> void:
	for echo: Dictionary in s.beam_echoes.duplicate():
		echo.life = float(echo.life) - dt
		if float(echo.life) <= 0.0:
			s.beam_echoes.erase(echo)
			continue
		echo.tick = float(echo.tick) - dt
		if float(echo.tick) > 0.0: continue
		echo.tick = ECHO_TICK
		var direction: Vector2 = Vector2(echo.from).direction_to(echo.to)
		for enemy: Dictionary in s.enemies:
			if enemy.hp <= 0: continue
			var offset: Vector2 = Vector2(enemy.pos) - Vector2(echo.from)
			if offset.dot(direction) <= 0.0 or absf(offset.cross(direction)) >= float(enemy.radius) + 8.0: continue
			s.Effects.hit(s, "main", enemy, float(echo.damage), true, true, "shock")

static func beam_damage(s: RefCounted, shot_damage: float) -> float:
	var up: Dictionary = StartUpgrades.find("su_splitter_beam")
	const BASE_CRIT := 2.0
	return shot_damage * (float(up.beam_final) / BASE_CRIT) * (BASE_CRIT + 0.01 * s.stat("crit_dmg"))
