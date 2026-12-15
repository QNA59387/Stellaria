extends RefCounted
## One run only. Arcade rules; boss foundation is separate from ordinary kinds.
signal cards_requested
signal finished
signal revive_offered
signal feedback(kind: String, at: Vector2)
signal event(kind: String)
signal effect(kind: String, at: Vector2, to: Vector2, radius: float)
## The screen shakes (strength in pixels, duration in seconds); the world applies it.
signal shake(strength: float, duration: float)
## One hit on an enemy (damage indicators): where, how much, its kind ("", crit, burn, shock, blast, seeker, execute, block), the enemy id, killing blow.
signal damaged(at: Vector2, amount: float, tag: String, id: int, lethal: bool)
## The ship took a hit (2026-10-29, user): the world shows the number above it -- blue on the shield, red on health.
signal player_hurt(at: Vector2, amount: float, on_shield: bool, absorbed: float)

const BASIC_KINDS := [0, 1, 2, 3]
## 11 (가속) was deleted on 2026-10-21 (user request); its data entry stays only so ids keep their places.
const IMPLEMENTED_KINDS := [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26]
const SpecialEnemies = preload("res://scripts/combat/special_enemies.gd")
const BossFlow = preload("res://scripts/combat/boss_flow.gd")
const Glitch = preload("res://scripts/core/glitch.gd")
const Hack = preload("res://scripts/combat/hack.gd")
const Difficulty = preload("res://scripts/core/difficulty.gd")
const BossSpecial = preload("res://scripts/combat/boss_special.gd")
const BossFx = preload("res://scripts/combat/boss_fx.gd")
const BossMoves = preload("res://scripts/combat/boss_moves.gd")
const BossFinale = preload("res://scripts/combat/boss_finale.gd")
const EnemyCombat = preload("res://scripts/combat/enemy_combat.gd")
const CardRules = preload("res://scripts/core/card_rules.gd")
const Effects = preload("res://scripts/combat/card_effects.gd")
const Synergy = preload("res://scripts/combat/synergy.gd")
const CardLines = preload("res://scripts/core/card_lines.gd")
const Ships = preload("res://scripts/core/ships.gd")
const Ultimates = preload("res://scripts/core/ultimates.gd")
const StartUpgrades = preload("res://scripts/core/start_upgrades.gd")
const ShipKits = preload("res://scripts/core/ship_kits.gd")
const Progression = preload("res://scripts/core/progression_flow.gd")
const Freeze = preload("res://scripts/combat/freeze.gd")
const Parry = preload("res://scripts/combat/parry.gd")
const ScoreRules = preload("res://scripts/core/score_rules.gd")
const SwiftKit = preload("res://scripts/ships/swift.gd")
const ShipModules = preload("res://scripts/ships/modules.gd")
const Rifts = preload("res://scripts/combat/rifts.gd")
const Sabotage = preload("res://scripts/mp/sabotage.gd")
const CoopRules = preload("res://scripts/mp/coop_rules.gd")
const VersusRules = preload("res://scripts/mp/versus_rules.gd")
const PilotState = preload("res://scripts/mp/pilot_state.gd")
const TIER_WEIGHTS := [470.0, 250.0, 150.0, 94.0, 30.0, 5.0, 1.0]
const CONTACT_DAMAGE := {0: 14.0, 1: 8.0, 2: 24.0, 3: 17.0, 6: 14.0, 7: 15.0, 8: 18.0, 13: 30.0, 14: 38.0, 24: 30.0}
## Every experience orb gives 30 % less than it used to (user request 2026-10-18).
const XP_SCALE := 0.7
const BOUNDS := Rect2(18, 22, 1244, 674)
## The playing field in world units. Normally the screen (1280 x 720); the final boss's evolved form
## widens it 1.5x round the same centre and the view zooms out to show it (user request 2026-10-21).
const SCREEN := Rect2(0, 0, 1280, 720)
const WIDE_FIELD := Rect2(-480, -270, 2240, 1260) # 1.75x (user request 2026-10-22: bigger; was 1.5x)
const SPECIAL_CHEST_CHANCE := 0.01
const INFECTED_CHANCE := 0.03
## Each 절단자 that has arrived adds this to the infected chance (user 2026-10-29: 3% + 0.1% per cutter).
const INFECTED_CHANCE_PER_CUTTER := 0.001
const INFECTED_PITY := 100
const INFECTED_CAP := 3
const INFECTED_HEALTH := 10.0
const INFECTED_DAMAGE := 2.0
const INFECTED_SPEED := 1.05 # 1.3 until 2026-12-11 (user: infected meteors were far too fast on every difficulty)
const INFECTED_SIZE := 1.15
const INFECTED_SPAWN_GRACE := 5.0
## Only skill-bearing, non-boss meteors can be infected. Basic bodies, treasure
## and the post-boss cutter are deliberately absent.
const INFECTED_KINDS := [4, 5, 6, 7, 8, 9, 10, 15, 16, 17, 18, 19, 20, 21, 22, 23, 25]
# User request 2026-10-24: special rewards once again allow three picks per chest.
const SPECIAL_PICKS := 3
# Source config.DEATH_DURATION and the 0.28 slow-motion factor of Game.update.
const DEATH_DURATION := 2.6
const DEATH_TIME_SCALE := 0.28
var rng := RandomNumberGenerator.new()
var player := Vector2(640, 380)
var velocity := Vector2.ZERO
var destination := Vector2.INF
var aim := Vector2.UP
var hp := 100.0
var max_hp := 100.0
var shield := 25.0
var shield_lock := 0.0
## One forgiving hull hitbox is used with or without shield. The bubble is visual only.
const HULL_HIT := 8.5
const HULL_DRAW := 1.18 * 1.3
var ship_scale := 1.0
var shield_hit := 0.0
var shield_hit_pos := Vector2.ZERO
## Stamina (user request 2026-10-15, revised): 60 in three cells of 20, so at most three dashes. Q dashes for one
## cell, with no cooldown; it refills 5 per second while moving and 12.5 per second while standing still.
## The base shot. The source's 10 is kept as a test override (card maths is checked against it); the game
## runs at 7 (user request 2026-10-15).
static var default_base_damage := 10.5 # 7 -> 10.5 (x1.5): the dopamine pass, every ship deals more, health unchanged (user 2026-10-23)
var base_damage := default_base_damage
const STAMINA_MAX := 60.0
const CELL := 20.0
const DASH_COST := 20.0
const DASH_TIME := 0.15
const DASH_SPEED := 1000.0
var stamina := STAMINA_MAX
var player_knock := Vector2.ZERO
var xp_pops := 0
var logic_usec := 0 # microseconds the simulation took since the world last read it (run.gd adds, world.gd resets) # gems picked up, counted for the pop effect
## Where bouncing shots turn; empty = the field. The tutorial's practice box sets its own walls (2026-10-24).
var bounce_box := Rect2() # the bounce from a collision (2026-10-24)
var dash_time := 0.0
var dashes := 0 # every dash so far (the tutorial counts them: a blink has no dash_time)
var dash_serial := 0 # numbers each dash, so a ram can tell which dash it belongs to (enemy keys ram_dash / ram_hits)
## A dash passes through bodies and rams them on every tick of overlap: 3 rams through a 소형/중형, 5 through a 대형, 7 through the mid
## boss. RAM_DASH_HITS caps the rams per enemy per dash (docs/ai/SHIP_PERKS_OLD4_SPEC_20261212.md, 돌격 장갑 prerequisite).
## RAM_CAP_EVERY_SHIP: the cap for every ship's plain ram (a base-game change waiting on the user, 2026-12-12); while it is false only
## 돌격 장갑's extra hit keeps to the cap.
const RAM_DASH_HITS := 3
const RAM_CAP_EVERY_SHIP := false
var ult_charge := 0.0 # 0..Ultimates.MAX
var ult_uses := 0
var ult_guard := 0.0 # (재정비, before 2026-10-22: seconds of halved damage taken)
## 오리온 역행 (2026-10-22): the last 5 s of the ship (Ultimates.snapshot every 0.05 s); while `ult_rewind` > 0 it flies back
## along `rewind_path` (now -> 5 s ago) and takes no control.
var rewind_log: Array = []
## The perk gauge (user request 2026-10-22, Overwatch-like; replaces the perks at levels 10/20/30): it fills from flying time, kills and
## damage to bosses (with a bonus for beating one); each time it reaches PERK_COSTS[perk_tier] a perk pair opens, three in a run.
## Tuned so a run has perk 1 just before the mid boss (2 min), perk 2 right after beating it and perk 3 as the final boss falls.
const PERK_COSTS := [100.0, 150.0, 220.0]
const PERK_PASSIVE := 0.7
const PERK_KILL := 0.05
const PERK_BOSS_SHARE := 40.0
const PERK_BOSS_DEFEAT := {13: 50.0, 14: 80.0}
var perk_gauge := 0.0
var perks_enabled := true
## The final boss's closing field after phase 3's time limit: {pos, radius}, empty until then (BossFlow._phase_three_clock).
var storm: Dictionary = {}
## 절대 균열's afterimages: {pos, radius, life, kind} (Ultimates.on_kill).
var void_echoes: Array[Dictionary] = []
## The dash gimmicks (BossMoves #24, #25): sweeping waves and closing rings.
var boss_waves: Array[Dictionary] = []
var boss_rings: Array[Dictionary] = []
var perk_tier := 0
var rewind_clock := 0.0
var rewind_path: Array = []
var ult_rewind := 0.0
var ult_fire := 0.0 # 플레어: seconds in which a burning enemy spreads its fire when it dies
var ult_storm := 0.0 # 스플리터: seconds of lightning left
var ult_storm_tick := 0.0
var ult_fortress := 0.0 # 타이탄: seconds nothing can hurt the ship
var ult_absorbed := 0.0 # ... and the damage it held off
var ult_freeze := 0.0 # 스위프트: seconds in which enemy shots stand still and every enemy is frozen (Freeze: three hits break it)
var ult_freeze_cast := 0 # which 절대영도 an enemy's ice belongs to (Freeze.held catches each enemy once a cast)
var ult_zone: Dictionary = {} # 피어서: the field cutting maximum health ({pos, radius, life, tick})
var overhealth := 0.0 # Seraphim & support overhealth shield absorbed before HP
var ult_started_at := -100.0 # Grace clock for Space mid-ultimate cancel
var last_boss_kind := -1 # the boss that fell last (the felled banner reads it)
var last_attacker_id := 0 # enemy id that caused the current hurt() call (Mirror 5th reflection)
var target_id := 0 # the enemy the ship is shooting at (the one nearest the mouse); the world outlines it
var ship_id := "" # the chosen ship once apply_ship has run (empty: no ship, plain stats)
var ship_applied := false
## The run's difficulty (Difficulty.IDS); its numbers scale spawns, health, damage, speed and attacks (2026-12-11 user).
var difficulty_id := "normal"
## "" for a single-player run, "versus" for one field of a 대결 match (scripts/mp/versus_match.gd).
var match_mode := ""
## 대결: sabotage effects on this ship ({id, until, from}; Sabotage), the sabotage cards this player has taken and not yet
## delivered (the match reads and clears it), and a per-player number that varies which sabotage card is offered.
var sabotage: Array = []
var sabotage_sent: Array[String] = []
var sabotage_salt := 0
## 협동: pilots in this field (1 = the single-player game; >1 = multi-pilot field, P12-01).
const COOP_REVIVE_RADIUS := 75.0
const COOP_REVIVE_TIME := 2.5
const COOP_REVIVE_HP_RATIO := 0.5
const COOP_REVIVE_INVULN := 1.0
var coop_pilots := 1
var pilots: Array = []
var coop_tally: Array = []
var coop_draft: Dictionary = {}
var coop_special_ballots: Array = []
var active_pilot_id := 0
var pilot0_downed := false
var coop_human_pauses: Dictionary = {}
## The ship's own fire-rate, attack and move-speed offsets (Ships.mods), kept apart from the card stats so every ship's cards start
## at 100% and a +10% card is +10% on every ship (2026-12-11 user: 피어서 showed 공속 68% / 공격력 132% with no card, so a rate card
## was worth more to it). They multiply the card totals: rate_scale(), speed_scale(), attack_damage().
var ship_rate := 0.0
var ship_damage := 0.0
var ship_speed := 0.0
var ship_velocity := 0.0
var perk_draw := false # the level 10/20/30 choice between two perks is open
var perks := {} # id -> true for the perks picked
var special_pending := 0 # boss special draws waiting for the current draw to finish
var special_delay := 0.0 # seconds before a waiting boss draw may open (the boss death plays first)
var seekers: Array[Dictionary] = []
var parry_cd := 0.0
var parry_time := 0.0
var last_word_used := false
var last_word_ready_at := 0.0
const LAST_WORD_RECHARGE := 120.0 # 90 -> 120 s (user 2026-10-23)
var parry_landed := false
var parry_power_until := -1.0 # 패링 that returned a shot: attack +30% until then
var parry_serial := 0 # counts parries, so a laser is sent back once per parry (Parry.laser)
var parry_returns := 0 # shots the open parry has sent back (Parry.MAX_RETURNS)
var fallen := {} # enemy id -> where it died, for shots sent back to a shooter that is gone (Parry)
var cold_trail: Array = [] # 냉기 궤적 points {pos, life} (SwiftKit)
var cold_trail_box := Rect2()
var ice_stasis := 0.0 # 순간 동결: seconds left inside the ice (SwiftKit)
## The new ships' own rules (scripts/ships/<id>.gd, ShipModule), made in apply_ship; null for the original six.
var ship_module: RefCounted = null
var ice_revive_ready_at := 0.0
var beams: Array[Dictionary] = [] # laser flashes (drawing only)
var falling_stars: Array[Dictionary] = [] # 유성우 / 별의 종언 stars on their way down (Effects.step_falling_stars)
var beam_echoes: Array[Dictionary] = [] # 녹뢰 광선's lingering lines (ShipKits.step_echoes)
var frost_cd := 0.0 # seconds until the next 빙결탄 zone may open
## The attribute the player leans on (HUD attribute window); it sets the level-up draw odds.
var attribute := "무속성"
var dash_dir := Vector2.ZERO
var dash_trail: Array = []
## The pause panel's damage record (user request 2026-10-21): health taken from enemies per source key (card effect or stat
## key, "main" for the gun, "drone" / "orbit" / "seeker" for summons, "ult" for ultimates); `dmg_source` is the key of the
## hit being dealt now (CardEffects.hit sets it). scripts/ui/damage_book.gd names and groups the keys.
var damage_book: Dictionary = {}
var dmg_source := "main"
## How long the dash's streak and afterimages stay where they were left, fading (user request 2026-10-21: longer).
const DASH_TRAIL_LIFE := 0.5
var invincible := 0.0
var stats: Dictionary = {"shield": 25.0}
var enemies: Array[Dictionary] = []
var bullets: Array[Dictionary] = []
var gems: Array[Dictionary] = []
var gem_merges: Array[Dictionary] = []
var gem_merge_timer := 0.0
var cards: Array[Dictionary] = []
var chest_choices := false
var chest_tier := -1
var chest_selected := -1
var chest_reveal_timer := 0.0
var chests: Array[Dictionary] = []
var pool: Array[Dictionary] = []
var special_pool: Array[Dictionary] = []
var special_draw := false
var special_picks := 0
var card_rerolls := 0
var level_rerolls_left := 0
var wish_tokens := 0
var last_wish_reward: Dictionary = {}
var wish_reward_queue: Array[int] = []
var wish_reward_active := false
var combo_guards := 0
var owned: Dictionary = {}
## Line cards held per rarity ("line:<id>@<index>"), for CardLines.PER_TIER (2026-10-24); kept apart from `owned`.
var line_picks: Dictionary = {}
## Same-rarity misses for the staged barrel/delayed-fire families. Locked stages
## accrue misses as well, so their multiplier is ready when they unlock.
var featured_card_misses: Dictionary = {}
var discovered: Dictionary = {}
var elapsed := 0.0
var score := 0
var kills := 0
var level := 1
var xp := 0.0
var next_xp := 108
var combo := 0
var max_combo := 0
var combo_timer := 0.0
var over := false
var dying := false
var death_timer := 0.0
var death_pos := Vector2.ZERO
var paused := false
var spawn_timer := 0.0
var infected_misses := 0
var fire_timer := 0.0
## Seconds a waiting draw does NOT stop the game yet (the level-up moment plays while the fight goes on,
## user request 2026-10-21: only the card choice itself pauses).
var draw_hold := 0.0
var field := SCREEN
## A copy of the boss that just fell (it has left `enemies` already), for its death animation.
var last_dead_boss: Dictionary = {}
## Boss pattern #23's slashes and the cover that pattern #13 raises near the ship (2026-10-21).
var boss_slashes: Array[Dictionary] = []
var boss_cover: Array[Dictionary] = []
## "mouse" or "ship": what the target is chosen nearest to (App.target_mode).
var target_mode := "mouse"
## Manual fire (user request 2026-10-22): "auto" fires on its own at the chosen target; "manual" fires while the left button is held
## (the host passes `firing`), at the enemy the mouse points at. With `aim_assist` an enemy within ASSIST_REACH of the cursor counts as
## pointed at; without it only one whose drawn body is under the cursor, and otherwise the shots fly straight at the cursor.
var fire_mode := "auto"
## Ship traits' clocks (ShipKits): when the ship was last hit, the 타이탄's speed burst, the 스플리터's volley count.
var last_hit_at := -99.0
var trait_speed_until := 0.0
## Meta progression stat bonuses applied once at solo sortie start (P8-06..08).
var meta_mods: Dictionary = {}
var dash_atk_timer := 0.0
## Solo continue/revive prompt (gems 10 / 1 free ad revive per solo run; disabled in coop/versus/headless by default).
var allow_continue_prompt := false
var revive_prompt_open := false
var gem_revives_used := 0
var ad_revive_used := false
## The run's starting upgrade (StartUpgrades id, "" for none): picked before the sortie, this run only, never saved.
var start_upgrade := ""
var cruise_time := 0.0 # 가속 항행: seconds of unbroken flight
var cruise_idle := 0.0
var swift_attacks := 0 # 쌍열 가속탄: the attack count (odd = plain, even = two accelerating shots)
var storm_kills: Dictionary = {} # 폭풍 회수: enemies killed by this storm
var fortress_half := false # 비상 요새: the short fortress (its burst at half, no shield refill)
var flame_rings: Array[Dictionary] = [] # (unused since the flamethrower; kept empty)
## 플레어's flamethrower (2026-10-23): while it fires, every FLAME_TICK s each enemy inside the cone (60 degrees, or all round with
## 전방위 화염) takes the stream's damage for that time; the flame puffs are only its picture, a small pool that follows the stream.
var flame_on := false
var flame_tick := 0.0
var flame_puffs: Array[Dictionary] = []
var flame_spawn := 0.0
var flame_recycle := 0
const FLAME_TICK := 0.12
const FLAME_HALF_ANGLE := PI / 6.0 # a 60 degree cone
const FLAME_PUFF_LIFE := 0.62
var focus_hp_bonus := 0.0 # 오리온's 집중: the maximum health it adds right now (ShipKits.step)
var volleys := 0
var aim_assist := true
const ASSIST_REACH := 70.0
var assist_reach := ASSIST_REACH # the player's 감도 (App.assist_reach, 2026-10-29)
## 연속 사격: follow-up volleys still to fire, the time to the next one and its target.
var burst_left := 0
var burst_timer := 0.0
var burst_target := 0
var burst_count := -1
var burst_full_left := 0
## Tutorial hits are real and visible, but the hull cannot drop below one.
var tutorial_safe := false
## 집중 사격: the enemy hit last and how many hits in a row.
var focus_id := 0
var focus_stacks := 0
var uid := 0
var total_damage := 0.0
var orbs_collected := 0
var shots_fired := 0
var spawning := true
var meteors: Array = []
var treasure_next := 35.0
var chests_opened := 0
var luck_roulette := false
var fields: Array[Dictionary] = []
var trails: Array[Dictionary] = []
var hostile: Array[Dictionary] = []
var hack_shots: Array[Dictionary] = [] # 해킹 (2026-10-28): the purple hack shots in flight
var ally_shots: Array[Dictionary] = [] # shots of hacked meteors: they hit enemies, never the ship
var hack_amp_until := -1.0 # a hacked 증폭 amplified the ship until then (Hack.amplify)
var hack_amp_health := 0.0 # the max health it lent, taken back when it ends
var hack_charge := 0 # basic attacks counted toward the next hack shot
var glitch_owed := false # 글리치: a lowered glitch card was picked, so the next glitches rise (Glitch.picked)
var hack_flame_clock := 0.0
var infected_dash_echoes: Array[Dictionary] = []
var temporal_summons: Array[Dictionary] = []
# User rule (2026-10-12): hatchlings and summoned temporal meteors ("minions") lose
# max_hp/MINION_LIFETIME per second, do not use ordinary spawn slots and have no count limit.
const MINION_LIFETIME := 3.0 # was 10 s; summons must not pile up (user request 2026-10-23)
## Ceilings (user request 2026-10-23): ordinary meteors on the field (was 20) and, separately, summoned/hatched minions.
const ORDINARY_CAP := 10
const MINION_CAP := 10
## Half as many meteors give the same experience per minute: each ordinary meteor's orb is worth this much more (2026-10-23).
const ORDINARY_XP_BONUS := 1.5 # measured: cap 10 gave ~64% of the 200-480 s experience of cap 20
const SUMMON_HEALTH := 0.4
const SUMMON_SIZE := 0.7
var mine_zones: Array[Dictionary] = []
var waves: Array[Dictionary] = []
var prism_waves: Array[Dictionary] = []
var boss_hazards: Array[Dictionary] = []
## The final boss's corner sweeps (boss_flow.gd): {corner, stage warn/dash/void, from, to, t, void, points}.
var corner_sweeps: Array[Dictionary] = []
var pending_boss_volleys: Array[Dictionary] = []
var boss_cores: Array[Dictionary] = []
var boss_marks: Array[Dictionary] = []
var boss_summons: Array[Dictionary] = []
var boss_teleports: Array[Dictionary] = []
# Pattern hazards (BossMoves): scheduled shots, shaped one-hit zones, lingering fields, safe
# circles and clones.
var boss_shots: Array[Dictionary] = []
var boss_zones: Array[Dictionary] = []
var boss_fields: Array[Dictionary] = []
var boss_safe: Array[Dictionary] = []
var boss_clones: Array[Dictionary] = []
var boss_arena_radius := 730.0
var active_buffs: Dictionary = {}
var buff_pickups: Array[Dictionary] = []
var phase_charges := 0
var powers_collected := 0
var drone_timer := 0.0
var special_timer := 0.0
var freeze_timer := 0.0
var player_burn_ticks := 0
var player_burn_timer := 0.0
var encounter_stage := "ordinary"
var mid_boss_spawned := false
var final_boss_spawned := false
var mid_boss_started_at := -1.0
var final_boss_started_at := -1.0
var mid_boss_defeated_at := -1.0
var final_boss_defeated_at := -1.0
# Run time from which difficulty also grows 3% per second: set when the final boss falls.
# The source comparisons preset it to the source's fixed 300 s.
var surge_time := -1.0
var final_due := -1.0
var rush_next := INF
var rush_spawned := 0
var boss_intro := 0.0
var boss_wait_time := 0.0
var boss_waiting := 0 # a boss is due and waits for the meteors on the field (BossFlow.advance)
var boss_dying: Dictionary = {} # the staged boss death (BossFlow._step_dying)
# Boss presentation (BossFx, W2): time effect (scale for `boss_time_left` real seconds), white
# flash, and the charge darkening (seconds left and the 0..1 level that follows it).
var boss_time_scale := 1.0
var boss_time_left := 0.0
var boss_flash := 0.0
var boss_flash_total := 0.0
var boss_charge_left := 0.0
var boss_charge_level := 0.0
var pending_special_rewards: Array[Dictionary] = []
# 균열 and 구역 (MASTER_PLAN_V2 P6, scripts/combat/rifts.gd): the running rift ({} when none), when the next one starts (INF until
# the mid boss falls), every rift of the run with its result, the rewards waiting for the coin/chest systems (P8-04, P8-10),
# 유성우's falling rocks, and the zone cycle.
var rift: Dictionary = {}
var rift_next := INF
var rift_log: Array[Dictionary] = []
var rift_rewards: Array[Dictionary] = []
var rift_rocks: Array[Dictionary] = []
var zone_index := 0
var zone_next := Rifts.ZONE_TIME
var zone_changed_at := -100.0
# Run statistics for the result screen, badges and the saved record (source engine.py
# counters read by badges.run_metrics and main.save). Boss times are null until the kill.
var run_id := ""
var started_at := ""
var ended_at := ""
var won := false
var healed := 0.0
var damage_taken := 0.0
var shield_absorbed := 0.0
var hits_taken := 0
var phase_blocks := 0
var combo_breaks := 0
var xp_gained := 0.0
var kills_by_kind: Dictionary = {}
var rush_kills := 0
var high_cards := 0
var draw_count := 0
var mid_boss_time: Variant = null
var final_boss_time: Variant = null

func setup(catalog: Dictionary, random_seed: int = -1) -> void:
	if random_seed < 0: rng.randomize()
	else: rng.seed = random_seed
	meteors = catalog.meteors
	started_at = Time.get_datetime_string_from_system(false)
	run_id = "%s-%08x%08x" % [started_at.replace("-","").replace(":",""),randi(),randi()]
	for card: Dictionary in catalog.upgrades:
		if card.get("removed", false): continue # cut from the game (2026-10-23); the data stays for old saves
		if int(card.tier) <= 6: pool.append(card)
		else: special_pool.append(card)
	# 2026-10-28 (user design): two core specials beside 선택 재구성.
	special_pool.append({"id": "special_upgrade", "name": "강화", "tier": 7, "effect": "special_upgrade", "value": 0, "cap": 3,
		"description": "레벨 업 카드의 등급을 올리는 시도 1회", "note": "등급이 높을수록 성공률이 낮아짐 · 단계당 +1회"})
	special_pool.append({"id": "special_choice", "name": "선택지 확장", "tier": 7, "effect": "special_choice", "value": 0, "cap": 1,
		"description": "카드 선택지 4장으로 증가", "note": "현재 3장 → 4장"})
	for card: Dictionary in Glitch.CARDS: pool.append(card) # 글리치 (2026-10-28), epic family cards
	for card: Dictionary in Hack.CARDS: pool.append(card) # 해킹 (2026-10-28), its own attribute group

## Health regained per second: 0.5 for every ship (user rule 2026-10-16) plus the regeneration cards and bonuses.
func hp_regen_rate() -> float:
	return 0.5 + stat("regen") + Synergy.regen_bonus(self)

## Shield regained per second while it is up.
func shield_regen_rate() -> float:
	var mod_scale: float = ship_module.shield_regen_factor() if ship_module != null else 1.0
	return (0.5 + stat("shield_regen") + Synergy.shield_regen_bonus(self)) * Synergy.shield_regen_scale(self) * mod_scale

func _enforce_ship_caps() -> void:
	if ship_module == null: return
	var hp_cap: float = ship_module.max_hp_cap()
	if hp_cap > 0.0:
		max_hp = hp_cap
		hp = minf(hp, max_hp)
	if ship_module.no_shield():
		stats["shield"] = 0.0
		shield = 0.0
		shield_lock = 0.0
		return
	var sh_cap: float = ship_module.max_shield_cap()
	if sh_cap > 0.0:
		if stat("shield") > sh_cap: stats["shield"] = sh_cap
		shield = minf(shield, sh_cap)

func heal(amount: float) -> float:
	if dying or pilot0_downed: return 0.0
	# Source heal(): capped at max HP; the amount really restored feeds the `healed` statistic.
	var before := hp
	hp = minf(max_hp, hp + maxf(0, amount))
	healed += hp - before
	return hp - before

func add_overhealth(amount: float, max_ratio: float = 1.0) -> float:
	if dying or pilot0_downed or amount <= 0.0: return 0.0
	var cap := maxf(0.0, max_hp * max_ratio)
	var before := overhealth
	overhealth = minf(cap, overhealth + amount)
	return overhealth - before

func stat(key: String) -> float:
	return float(stats.get(key, 0.0))

const PRE_FINAL_STAGE_SECONDS := 30.0
const PRE_FINAL_STAGE_COUNT := 8
const PRE_FINAL_HEALTH_MAX := 2.0
const PRE_FINAL_DAMAGE_MAX := 1.35

## Eight clearly separated pre-final-boss difficulty zones. Nominal meteor health reaches
## exactly 2x at 3:30 and stays there through the final approach; damage rises more gently.
## Once the final boss dies, both continue from their capped values at 3% per second.
static func _pre_final_stage(time: float) -> int:
	return clampi(floori(maxf(0.0, time) / PRE_FINAL_STAGE_SECONDS), 0, PRE_FINAL_STAGE_COUNT - 1)

static func _staged_scale(time: float, maximum: float) -> float:
	var progress := float(_pre_final_stage(time)) / float(PRE_FINAL_STAGE_COUNT - 1)
	return lerpf(1.0, maximum, progress)

static func health_difficulty(time: float, surge_start: float = -1.0) -> float:
	if surge_start >= 0.0 and time > surge_start:
		var dt := time - surge_start
		var base := PRE_FINAL_HEALTH_MAX * (1.0 + dt * 0.03)
		return base * pow(1.012, maxf(0.0, dt - 60.0))
	return _staged_scale(time, PRE_FINAL_HEALTH_MAX)

static func damage_difficulty(time: float, surge_start: float = -1.0) -> float:
	if surge_start >= 0.0 and time > surge_start:
		var dt := time - surge_start
		var base := PRE_FINAL_DAMAGE_MAX * (1.0 + dt * 0.03)
		return base * pow(1.012, maxf(0.0, dt - 60.0))
	return _staged_scale(time, PRE_FINAL_DAMAGE_MAX)

## Compatibility entry point used by combat modules: health callers use 0.18 and damage
## callers use 0.12. Keeping this signature avoids duplicating scaling rules in every skill.
static func difficulty(time: float, growth: float, surge_start: float = -1.0) -> float:
	return health_difficulty(time, surge_start) if growth >= 0.15 else damage_difficulty(time, surge_start)

func threat(growth: float) -> float:
	return difficulty(elapsed, growth, surge_time)

static func segment_hits(a: Vector2, b: Vector2, center: Vector2, radius: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(center, a, b).distance_squared_to(center) <= radius * radius

func advance_frame(dt: float, movement: Vector2, mouse: Vector2, firing: bool = true) -> void:
	hp = clampf(hp, 0.0, max_hp)
	# Match Arcade Game.update's presentation gate while retaining tick() as the
	# deterministic simulation entry point (like Arcade Game.tick).
	if over or paused or coop_perk_paused(): return
	_enforce_ship_caps()
	if not cards.is_empty() and draw_hold > 0.0:
		draw_hold = maxf(0.0, draw_hold - dt)
	elif not cards.is_empty():
		# Source update(): at most 0.25 s of a frame counts toward the chest reveal.
		Progression.tick_chest_reveal(self,minf(maxf(0,dt),0.25))
		return
	elif is_multi_pilot() and not coop_draft.is_empty() and not CoopRules.draft_done(coop_draft):
		return
	BossFx.advance(self,maxf(0,dt))
	if boss_intro > 0:
		boss_intro = maxf(0,boss_intro-dt)
		return
	if dying:
		# Source Game.update: the death clock runs in real time while the world
		# keeps moving at 0.28x with the player frozen; then the run is settled once.
		death_timer = maxf(0,death_timer-dt)
		var slow := minf(maxf(0,dt),0.25)
		while slow > 0.00000001 and dying:
			var slow_step := minf(slow,1.0/60)
			tick(slow_step*DEATH_TIME_SCALE,Vector2.ZERO,mouse,false)
			slow -= slow_step
		if dying and death_timer <= 0:
			if can_offer_continue():
				revive_prompt_open = true
				paused = true
				revive_offered.emit()
			else:
				finish()
		return
	# Bound catch-up and avoid a long frame skipping narrow beam/collision windows.
	# Boss slow motion and the short freeze of a phase change scale the simulated time.
	var remaining := minf(maxf(0,BossFx.scale_frame(self,dt)),0.25)
	while remaining > 0.00000001 and not over and not paused and (cards.is_empty() or draw_hold > 0.0) and boss_intro <= 0:
		var step := minf(remaining,1.0/60)
		tick(step,movement,mouse,firing)
		remaining -= step
	hp = clampf(hp, 0.0, max_hp)

## Section timer for the CPU profiler (2026-10-29): off in play; tests switch prof_on to see where a tick goes.
var prof_on := false
var prof: Dictionary = {}
var _prof_at := 0
var _prof_label := ""
func _prof_mark(label: String) -> void:
	var now := Time.get_ticks_usec()
	if _prof_label != "": prof[_prof_label] = float(prof.get(_prof_label, 0.0)) + float(now - _prof_at)
	_prof_label = label
	_prof_at = now

func tick(dt: float, movement: Vector2, mouse: Vector2, firing: bool = true) -> void:
	if over or paused or coop_perk_paused(): return
	_enforce_ship_caps()
	if not cards.is_empty() and draw_hold <= 0.0: # a draw waiting out the level-up moment does not stop the fight
		Progression.tick_chest_reveal(self, dt)
		return
	if is_multi_pilot() and draw_hold <= 0.0 and not coop_draft.is_empty() and not CoopRules.draft_done(coop_draft): return
	if is_multi_pilot():
		pilots[0].sync_from_run(self)
		if pilot0_downed:
			movement = Vector2.ZERO
			firing = false
			destination = Vector2.INF
	if dying:
		# Source tick(dying=True): no run time, no player movement, firing, regen,
		# shield, burn or buff timers; enemies, projectiles and kills continue.
		movement = Vector2.ZERO
		firing = false
		destination = Vector2.INF
	else: elapsed += dt
	var stage_before: String = encounter_stage
	if prof_on: _prof_mark("boss")
	BossFlow.advance(self,dt)
	# Boss attacks wait while time stands still for them: 절대영도, or the boss itself frozen (its queued volleys, beams, marks and
	# teleports would otherwise go on from a body that cannot move; review 2026-12-12).
	if ult_freeze <= 0.0 and not Freeze.boss_frozen(self):
		BossSpecial.advance(self,dt)
		BossFlow.advance_attacks(self,dt)
	SpecialEnemies.step_support(self,dt)
	if prof_on: _prof_mark("enemy_pre")
	for enemy: Dictionary in enemies:
		_scale_enemy_health(enemy)
	Effects.advance_status(self, dt)
	Effects.step_ghosts(self, dt)
	SpecialEnemies.step_mines(self,dt)
	# Source order: mine zones and boss hazards (update_hazards) run before the player's
	# invincibility counts down in the same tick; trails, waves and contacts run after it.
	if not dying: invincible = maxf(0, invincible - dt)
	# The source spawns a boss after this countdown, so the entrance grace is still whole.
	if encounter_stage != stage_before and encounter_stage in ["mid_boss","final_boss"]: invincible = maxf(invincible,2.5)
	if over: return
	if prof_on: _prof_mark("temporal")
	for warning: Dictionary in temporal_summons.duplicate():
		warning.life = maxf(0,float(warning.life)-dt)
		if warning.life <= 0.000001:
			temporal_summons.erase(warning)
			var spawnling: Dictionary = spawn_enemy(warning.pos,19)
			# User rule (2026-10-12): a summoned meteor is a weakened temporal meteor.
			spawnling.summoned = true
			spawnling.max_hp = float(spawnling.max_hp)*SUMMON_HEALTH; spawnling.hp = spawnling.max_hp
			spawnling.radius = float(spawnling.radius)*SUMMON_SIZE
			if bool(warning.get("mini", false)):
				spawnling.mini = true
				spawnling.infected = true # drawn in the infected colours; it shoots one ordinary summoned volley
				spawnling.radius = float(spawnling.radius) * 0.75
			effect.emit("temporal_summon",warning.pos,Vector2.ZERO,42)
			event.emit("teleport")
	if not dying and not pilot0_downed:
		var shield_was_locked := shield_lock > 0.0
		var lock_rate := 1.0 / maxf(0.25, ship_module.shield_lock_factor() if ship_module != null else 1.0)
		shield_lock = maxf(0, shield_lock - dt * lock_rate)
		if shield_was_locked and shield_lock <= 0.0 and stat("special_combo") > 0.0:
			combo_guards = 1
			event.emit("combo_guard")
		if player_burn_ticks > 0:
			player_burn_timer -= dt
			if player_burn_timer <= 0:
				player_burn_timer += 1.0
				player_burn_ticks -= 1
				if Synergy.status_warded(self): player_burn_ticks = 0 # 상태 이상 차단
				else:
					hurt(1)
					feedback.emit("burn",player)
	if over: return
	if not dying and not pilot0_downed:
		if shield_lock <= 0: shield = minf(stat("shield"), shield + dt * shield_regen_rate())
		heal(hp_regen_rate() * dt)
	combo_timer = maxf(0, combo_timer - dt)
	frost_cd = maxf(0.0, frost_cd - dt)
	if not dying and not over and not pilot0_downed: add_ult(Ultimates.PASSIVE_RATE * dt * (2.5 if stat("perk_parry") > 0.0 else 1.0))
	if not dying and not over and boss_intro <= 0.0: add_perk_gauge(PERK_PASSIVE * dt)
	# (2026-10-23) A full perk gauge no longer stops the fight with a draw: the player opens the picker with ALT (run.gd, PerkPicker).
	if auto_perk_draw and perk_ready() and cards.is_empty() and not dying and not over and special_delay <= 0.0: _open_perk_draw()
	Ultimates.step(self, dt)
	special_delay = maxf(0.0, special_delay - dt)
	parry_cd = maxf(0.0, parry_cd - dt)
	if parry_time > 0.0:
		parry_time = maxf(0.0, parry_time - dt)
		# A parry that blocked nothing gives its wait back (user request 2026-10-23).
		if parry_time <= 0.0 and not parry_landed: parry_cd = minf(parry_cd, Parry.FAIL_GAP)
	shield_hit = maxf(0.0, shield_hit - dt * 2.5)
	if prof_on: _prof_mark("perks_seekers_hack")
	Synergy.step_perks(self, dt)
	SwiftKit.step_ice(self, dt)
	if ship_module != null: ship_module.step(dt)
	Synergy.step_seekers(self, dt)
	Hack.step(self, dt)
	Hack.step_ally_shots(self, dt)
	if combo_timer <= 0: combo = 0
	# 순간 동결: inside the ice the ship neither moves nor shoots (SwiftKit).
	if ice_stasis > 0.0:
		movement = Vector2.ZERO
		firing = false
		destination = Vector2.INF
	if movement.length_squared() > 0: destination = Vector2.INF
	elif destination != Vector2.INF:
		if player.distance_to(destination) < 6: destination = Vector2.INF
		else: movement = player.direction_to(destination)
	if not dying and not pilot0_downed:
		var moving := movement.length_squared() > 0.0 or dash_time > 0.0
		var meta_dash := 1.0 + float(meta_mods.get("dash", 0.0))
		stamina = minf(max_stamina(), stamina + dt * (5.0 if moving else 12.5) * StartUpgrades.value(self, "su_swift_cruise", "stamina_regen", 1.0) * meta_dash)
		# 가속 항행: unbroken flight builds speed; a stop longer than the grace starts over.
		if moving: cruise_time += dt; cruise_idle = 0.0
		else:
			cruise_idle += dt
			if cruise_idle > StartUpgrades.value(self, "su_swift_cruise", "grace", 0.25): cruise_time = 0.0
	ShipKits.step(self)
	# 최후의 반격 works once a run (user 2026-10-28; it recharged every LAST_WORD_RECHARGE s).
	var mod_spd: float = ship_module.speed_bonus_factor() if ship_module != null else 1.0
	var target_velocity := movement.limit_length() * 210.0 * speed_scale() * ShipKits.speed_factor(self) * mod_spd
	if active_buffs.has("rapid"): target_velocity *= 1.4
	if Hack.amp_on(self): target_velocity *= 1.0 + Hack.AMP_SPEED # a hacked 증폭 (2026-10-30)
	if not dying and ult_rewind <= 0.0 and not pilot0_downed:
		var decay := exp(-4.5 * dt)
		player += target_velocity * dt + (velocity - target_velocity) * (1.0 - decay) / 4.5
		velocity = target_velocity + (velocity - target_velocity) * decay
		dash_atk_timer = maxf(0.0, dash_atk_timer - dt)
		if dash_time > 0.0:
			# The dash: a short burst along its direction, leaving a fading trail.
			var dash_prev := player
			player += dash_dir * DASH_SPEED * minf(dt, dash_time)
			velocity = dash_dir * DASH_SPEED * 0.25
			dash_time = maxf(0.0, dash_time - dt)
			dash_trail.append({"pos": player, "life": DASH_TRAIL_LIFE, "aim": aim}) # each afterimage keeps the heading it had
			try_dash_parry(dash_prev, player)
			if dash_time <= 0.0 and ship_module != null: ship_module.on_dash_end()
		elif parry_time > 0.0:
			try_dash_parry(player, player)
		player += player_knock * dt
		player_knock = player_knock.move_toward(Vector2.ZERO, 1600.0 * dt)
		var bounds := player_bounds()
		player = player.clamp(bounds.position, bounds.end)
	if not dying and ult_rewind <= 0.0:
		BossSpecial.constrain_player(self)
	for trail_point: Dictionary in dash_trail: trail_point.life = float(trail_point.life) - dt
	dash_trail = dash_trail.filter(func(point: Dictionary) -> bool: return float(point.life) > 0.0)
	# The target: the enemy whose drawn body is nearest the mouse (or the ship, `target_mode`) -- by
	# distance to its edge, not its centre, so the one under the cursor is chosen at once even beside a
	# big meteor (user report 2026-10-21: the gun kept to the old target until it died).
	if prof_on: _prof_mark("targeting")
	var target: Dictionary = {}
	var closest := INF
	var reference: Vector2 = player if target_mode == "ship" else mouse
	# Any enemy whose body shows on screen can be aimed at, also one still entering past the top band or a
	# side (user report 2026-10-21: the outline only came once a meteor had drifted well into the field).
	var manual := fire_mode == "manual"
	if manual: reference = mouse
	for enemy: Dictionary in enemies+boss_cores:
		if enemy.hp > 0 and not bool(enemy.get("untargetable", false)) and field.has_point(enemy.pos):
			var distance: float = maxf(0.0, reference.distance_to(enemy.pos) - float(enemy.radius) * 1.18) + reference.distance_to(enemy.pos) * 0.001
			if manual and distance > (assist_reach if aim_assist else 0.5): continue # only what the cursor points at
			if distance < closest:
				closest = distance
				target = enemy
	if not manual: target = Hack.prefer(self, target) # 해킹: an automatic aim skips a hacked meteor when another is close (hidden)
	aim = player.direction_to(mouse if target.is_empty() else target.pos)
	# (Guided shots keep the enemy they were fired at: user decision 2026-10-21.)
	target_id = 0 if target.is_empty() else int(target.id)
	fire_timer -= dt
	# Manual fire with nothing pointed at: the volley flies straight at the cursor.
	if fire_mode == "manual" and target.is_empty() and firing: target = {"id": 0, "pos": mouse, "radius": 0.0, "hp": 1.0, "kind": -1}
	# 플레어 is a flamethrower (user request 2026-10-23: not bullets, not one wave): a steady stream, see _flamethrower.
	flame_on = kit_flag("flame_gun") and firing and not dying and ult_rewind <= 0.0 and not target.is_empty()
	_flamethrower(dt)
	if kit_flag("flame_gun"): Hack.step_flame_clock(self, dt, 1.0 / (2.0 * rate_scale() * float(ShipKits.weapon(ship_id).rate)))
	ShipKits.step_echoes(self, dt)
	Effects.step_falling_stars(self, dt)
	# 철벽 요새 holds fire (user request 2026-10-23): the ship rams instead.
	if prof_on: _prof_mark("firing")
	var own_gun: bool = ship_module != null and ship_module.own_gun()
	if ship_module != null: ship_module.fire_state(firing and not dying and ult_rewind <= 0.0, target, mouse, dt)
	if own_gun and firing and not dying and ult_rewind <= 0.0 and not target.is_empty(): ship_module.fire(target, dt)
	if not kit_flag("flame_gun") and not own_gun and firing and not dying and ult_rewind <= 0.0 and ult_fortress <= 0.0 and fire_timer <= 0 and not target.is_empty():
		var module_rate: float = ship_module.rate_factor() if ship_module != null else 1.0
		fire_timer = 1.0 / (2.0 * rate_scale() * Synergy.crisis_rate(self) * Synergy.focus_rate_factor(self) * float(ShipKits.weapon(ship_id).rate) * ShipKits.rate_factor(self) * module_rate)
		var fired_count := _volley(target, 1.0)
		Hack.on_attack(self, target) # one basic attack (follow-up shots below do not count)
		# 연속 사격 (user request 2026-10-20): the same volley again a moment later, "탕탕", not two at once.
		var mod_full_taps: int = ship_module.extra_full_taps() if ship_module != null else 0
		burst_left = int(stat("double_tap")) + int(kit_value("extra_taps", 0)) + mod_full_taps # 스플리터: two taps a pull; 타이탄 시즈: +1 full tap
		burst_timer = float(kit_value("tap_gap", 0.08))
		burst_target = int(target.id)
		burst_count = fired_count
		burst_full_left = int(kit_value("full_taps", 0)) + mod_full_taps
	Synergy.focus_cleanup(self)
	if burst_left > 0 and not dying and not pilot0_downed:
		burst_timer -= dt
		if burst_timer <= 0.0:
			burst_left -= 1; burst_timer = float(kit_value("tap_gap", 0.08))
			var follow: Dictionary = {}
			for enemy: Dictionary in enemies + boss_cores:
				if int(enemy.id) == burst_target and enemy.hp > 0: follow = enemy
			if follow.is_empty(): follow = target
			if not follow.is_empty():
				aim = player.direction_to(follow.pos)
				var follow_factor := 1.0 if burst_full_left > 0 else double_tap_damage_factor()
				burst_full_left = maxi(0, burst_full_left - 1)
				_volley(follow, follow_factor, burst_count, false, false)
	if is_multi_pilot():
		pilots[0].sync_from_run(self)
		_step_wingmen(dt)
		_step_coop_revives(dt)
	if prof_on: _prof_mark("rifts")
	Rifts.step(self, dt)
	Sabotage.step(self)
	if over: return
	if prof_on: _prof_mark("spawning")
	spawn_timer -= dt
	var infected_grace: bool = final_boss_defeated_at >= 0.0 and elapsed < final_boss_defeated_at + INFECTED_SPAWN_GRACE
	if spawning and spawn_timer <= 0 and not infected_grace:
		# Fewer meteors in the opening (user request 2026-10-15): the gap starts 1.9x as long and closes to the
		# old pace over the first 150 s.
		var vs_gap := VersusRules.escalation_spawn_gap_scale(elapsed) if match_mode == "versus" else 1.0
		spawn_timer = maxf(0.13, 0.62 - elapsed * 0.001) * (1.0 + 0.9 * clampf(1.0 - elapsed / 150.0, 0.0, 1.0)) * Rifts.spawn_gap_scale(self) * Sabotage.spawn_gap_scale(self) * CoopRules.spawn_gap_scale(coop_pilots) * vs_gap
		if has_spawn_slot(): spawn_enemy(Vector2.INF, -1, true)
	# The treasure meteor is back (user request 2026-10-16): a golden meteor with a trail that showers experience when shot.
	if spawning and not final_boss_spawned and not BossFlow.fighting(self) and elapsed >= treasure_next:
		if has_spawn_slot(): spawn_enemy(Vector2.INF, 24)
		treasure_next = elapsed + rng.randf_range(35, 50)
	if prof_on: _prof_mark("trails")
	var trail_scale := maxf(0.3,1-stat("slow"))
	for trail: Dictionary in trails.duplicate():
		trail.life -= dt*trail_scale
		if trail.life <= 0:
			trails.erase(trail)
			continue
		var current_radius: float = trail.radius*sqrt(maxf(0,float(trail.life)/SpecialEnemies.COMET_TRAIL_LIFE))
		hurt_pilots_in_circle(trail.pos, current_radius, 25.0) # plain damage, no burning (user request 2026-10-22: about 20-30)
	if over: return
	# Source tick: move the player, resolve comet trails, then expand/hit shockwaves.
	# Testing waves before movement both steals valid dodges and changes which
	# concurrent hazard establishes the player's invincibility window.
	SpecialEnemies.step_waves(self,dt)
	SpecialEnemies.step_infected_dash_echoes(self, dt)
	if prof_on: _prof_mark("enemy_move")
	SpecialEnemies.MeteorAI.current = self # steering reads this state while the meteors move
	for enemy: Dictionary in enemies.duplicate():
		if over: return
		if enemy.hp <= 0 and int(enemy.kind) == 16 and not bool(enemy.get("mine_detonated", false)):
			SpecialEnemies.arm_void_mine(enemy)
		if enemy.hp <= 0: continue
		if Freeze.held(self, enemy, dt): continue # frozen (절대영도, a returned ice shot, 냉기 궤적): it neither moves nor acts
		if float(enemy.get("held_until", -1.0)) > elapsed: continue # held by the ship (그래비톤's black hole): it neither moves nor acts
		if bool(enemy.get("stun_hold", false)):
			# A hard stun (스플리터's 비상 방전): it neither moves nor acts, its own clocks too, until the stun is over.
			enemy.stun_time = maxf(0.0, float(enemy.get("stun_time", 0.0)) - dt)
			# Its contact this tick is where it stands (a held dash meteor kept its old swept line through the ship and hit it again).
			enemy.previous_pos = enemy.pos
			enemy.swept_contact = false
			if float(enemy.stun_time) > 0.0:
				# The revive's shove (P1-04, the user's rule: every revive pushes) still slides it off: stun_slide is the throw alone
				# (스플리터 takes it out of the velocity, which waits for the stun's end), braked hard -- about 1/6 of its speed in px --
				# and stopped inside the edge _contain_enemies keeps, so it never bounces back onto the ship. It steers at nothing.
				var thrown := Vector2(enemy.get("stun_slide", Vector2.ZERO))
				if thrown.length_squared() > 1.0:
					var slide := exp(-STUN_SLIDE_BRAKE * dt)
					enemy.pos += thrown * (1.0 - slide) / STUN_SLIDE_BRAKE
					thrown *= slide
					if bool(enemy.get("entered", false)):
						var area := play_rect()
						var reach := float(enemy.radius) * 0.6
						var held := Vector2(clampf(enemy.pos.x, area.position.x + reach, area.end.x - reach), clampf(enemy.pos.y, area.position.y + reach, area.end.y - reach))
						if held.x != enemy.pos.x: thrown.x = 0.0
						if held.y != enemy.pos.y: thrown.y = 0.0
						enemy.pos = held
					enemy.stun_slide = thrown
				continue
			enemy.erase("stun_hold")
			enemy.erase("stun_slide")
		# 시간 붕괴's seal: it moves and collides as usual but starts no attack (no shot, no charge, no boss pattern) until it ends.
		if float(enemy.get("seal_until", -1.0)) > elapsed:
			enemy.attack = maxf(float(enemy.get("attack", 0.0)), 0.3)
			if SpecialEnemies.rush_locked(enemy):
				# A 차원 추격자 keeps its warned line: the warning stays up and its dash waits for the seal to end (cutting the warning
				# made it dash a tick after the seal); a dash under way goes on along its line.
				if String(enemy.rush_stage) == "warning": enemy.warning = maxf(float(enemy.warning), 0.05)
			else:
				# A boss caught in a telegraph drops that move (a zeroed warning alone made BossFlow fire it at once).
				if int(enemy.kind) in BossFlow.KINDS and int(enemy.get("move", 0)) != 0 and float(enemy.get("warning", 0.0)) > 0.0: BossFlow._cancel_move(self, enemy)
				enemy.warning = 0.0
				enemy.dash = 0.0
			enemy.laser = 0.0
		# Include enemies spawned during this tick; existing enemies are already
		# scaled before burn. The stored scale makes this second call idempotent.
		_scale_enemy_health(enemy)
		enemy.previous_pos = enemy.pos
		enemy.swept_contact = float(enemy.get("dash",0)) > 0
		var enemy_dt := dt * Effects.motion_scale(self, enemy.pos, false, bool(enemy.get("on_trail", false)))
		if float(enemy.get("rewind_slow_until", -1.0)) > elapsed: enemy_dt *= 1.0 - Ultimates.REWIND_SLOW # 역행 shockwave slow
		enemy_dt *= Freeze.time_scale(self, enemy) # thawing after broken ice, or chilled by 얼음 광선
		enemy_dt *= Rifts.time_scale(self, enemy) # 시간 가속 rift, 가속 elites (P6)
		enemy_dt *= Sabotage.time_scale(self, enemy) # 대결: 가속 교란
		if float(enemy.get("stun_time", 0.0)) > 0.0:
			# 감전 스턴: the enemy neither moves nor fires while stunned.
			enemy.stun_time = maxf(0.0, float(enemy.stun_time) - dt)
			enemy_dt = 0.0
		enemy.age = float(enemy.get("age", 0)) + enemy_dt
		# The codex opens a meteor once it has been seen on screen (user request 2026-10-22: observed, not only killed).
		if not discovered.has(int(enemy.kind)) and field.has_point(enemy.pos) and not bool(enemy.get("hatchling", false)): discovered[int(enemy.kind)] = true
		if int(enemy.kind) in BossFlow.KINDS:
			# 절대영도: a boss whose ice broke still starts no pattern and no charge until the ultimate ends (its attacks are held
			# anyway; a charge across the field during the ult was the one thing that could still hit).
			if ult_freeze > 0.0: continue
			BossFlow.step(self,enemy,enemy_dt,dt)
			continue
		# Every meteor comes into the map before it does anything else (2026-12-11 user: snipers and others stopped outside the
		# edge to aim at the ship and could not be shot). Bosses, 차원 추격자, the treasure meteor and thrown rocks keep their paths.
		if not bool(enemy.get("entered", false)) and int(enemy.kind) not in [24, 26] and not bool(enemy.get("thrown", false)) and not Hack.is_hacked(enemy):
			var inward: Vector2 = Vector2(enemy.pos).direction_to(play_rect().get_center())
			enemy.velocity = inward * maxf(float(enemy.speed), 90.0)
			enemy.pos += Vector2(enemy.velocity) * enemy_dt
			continue
		Hack.step_ally_attack(self, enemy, enemy_dt)
		var cooldown: float = float(Difficulty.value(self, "cooldown"))
		if cooldown < 1.0 and enemy.has("attack") and not Hack.is_hacked(enemy): enemy.attack = float(enemy.attack) - enemy_dt * (1.0 / cooldown - 1.0)
		if Hack.steer_hacked(self, enemy, enemy_dt):
			# A hacked meteor works for the ship (Hack.steer_hacked); the shooting kinds still fire, at enemies.
			if int(enemy.kind) in [6, 7, 8] and EnemyCombat.advance(enemy, enemy_dt): EnemyCombat.fire(self, enemy)
			continue
		if float(enemy.get("fog_flee_until", -1.0)) > elapsed and int(enemy.kind) not in BossFlow.KINDS:
			# Venom's Poison Fog: enemies inside lose sight of the ship, suppress attacks, and flee outward out of the cloud.
			enemy.attack = maxf(float(enemy.get("attack", 0.0)), 0.35)
			enemy.warning = 0.0
			enemy.dash = 0.0
			enemy.laser = 0.0
			var fog_c := Vector2(enemy.get("fog_center", player))
			var flee_dir := (Vector2(enemy.pos) - fog_c).normalized()
			if flee_dir.length_squared() < 0.01: flee_dir = Vector2.from_angle(float(int(enemy.id) % 360))
			SpecialEnemies.drift(enemy, flee_dir * maxf(float(enemy.speed), 85.0) * 0.9, enemy_dt, 2.0)
			enemy.rotation += dt * 0.4
			continue
		if SpecialEnemies.step(self, enemy, enemy_dt, dt):
			_infected_chase(enemy, enemy_dt)
			continue
		var combat_ready := EnemyCombat.advance(enemy, enemy_dt)
		if enemy.kind == 24:
			var trail: Array = enemy.get("trail", [])
			if trail.is_empty() or enemy.pos.distance_to(trail[trail.size() - 1]) > 5.0:
				trail.append(enemy.pos)
				if trail.size() > 26: trail.pop_front()
				enemy.trail = trail
			enemy.pos += enemy.velocity * enemy_dt
			if enemy.hp > 0 and (enemy.age > enemy.treasure_lifetime or (enemy.age > 1.5 and (enemy.pos.y < -70 or enemy.pos.y > 790))):
				enemies.erase(enemy)
				feedback.emit("treasure_expired", enemy.pos)
			continue
		var desired: Vector2 = enemy.pos.direction_to(nearest_pilot_pos(enemy.pos)) * enemy.speed * 0.7
		SpecialEnemies.drift(enemy,desired,enemy_dt,0.85 if int(enemy.kind) == 2 else 1.5)
		enemy.rotation += dt * 0.3
		if combat_ready: EnemyCombat.fire(self, enemy)
	SpecialEnemies.MeteorAI.current = null
	if over: return
	if prof_on: _prof_mark("bump_contain_contact")
	_bump_enemies()
	_contain_enemies()
	_resolve_enemy_contacts()
	if is_multi_pilot(): _resolve_wingman_contacts()
	if over: return
	if prof_on: _prof_mark("skills_flames_prisms")
	if not pilot0_downed:
		Effects.skills(self, dt, target, mouse)
		_step_flame_rings(dt)
	SpecialEnemies.step_prisms(self,dt)
	if over: return
	if prof_on: _prof_mark("grid")
	_grid_build()
	if prof_on: _prof_mark("bullets")
	for bullet: Dictionary in bullets.duplicate():
		if bool(bullet.get("boomerang", false)) and Synergy.boomerang_step(self, bullet, dt): continue
		var homing_back := bullet.has("home_id") # a shot 빙결 반사탄 sent back: it goes for its shooter through everything else
		if homing_back: Parry.steer(self, bullet, dt)
		else: Effects.steer(self, bullet, dt)
		var previous: Vector2 = bullet.pos
		ShipKits.accelerate(bullet, dt)
		bullet.pos += bullet.velocity * dt
		if bullet.has("travel"): bullet.travel = float(bullet.travel) + Vector2(bullet.velocity).length() * dt
		bullet.age += dt
		if float(bullet.get("life_max", 0.0)) > 0.0 and float(bullet.age) >= float(bullet.life_max):
			# The 타이탄's pellets carry only so far; 요새 포격's shell bursts where it was aimed.
			if bool(bullet.get("burst", false)) and ship_module != null: ship_module.shot_burst(bullet, {}, Vector2(bullet.get("aim_at", bullet.pos)))
			bullets.erase(bullet)
			continue
		if int(bullet.get("bounce_left", 0)) > 0 and Synergy.bounce_step(self, bullet): # 굴절 분열: the shot became two
			bullets.erase(bullet)
			continue
		if not homing_back and _shard_block(bullet, previous): continue
		if not homing_back and SpecialEnemies.intercept_prism(self,bullet,previous):
			bullets.erase(bullet)
			continue
		# Resolve every crossed target in contact order; a pierced target cannot be hit twice.
		if not bullet.has("hit"): bullet.hit = {}
		while true:
			var victim: Dictionary = {}
			var first := INF
			for enemy: Dictionary in _grid_near(previous, bullet.pos, float(bullet.get("radius", 4))):
				if enemy.hp <= 0 or bullet.hit.has(enemy.id) or bool(enemy.get("mine_dead", false)): continue # a killed mine lets shots through
				if homing_back and not Parry.may_hit(bullet, enemy): continue
				var contact := segment_contact(previous, bullet.pos, enemy.pos, float(enemy.radius) + float(bullet.get("radius", 4)) + (10 if int(enemy.kind) == 24 else 0))
				if contact < first:
					first = contact
					victim = enemy
			# The observer's plates stop a shot that passes through one (and take its damage).
			var plate_hit: Array = [INF, -1]
			var plate_owner: Dictionary = {}
			for candidate: Dictionary in enemies:
				if homing_back or int(candidate.kind) != 14 or candidate.hp <= 0: continue
				var found := SpecialEnemies.eye_plate_contact(self,candidate,previous,bullet.pos,float(bullet.get("radius",4)))
				if float(found[0]) < float(plate_hit[0]):
					plate_hit = found
					plate_owner = candidate
			if float(plate_hit[0]) < first and not plate_owner.is_empty():
				SpecialEnemies.hit_eye_plate(self,plate_owner,int(plate_hit[1]),float(bullet.damage),previous.lerp(bullet.pos,float(plate_hit[0])))
				bullets.erase(bullet)
				break
			var satellite: Dictionary = {} if homing_back else SpecialEnemies.first_satellite_contact(self,bullet,previous)
			if not satellite.is_empty() and float(satellite.contact) < first:
				SpecialEnemies.hit_satellite(self,bullet,satellite)
				bullets.erase(bullet)
				break
			if victim.is_empty(): break
			if bool(victim.get("untargetable", false)):
				# Mini cutters have no health and cannot be selected, but their bodies can intercept shots.
				bullets.erase(bullet)
				feedback.emit("hit_enemy", previous.lerp(bullet.pos, first))
				break
			bullet.hit[victim.id] = true
			if bool(bullet.get("burst", false)) and ship_module != null:
				# 요새 포격: the shell bursts on the first body it touches (the ship module deals the blast).
				ship_module.shot_burst(bullet, victim, previous.lerp(bullet.pos, first))
				bullets.erase(bullet)
				break
			var prev_pilot_id := active_pilot_id
			active_pilot_id = int(bullet.get("pilot_id", 0))
			if int(victim.id) < 0: BossSpecial.hit_core(self,victim,float(bullet.damage))
			elif bullet.has("falloff"):
				# The shotgun's damage falls with distance (ShipKits.range_factor); the pellet keeps its own number.
				var full := float(bullet.damage)
				bullet.damage = full * ShipKits.range_factor(bullet)
				Effects.impact(self, bullet, victim)
				bullet.damage = full
			elif int(bullet.get("proc_cap", 0)) > 0 and bullet.hit.size() > int(bullet.proc_cap):
				# Past a rail's first ones (레일건): plain damage, no on-hit cards (a rail through a crowd would set off hundreds).
				# The ice rules still apply (frost on the hit, 빙결 after it), as on every other plain hit.
				Effects.hit(self, "main", victim, Freeze.on_hit(self, victim, float(bullet.damage)), true, true, "crit" if bool(bullet.get("crit", false)) else "")
				Freeze.after_hit(self, victim)
			else: Effects.impact(self, bullet, victim)
			active_pilot_id = prev_pilot_id
			if bullet.hit.size() > int(bullet.get("pierce", 0)):
				if bool(bullet.get("boomerang", false)) and not bool(bullet.get("returning", false)):
					Synergy.boomerang_turn(bullet) # 돌아오는 탄: out of pierce, it comes back instead of vanishing
					break
				bullets.erase(bullet)
				break
		var returning := bool(bullet.get("returning", false))
		# A shot with wall bounces left lives 2 s longer for each (피어서's 다중 반사 on the 1.75x final-boss field).
		if (bullet.age >= (2.4 if bullet.get("drone", false) else 6.0 + 2.0 * float(bullet.get("bounce_left", 0))) and (not returning or bullet.age >= 12.0)) or (not returning and not cull_rect().has_point(bullet.pos)): bullets.erase(bullet) # Source: -40..1320 by 50 px above / 40 px below.
	if prof_on: _prof_mark("hostile")
	if ult_freeze <= 0.0: Effects.hostile_step(self, dt)
	if prof_on: _prof_mark("enemy_post")
	for enemy: Dictionary in enemies.duplicate():
		if over: return
		if enemy.hp > 0 and is_minion(enemy):
			# User decision (2026-10-13): a minion whose time runs out is an ordinary kill.
			enemy.hp = float(enemy.hp)-float(enemy.max_hp)*dt/float(enemy.get("minion_lifetime", MINION_LIFETIME))
		if enemy.hp <= 0 and int(enemy.kind) == 16 and not bool(enemy.get("mine_detonated", false)):
			SpecialEnemies.arm_void_mine(enemy)
			continue
		if enemy.hp <= 0 and int(enemy.kind) in BossFlow.KINDS and BossFlow.intercept_death(self,enemy): continue
		if enemy.hp <= 0 and enemy.get("heal_crystal",false):
			# A healing crystal of the final boss's last stand: broken, not a kill.
			enemies.erase(enemy)
			BossFinale.broken(self,enemy)
			continue
		if enemy.hp <= 0:
			enemies.erase(enemy)
			Parry.remember(self, enemy)
			if int(enemy.kind) == 15: event.emit("blackhole_collapse")
			if bool(enemy.get("infected", false)): event.emit("infected_death")
			if int(enemy.kind) in BossFlow.KINDS: BossFlow.defeated(self,enemy)
			_record_defeat(enemy)
			Rifts.on_kill(self, enemy)
			var killer_pid: int = clampi(int(enemy.get("last_pilot_id", 0)), 0, pilots.size() - 1) if is_multi_pilot() else 0
			# Source kill loop: the leech heal comes before the kind-12 kill explosion
			# can hurt the player (engine.py 1333, 1352); the creation heal comes after.
			if killer_pid == 0: heal(2 * stat("leech"))
			elif is_multi_pilot(): pilots[killer_pid].heal(2.0 * float(pilots[killer_pid].stat("leech")))
			Effects.on_kill(self, enemy, false)
			# Hatchlings give no ultimate or perk charge (user request 2026-10-22).
			if not bool(enemy.get("hatchling", false)):
				var ult_amt: float = Ultimates.BOSS_CHARGE if int(enemy.kind) in BossFlow.KINDS else Ultimates.KILL_CHARGE
				if killer_pid == 0: add_ult(ult_amt)
				elif is_multi_pilot(): pilots[killer_pid].add_ult(ult_amt)
				add_perk_gauge(float(PERK_BOSS_DEFEAT.get(int(enemy.kind), PERK_KILL)))
			Synergy.on_kill(self, enemy)
			Ultimates.on_kill(self, enemy)
			ShipKits.on_kill(self, enemy)
			if ship_module != null:
				ship_module.on_kill(enemy)
				if bool(enemy.get("killed_by_hack", false)): ship_module.on_enemy_killed_by_hack(enemy)
			SpecialEnemies.comet_death(self, enemy)
			if over: return
			if enemy.kind == 24:
				# No chest any more: a big shower of experience (about 1.2 level-ups) and a little health.
				drop_boss_experience(enemy.pos, 1.2)
				heal(15)
			else:
				_drop_gem(enemy)
			if enemy.kind == 21:
				SpecialEnemies.hatch(self,enemy,[-0.55,0.55])
			feedback.emit("kill", enemy.pos)
			# Its own death burst (MeteorDeaths); the kind and id ride in the `to` vector. Bosses and 절대 균열's bursts have their own.
			if int(enemy.kind) not in [13, 14] and not bool(enemy.get("void_burst", false)):
				effect.emit("meteor_death", enemy.pos, Vector2(float(enemy.kind), float(enemy.id)), float(enemy.radius))
			event.emit("kill")
		elif int(enemy.kind) not in [13,14,26] and (enemy.pos.y > 820 or enemy.pos.x < -150 or enemy.pos.x > 1430):
			# Source kill loop: a meteor more than 150 px outside the left or right edge or 100 px
			# below the screen (Arcade y < -100) is removed without kill credit. Echo, bosses and
			# the rush meteor are exempt; nothing is removed above the screen.
			enemies.erase(enemy)
	if over: return
	if prof_on: _prof_mark("pickups")
	Effects.pickups(self, dt)
	Progression.tick_merges(self, dt)
	if prof_on: _prof_mark("gems_chests")
	for gem: Dictionary in gems.duplicate():
		gem.age = float(gem.get("age", 0.0)) + dt
		var previous: Vector2 = gem.pos
		var collector_pos: Vector2 = player
		var collector_magnet: float = stat("magnet")
		if is_multi_pilot():
			var np: RefCounted = nearest_pilot(gem.pos)
			if np != null:
				collector_pos = Vector2(np.pos)
				collector_magnet = float(np.stat("magnet"))
		if collector_pos.distance_to(gem.pos) < 100 * (1 + collector_magnet) or gem.attract > 0:
			gem.attract += dt
			var desired: Vector2 = gem.pos.direction_to(collector_pos) * minf(1150, 70 + gem.attract * gem.attract * 1400)
			gem.velocity = gem.velocity.lerp(desired, 1 - exp(-dt * 7))
		else: gem.velocity *= exp(-dt * 3.8)
		gem.pos = (gem.pos + gem.velocity * dt).clamp(Vector2(12, 90), Vector2(1268, 708))
		var picked := segment_hits(previous, gem.pos, collector_pos, 20)
		if picked:
			var gain: float = gem.value * (1 + stat("xp")) * XP_SCALE * Rifts.reward_scale(self)
			xp += gain
			xp_gained += gain
			orbs_collected += 1
			gems.erase(gem)
			event.emit("xp")
			xp_pops += 1 # the ship's small pickup pop (world.gd)
	for chest: Dictionary in chests.duplicate():
		# Not during the death sequence: the source opens a draw there and the run
		# then never ends (P4-02 finding). The chest simply stays on the ground.
		if dying: break
		if nearest_pilot_pos(chest.pos).distance_to(chest.pos) < 32.5 and open_chest(int(chest.tier)):
			if chest.has("reward"): chest.reward.claimed = true
			chests.erase(chest)
			break
	_check_level()
	# Leech, regen cards and pickups cannot bring the wreck back (the source lets
	# its HP bar refill during the sequence; the run ends either way).
	if dying or pilot0_downed: hp = 0

func _record_defeat(enemy: Dictionary) -> void:
	kills += 1
	var dead_kind := int(enemy.kind)
	kills_by_kind[dead_kind] = int(kills_by_kind.get(dead_kind, 0)) + 1
	if dead_kind == 13 and mid_boss_started_at >= 0: mid_boss_time = elapsed - mid_boss_started_at
	elif dead_kind == 14 and final_boss_started_at >= 0: final_boss_time = elapsed - final_boss_started_at
	elif dead_kind == 26: rush_kills += 1
	if is_multi_pilot():
		var pid: int = clampi(int(enemy.get("last_pilot_id", 0)), 0, pilots.size() - 1)
		CoopRules.add(coop_tally, pid, "kills", 1.0)
		var killer: RefCounted = pilots[pid]
		var definition: Dictionary = meteors[enemy.kind]
		if pid == 0:
			combo += 1
			max_combo = maxi(max_combo, combo)
			combo_timer = 2.5
			var base_pts: int = roundi(float(ScoreRules.kill_score(self, enemy, float(definition.score), combo)) * Rifts.reward_scale(self))
			add_score(base_pts)
			killer.score = score
			killer.combo = combo
			killer.max_combo = max_combo
			killer.combo_timer = combo_timer
		else:
			killer.combo = int(killer.combo) + 1
			killer.max_combo = maxi(int(killer.max_combo), int(killer.combo))
			killer.combo_timer = 2.5
			var base_pts: int = roundi(float(ScoreRules.kill_score(self, enemy, float(definition.score), int(killer.combo))) * Rifts.reward_scale(self))
			killer.add_score(CoopRules.kill_score(base_pts, float(killer.score_multiplier())))
		if not bool(enemy.get("exploded", false)): discovered[enemy.kind] = true
		return
	combo += 1
	max_combo = maxi(max_combo,combo)
	combo_timer = 2.5
	var definition: Dictionary = meteors[enemy.kind]
	# P5-01: base score × the meteor's real strength × infected × combo (ScoreRules).
	# 시간 가속 rift (P6-02): kill score x2, multiplied with every other factor.
	add_score(roundi(float(ScoreRules.kill_score(self, enemy, float(definition.score), combo)) * Rifts.reward_scale(self)))
	if meta_trait("kill_ult") > 0.0: add_ult(meta_trait("kill_ult"))
	# Timed self-detonation is not a player defeat and cannot unlock the codex.
	if not bool(enemy.get("exploded",false)): discovered[enemy.kind] = true

## User request 2026-10-15 (no chests): a fallen boss showers experience, worth `levels` level-ups in all.
func drop_boss_experience(at: Vector2, levels: float, spread: float = 1.0) -> void:
	var pieces := 18
	var each := int(maxf(1.0, float(next_xp) * levels / float(pieces)))
	for i in pieces:
		gems.append({"pos": at, "value": each, "units": float(each) / xp_unit(), "age": 0.0, "velocity": Vector2.RIGHT.rotated(float(i) * TAU / float(pieces) + rng.randf_range(-0.2, 0.2)) * rng.randf_range(90, 220) * spread, "attract": 0.35 if spread <= 1.0 else 0.0})

## Summoned meteors give no experience (hatchlings, time summons, the boss's pattern summons; user request 2026-10-17).
func _drop_gem(enemy: Dictionary) -> void:
	if is_minion(enemy) or bool(enemy.get("boss_summoned", false)): return
	var gem_base := 180.0 if int(enemy.kind) in BossFlow.KINDS else (12.0 if int(enemy.kind) == 21 and int(enemy.get("hatch_count",0)) == 0 else 6.0) * ORDINARY_XP_BONUS
	var value := int(gem_base*pow(1+elapsed/180,1.25))
	# Infected enemies are dangerous variants, but deliberately give only twice the ordinary reward.
	if bool(enemy.get("infected", false)): value *= 2
	gems.append({"pos":enemy.pos,"value":value,"units":float(value)/xp_unit(),"age":0.0,
		"velocity":Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(70,150)+enemy.velocity*0.12,"attract":0.0})
	if int(enemy.kind) == 15:
		var stored := float(enemy.get("lens_absorbed_xp", 0.0))
		var refund := int(stored * (0.60 if bool(enemy.get("infected", false)) else 0.80))
		if refund > 0:
			gems.append({"pos":enemy.pos,"value":refund,"units":float(refund)/xp_unit(),"age":0.0,
				"velocity":Vector2.RIGHT.rotated(rng.randf()*TAU)*rng.randf_range(90,170),"attract":0.0})
	_maybe_drop_absorb(enemy.pos)

## The unit the crystal grades count in (2026-10-24: one ordinary meteor's experience, so every ordinary crystal was 1 unit all run).
## P5-04 [XP-DROP-GROWTH, XP-REQ-GROWTH] (3-2 #40, Claude 값 2026-12-12): the unit now grows xp_unit_growth times slower than the
## experience, so an ordinary kill's crystal is worth 1.5 times as many units every 5 minutes (1 → 1.5 → 2.25 → 3.4) and late
## crystals merge into the high grades. The experience itself and the level requirement are unchanged in value, so levelling is
## exactly as fast as before; measured in units, the requirement grows with the drops (×1.5 every 5 minutes).
static var xp_unit_growth := 1.5 # a static var only so tests/xp_grade_probe.gd can compare curves
const XP_UNIT_GROWTH_SECONDS := 300.0
func xp_unit() -> float:
	return maxf(1.0, 6.0 * ORDINARY_XP_BONUS * pow(1 + elapsed / 180, 1.25) / pow(xp_unit_growth, maxf(0.0, elapsed) / XP_UNIT_GROWTH_SECONDS))

## Experience left lying about (2026-10-24, made rarer the same day): once 60 gems wait on the field or one has lain 45 s, a kill may
## drop an 흡수 pickup, more likely the more is waiting, certain at 200 gems or 90 s. Only one at a time, and at least ABSORB_GAP s
## between two.
const ABSORB_GAP := 40.0
var absorb_dropped_at := -999.0
func _maybe_drop_absorb(at: Vector2) -> void:
	if elapsed - absorb_dropped_at < ABSORB_GAP: return
	if gems.size() < 60:
		var oldest := 0.0
		for gem: Dictionary in gems: oldest = maxf(oldest, float(gem.get("age", 0.0)))
		if oldest < 45.0: return
		absorb_chance_from(0.01 + (oldest - 45.0) / 45.0 * 0.99, at)
		return
	absorb_chance_from(0.01 + float(gems.size() - 60) / 140.0 * 0.99, at)

func absorb_chance_from(chance: float, at: Vector2) -> void:
	for pickup: Dictionary in buff_pickups:
		if String(pickup.kind) == "absorb": return
	if rng.randf() < clampf(chance, 0.0, 1.0):
		buff_pickups.append({"pos": at, "kind": "absorb", "age": 0.0})
		absorb_dropped_at = elapsed

func _scale_enemy_health(enemy: Dictionary) -> void:
	if enemy.hp <= 0: return
	# After the final boss, difficulty is captured by spawn_enemy only.
	# Cutters always keep their explicit spawn tier, even before the surge.
	if int(enemy.kind) == 26 or final_boss_defeated_at >= 0.0 or surge_time >= 0.0: return
	# User decision (2026-10-13): a boss keeps the health it entered with. The source rescales
	# every living enemy, bosses included, so the bar total kept growing during the fight.
	if int(enemy.kind) in BossFlow.KINDS: return
	# The final boss's healing crystals keep the health they were made with (BossFinale).
	if enemy.get("heal_crystal", false): return
	var desired := threat(0.18)
	var previous := float(enemy.get("difficulty_scale",desired))
	if desired <= previous: return
	var ratio := desired / previous
	enemy.max_hp = float(enemy.max_hp)*ratio
	enemy.hp = float(enemy.hp)*ratio
	enemy.difficulty_scale = desired
	# Original engine scales the body only, not satellites or one-hit shields.

## Meteors collide with each other (user request 2026-10-15): overlapping circles are pushed
## apart by mass (radius squared) and bounce off with part of their closing speed; their own
## drift pulls their velocity back to course afterwards. Bosses, treasure, charging dashers and
## rushers keep their scripted paths.
func _bump_enemies() -> void:
	var count := enemies.size()
	if count < 2: return
	# Sweep and prune (2026-10-30 perf): sorted by x, a meteor is only tested against those within reach along x -- every pair
	# (1,225 for 50 meteors) cost 0.34 ms a frame here, about 3 ms on the target laptop.
	var xs := PackedFloat32Array()
	xs.resize(count)
	var widest := 0.0
	for k in count:
		xs[k] = float(enemies[k].pos.x)
		widest = maxf(widest, float(enemies[k].radius))
	var order: Array = range(count)
	order.sort_custom(func(p: int, q: int) -> bool: return xs[p] < xs[q])
	for oi in count:
		var first: int = order[oi]
		var first_reach: float = float(enemies[first].radius) + widest
		for oj in range(oi + 1, count):
			var second: int = order[oj]
			if xs[second] - xs[first] >= first_reach: break
			var i := mini(first, second)
			var j := maxi(first, second)
			var a: Dictionary = enemies[i]
			var b: Dictionary = enemies[j]
			# Distance first (2026-10-29 optimisation): most pairs are apart, and the path test is a function call per meteor.
			var offset: Vector2 = b.pos - a.pos
			var reach := float(a.radius) + float(b.radius)
			var d2 := offset.length_squared()
			if d2 >= reach * reach: continue
			var cutter_pair := int(a.kind) == 26 and int(b.kind) == 26
			if not cutter_pair and (_keeps_path(a) or _keeps_path(b)): continue
			# A 차원 추격자 that warns or dashes is never pushed: a bump between two of them turned a dash off its warned line onto a
			# ship that was not on it (2026-12-11 user report).
			if cutter_pair and (_cutter_locked(a) or _cutter_locked(b)): continue
			var d := sqrt(d2)
			var normal: Vector2 = offset / d if d > 0.001 else Vector2.from_angle(float(i * 7 + j) * 0.7)
			var mass_a := float(a.radius) * float(a.radius)
			var mass_b := float(b.radius) * float(b.radius)
			var push := reach - d
			a.pos -= normal * push * mass_b / (mass_a + mass_b)
			b.pos += normal * push * mass_a / (mass_a + mass_b)
			var closing: float = (Vector2(b.get("velocity", Vector2.ZERO)) - Vector2(a.get("velocity", Vector2.ZERO))).dot(normal)
			if closing < 0.0:
				var impulse := -1.6 * closing / (1.0 / mass_a + 1.0 / mass_b)
				a.velocity = Vector2(a.get("velocity", Vector2.ZERO)) - normal * impulse / mass_a
				b.velocity = Vector2(b.get("velocity", Vector2.ZERO)) + normal * impulse / mass_b

## Once a meteor or a boss has come in through the edge it cannot leave again (user request 2026-10-16): it is held inside the playfield and
## bounces off the edge. The treasure meteor and the 절단자 (rush body) are exempt: crossing and leaving the screen is what they do.
func _contain_enemies() -> void:
	var area := play_rect() # once a tick, not per meteor (2026-10-29)
	for e: Dictionary in enemies:
		if e.hp <= 0 or int(e.kind) in [24, 26] or bool(e.get("thrown", false)): continue # a thrown rock flies out
		var reach: float = float(e.radius) * 0.6
		var inside: bool = e.pos.x > area.position.x + reach and e.pos.x < area.end.x - reach and e.pos.y > area.position.y + reach and e.pos.y < area.end.y - reach
		if not bool(e.get("entered", false)):
			if inside: e.entered = true
			continue
		if inside: continue
		var held := Vector2(clampf(e.pos.x, area.position.x + reach, area.end.x - reach), clampf(e.pos.y, area.position.y + reach, area.end.y - reach))
		# Thrown into the edge (a charge, a 차원 이동 landing or a 반중력 shot): it bounces and takes its wall damage.
		var into := Vector2(e.velocity).dot((e.pos - held).normalized()) if e.pos != held else 0.0
		SpecialEnemies.MeteorShove.hit_wall(self, e, into)
		if held.x != e.pos.x: e.velocity.x = absf(e.velocity.x) * signf(held.x - e.pos.x) * 0.8
		if held.y != e.pos.y: e.velocity.y = absf(e.velocity.y) * signf(held.y - e.pos.y) * 0.8
		e.pos = held

func _cutter_locked(e: Dictionary) -> bool:
	return String(e.get("rush_stage", "")) in ["warning", "dash"] or String(e.get("mc_stage", "")) in ["aim", "dash"]

func _keeps_path(e: Dictionary) -> bool:
	return int(e.kind) in BossFlow.KINDS or int(e.kind) == 24 or float(e.get("dash", 0.0)) > 0.0 or e.has("rush_entry") or e.hp <= 0

func _resolve_enemy_contacts() -> void:
	if pilot0_downed: return
	# Source engine.py checks contact before player skills/projectiles and death
	# settlement. Enemy recoil is per tick, even when the player is invulnerable.
	var centre := hit_center()
	var ship_radius := hit_radius()
	for enemy: Dictionary in enemies:
		if over: return
		if enemy.hp <= 0: continue
		# A 차원 추격자 hurts only with the warned dash (step_rush, mini cutters in BossSpecial); its body never does (2026-12-11
		# user: after leaving the screen it drifted back and hit the ship without any warning line).
		if int(enemy.kind) == 26: continue
		if float(enemy.get("held_until", -1.0)) > elapsed: continue # held by the ship (그래비톤's black hole): it does not hurt it
		# Far meteors are skipped before any damage is worked out (2026-10-29 optimisation). The widest reach is a satellite
		# ring or a crusher shard, both within a few radii of the body; a swept dash is checked along its path below.
		var near: bool = centre.distance_to(enemy.pos) < float(enemy.radius) * 4.0 + 260.0 + ship_radius
		if not near and not bool(enemy.get("swept_contact", false)): continue
		var amount := float(SpecialEnemies.CONTACT_DAMAGE.get(int(enemy.kind),CONTACT_DAMAGE.get(int(enemy.kind),14.0))) * threat(0.12) * Synergy.enemy_damage_factor(self,enemy)
		# A hacked 방패's plates do not hurt the ship either (2026-12-12 audit: they did, beside the body that does not).
		if not Hack.is_hacked(enemy) and SpecialEnemies.player_hits_satellite(enemy,hit_center(),hit_radius()): hurt(amount, false, int(enemy.id))
		if int(enemy.kind) == 13:
			for shard_at: Vector2 in SpecialEnemies.boss_shards(enemy, elapsed):
				if hit_center().distance_to(shard_at) < SpecialEnemies.boss_shard_radius(enemy) + hit_radius(): hurt(amount * 0.6, false, int(enemy.id))
		var player_radius := maxf(hit_radius(), SpecialEnemies.DASH_MARGIN) if int(enemy.kind) in SpecialEnemies.DASH_KINDS else hit_radius()
		var reach: float = player_radius + enemy.radius
		var body_hit: bool = hit_center().distance_to(enemy.pos) < reach
		var swept_hit: bool = enemy.get("swept_contact",false) and segment_hits(enemy.previous_pos,enemy.pos,hit_center(),reach)
		if (body_hit or swept_hit) and Hack.is_hacked(enemy): continue # a hacked meteor does not hurt the ship
		if body_hit or swept_hit:
			var solid: bool = int(enemy.kind) not in [4,5,26] and dash_time <= 0.0
			# Solid bodies (user decision 2026-10-24): one exchange per contact -- the ship takes the body hit, the meteor the ram --
			# then both are pushed apart by their masses; the pair cannot exchange again for COLLIDE_GAP s. A dash passes through.
			var gap_ok: bool = elapsed >= float(enemy.get("collide_next", -1.0))
			if gap_ok or not solid:
				var before_hit := hp + shield
				if ult_fortress <= 0.0: hurt(amount * ShipKits.contact_taken_factor(self), false, int(enemy.id))
				if over: return
				if hp + shield < before_hit: Rifts.on_ship_hit(self, enemy) # 흡혈 elites (P6-04)
				if int(enemy.kind) not in [4,5,26] and enemy.hp > 0:
					# A dash ram is counted per enemy per dash (RAM_DASH_HITS; 돌격 장갑 reads ram_hits).
					var dash_ram := dash_time > 0.0
					var rams: int = int(enemy.get("ram_hits", 0)) if dash_ram and int(enemy.get("ram_dash", -1)) == dash_serial else 0
					if not (dash_ram and RAM_CAP_EVERY_SHIP and rams >= RAM_DASH_HITS):
						enemy.collide_next = elapsed + (Ultimates.FORTRESS_RAM_GAP if ult_fortress > 0.0 else collide_gap)
						if dash_ram:
							enemy.ram_dash = dash_serial
							enemy.ram_hits = rams + 1
						var ram: float = ShipKits.ram_damage(self)
						Effects.hit(self,"ram",enemy,ram,false,false)
						if ship_module != null: ship_module.on_ram(enemy, ram)
						# 철벽 요새 stores 40% of the maximum health a ram, at most once per FORTRESS_RAM_GAP (a dash used to store it
						# on every tick of overlap).
						if ult_fortress > 0.0 and gap_ok: ult_absorbed += Ultimates.FORTRESS_RAM_CHARGE * max_hp
			if solid and body_hit: _push_apart(enemy, reach)

## How long a ship-meteor pair waits before another exchange (tuned 2026-10-24 by tests/collision_tune.gd).
const COLLIDE_GAP := 0.15
var collide_gap := COLLIDE_GAP # tools try other values
const SHIP_MASS := 1.0
const PUSH_SPEED := 260.0 # the bounce each body gets, divided by its mass share

## Moves the ship and a meteor out of each other and sends them apart; the heavier moves less, a boss not at all.
## During 철벽 요새 the ship does not give way.
func _push_apart(enemy: Dictionary, reach: float) -> void:
	var gap: Vector2 = player - Vector2(enemy.pos)
	var dist := gap.length()
	var normal := gap / dist if dist > 0.001 else Vector2.UP
	var mass: float = Effects.MASSES[clampi(int(enemy.kind), 0, Effects.MASSES.size() - 1)]
	var ship_share := 0.0 if ult_fortress > 0.0 else (1.0 if not is_finite(mass) else mass / (mass + SHIP_MASS))
	if not is_finite(mass) and ult_fortress > 0.0: ship_share = 1.0
	var enemy_share := 1.0 - ship_share
	var overlap := reach - dist
	if overlap > 0.0:
		player += normal * overlap * ship_share
		if not _keeps_path(enemy): enemy.pos = Vector2(enemy.pos) - normal * overlap * enemy_share
	player_knock = normal * PUSH_SPEED * ship_share
	if not _keeps_path(enemy) and enemy_share > 0.0: enemy.velocity = Vector2(enemy.get("velocity", Vector2.ZERO)) - normal * PUSH_SPEED * enemy_share * 1.5

func note_damage(amount: float) -> void:
	if amount <= 0.0: return
	damage_book[dmg_source] = float(damage_book.get(dmg_source, 0.0)) + amount

## Whether the shield bubble is up (it has points and is not waiting to come back).
func shield_up() -> bool:
	return shield > 0.0 and shield_lock <= 0.0

## The centre of what hostile shots hit: the bubble's while the shield holds, else the ship's.
func hit_center() -> Vector2:
	return player

## The radius of what hostile shots hit: the bubble while the shield holds, else the hull.
func hit_radius() -> float:
	return HULL_HIT * HULL_DRAW * ship_scale
## The shield bubble as drawn (2026-10-28 user: too small, different for every ship, the 타이탄's off centre). Measured from each
## ship's picture (the smallest circle holding the whole hull: its centre ahead of the ship's point, its radius), in picture units; the
## hitbox itself stays the hull's at the ship's point.
const SHIELD_LOOK := {"orion": [7.2, 28.5], "flare": [8.5, 27.3], "splitter": [8.3, 29.1], "titan": [11.0, 31.0], "swift": [7.9, 27.8], "piercer": [8.4, 27.4]} # smallest circle holding every hull pixel (wing and nose tips too)
const SHIELD_MARGIN := 1.08 # a little room round the outermost tip
const SHIELD_SCALE := 2.3 # kept for the hit ripple's direction scale

func shield_draw_center() -> Vector2:
	var look: Array = SHIELD_LOOK.get(ship_id, [6.0, 24.0])
	var facing := aim.normalized() if aim.length_squared() > 0.0 else Vector2.UP
	return player + facing * float(look[0]) * HULL_DRAW * ship_scale

func shield_draw_radius() -> float:
	var look: Array = SHIELD_LOOK.get(ship_id, [6.0, 24.0])
	return float(look[1]) * HULL_DRAW * ship_scale * SHIELD_MARGIN

## The stamina ceiling: three cells, plus one per rank of the special card that adds a dash.
func meta_trait(key: String) -> float:
	return float(meta_mods.get(key, 0.0))

func max_stamina() -> float:
	return STAMINA_MAX + CELL * stat("special_dash") + (CELL if StartUpgrades.active(self, "su_swift_cruise") else 0.0) + CELL * float(ship_module.bonus_cells() if ship_module != null else 0) + CELL * meta_trait("bonus_dash_cells") # 가속 항행 / 기체 레벨 특성: +1 cell

## Q: a dash costing one cell of stamina, no cooldown. It goes the way the player is steering (keys, the
## click destination, or else toward the mouse). Returns whether it happened.
func try_dash(movement: Vector2, mouse: Vector2) -> bool:
	if over or dying or paused or pilot0_downed or ult_rewind > 0.0 or ice_stasis > 0.0 or dash_time > 0.0 or stamina < DASH_COST - 0.001: return false
	if ship_module != null and ship_module.block_dash(): return false
	var direction := movement
	if direction.length_squared() < 0.01 and destination != Vector2.INF: direction = player.direction_to(destination)
	if direction.length_squared() < 0.01 and player.distance_to(mouse) > 8.0: direction = player.direction_to(mouse)
	if direction.length_squared() < 0.0001: direction = aim
	if direction.length_squared() < 0.0001: return false
	stamina -= DASH_COST
	dashes += 1
	dash_dir = direction.normalized()
	dash_time = DASH_TIME * StartUpgrades.value(self, "su_swift_cruise", "dash_reach", 1.0)
	dash_serial += 1
	if stat("perk_dash") > 0: invincible = maxf(invincible, DASH_TIME + 0.15)
	if meta_trait("dash_atk") > 0.0: dash_atk_timer = 2.0
	var before_dash := player
	if ship_module != null: ship_module.on_dash(dash_dir)
	try_dash_parry(before_dash, player)
	event.emit("dash")
	return true

## P4-05 [DIFF-IMP-FINAL-INVULN]: Universal dash-parry usable by ALL 14 ships (including Phantom blink & Swift parry).
## Reflecting a pink parryable boss orb shatters `imp_invuln`, deals 6% max HP, opens a 3.5s weak window, and refunds 1 dash cell.
func try_dash_parry(from_pos: Vector2, to_pos: Vector2) -> int:
	if hostile.is_empty(): return 0
	var parried := 0
	for shot: Dictionary in hostile.duplicate():
		if not bool(shot.get("parryable", false)): continue
		var sp := Vector2(shot.pos)
		var reach := hit_radius() + float(shot.get("radius", 16.0)) + 38.0
		var near := Geometry2D.get_closest_point_to_segment(sp, from_pos, to_pos)
		if near.distance_to(sp) > reach: continue
		hostile.erase(shot)
		parried += 1
		invincible = maxf(invincible, 0.35)
		stamina = minf(max_stamina(), stamina + DASH_COST)
		feedback.emit("phase", sp)
		effect.emit("blast", sp, Vector2.ZERO, 90.0)
		shake.emit(7.0, 0.2)
		event.emit("shield_break")
		var boss := BossSpecial.owner(self, int(shot.get("owner", 0)))
		if not boss.is_empty():
			boss.imp_invuln = 0.0
			boss.weak = maxf(float(boss.get("weak", 0.0)), 3.5)
			var counter_dmg := float(boss.max_hp) * 0.06
			Effects.hit(self, "main", boss, counter_dmg, false, true, "parry")
			effect.emit("boss_phase", boss.pos, Vector2.ZERO, float(boss.radius) * 1.9)
	return parried

func spawn_enemy(at: Vector2 = Vector2.INF, kind: int = -1, allow_infected: bool = false) -> Dictionary:
	uid += 1
	if kind < 0:
		if at != Vector2.INF: kind = 0
		else:
			kind = EnemyCombat.roll_kind(self)
	var infected_spawn := allow_infected and _roll_infected_spawn()
	# Infection is a replacement roll over every ordinary spawn. If the base
	# roll selected a non-skill body, replace it with a skill-bearing kind.
	if infected_spawn and kind not in INFECTED_KINDS:
		kind = INFECTED_KINDS[rng.randi_range(0, INFECTED_KINDS.size() - 1)]
	if at == Vector2.INF:
		match rng.randi_range(0, 3):
			0: at = Vector2(-45, rng.randf_range(100, 680))
			1: at = Vector2(1325, rng.randf_range(100, 680))
			2: at = Vector2(rng.randf_range(30, 1250), -45)
			3: at = Vector2(rng.randf_range(30, 1250), 765)
	var meteor: Dictionary = meteors[kind]
	var is_boss := kind in BossFlow.KINDS
	var size_factor := 1.0 if is_boss else rng.randf_range(0.8, 1.2)
	var health_scale := threat(0.18)
	var health := float(meteor.hp) * size_factor * health_scale * (1.25 if kind == 15 else 1.0)
	if is_boss: health *= 1.5
	elif kind != 26: health *= float(Difficulty.value(self, "enemy_hp"))
	# User rule 2026-10-16: round, fixed boss health - 3000 for the mid boss, 15000 for the final boss.
	if kind == 13: health = BossFlow.MID_BOSS_HEALTH * float(Difficulty.value(self, "boss_hp"))
	elif kind == 14: health = BossFlow.FINAL_BOSS_HEALTH * float(Difficulty.value(self, "boss_hp"))
	# Its health against the catalog value, for the kill score (P5-01): size × time growth × difficulty.
	var nominal_health := float(meteor.hp) * (1.25 if kind == 15 else 1.0)
	if kind == 13: nominal_health = BossFlow.MID_BOSS_HEALTH
	elif kind == 14: nominal_health = BossFlow.FINAL_BOSS_HEALTH
	var health_ratio := health / nominal_health if nominal_health > 0.0 else 1.0
	var speed_scale := 1 + elapsed / 500 if elapsed <= 300 else 1.6 + (elapsed - 300) / 250
	var speed_variation := 1.0 if is_boss else rng.randf_range(0.8,1.2)
	var enemy := {"id": uid, "kind": kind, "pos": at, "velocity": Vector2.ZERO, "hp": health, "max_hp": health, "radius": float(meteor.radius) * size_factor, "speed": float(meteor.speed) * 1.65 * speed_scale * 0.56 * speed_variation, "rotation": rng.randf() * TAU, "attack": rng.randf_range(0.8,1.6)}
	enemy.age = 0.0
	enemy.difficulty_scale = health_scale
	# Made inside the map (hatchlings, summons, tests): it has already come in (the enter-first rule is for spawns at the edge).
	var area := play_rect()
	var margin: float = float(enemy.radius) * 0.6
	if Rect2(area.position + Vector2(margin, margin), area.size - Vector2(margin, margin) * 2.0).has_point(at): enemy.entered = true
	if not is_boss:
		enemy.speed = float(enemy.speed) * float(Difficulty.value(self, "speed"))
		enemy.damage_scale = float(Difficulty.value(self, "enemy_damage"))
		# The movement speed above already reaches the charge through speed_factor, so the charge takes only what is left:
		# 어려움 charges at x1.25, not 1.15 x 1.25 = 1.44 (P4-01, MASTER_PLAN_V2 3-2 #43).
		enemy.dash_speed_mult = float(Difficulty.value(self, "dash_speed")) / float(Difficulty.value(self, "speed"))
		enemy.dash_time_mult = float(Difficulty.value(self, "dash_reach")) / float(Difficulty.value(self, "dash_speed"))
	# Derive the same random speed factor used by spawn; dash speed has no time scale.
	SpecialEnemies.initialize(enemy,float(enemy.speed)/(float(meteor.speed)*1.65*speed_scale))
	if not is_boss: SpecialEnemies.apply_difficulty(self, enemy)
	if is_boss: BossFlow.initialize(enemy)
	if kind == 23:
		var satellite_health := 55.0*threat(0.18)
		enemy.satellites = []
		for plate in 3 + int(Difficulty.kind_value(self, "plate_extra")): enemy.satellites.append(satellite_health) # 3, more on 어려움 / 불가능 (P4-01)
	if kind == 26:
		# User request 2026-10-15: a fixed 100,000 hp (scaled by the difficulty since 2026-12-11).
		enemy.hp = 100000.0 * float(Difficulty.value(self, "cutter_hp"))
		enemy.max_hp = enemy.hp
		health_ratio = float(Difficulty.value(self, "cutter_hp"))
		SpecialEnemies.prepare_rush(self,enemy)
	if kind in EnemyCombat.KINDS:
		enemy.attack = rng.randf_range(0.8, 1.6)
		enemy.screen_time = 0.0
	if kind == 24:
		enemy.treasure_lifetime = rng.randf_range(7.0, 9.0)
		enemy.velocity = at.direction_to(Vector2(1280, 720) - at) * enemy.speed
	if infected_spawn:
		enemy.infected = true
		enemy.max_hp = float(enemy.max_hp) * INFECTED_HEALTH * float(Difficulty.value(self, "infected_hp"))
		enemy.hp = enemy.max_hp
		enemy.speed = float(enemy.speed) * INFECTED_SPEED
		enemy.radius = float(enemy.radius) * INFECTED_SIZE
		enemy.damage_scale = INFECTED_DAMAGE * float(Difficulty.value(self, "enemy_damage"))
		SpecialEnemies.apply_infected(enemy)
		if int(enemy.kind) in [15, 20]: enemy.speed = float(enemy.speed) * 0.75 # infected 블랙홀 / 혜성 25% slower (2026-10-30)
		event.emit("infected_rift_form")
	if coop_pilots > 1:
		# 협동 (P12-02, 3-2 #50): tougher per extra pilot. The kill score keeps the one-pilot ratio (note_spawn below).
		var coop_scale := CoopRules.hp_scale(coop_pilots)
		enemy.hp = float(enemy.hp) * coop_scale
		enemy.max_hp = float(enemy.max_hp) * coop_scale
		if match_mode == "versus":
			var vs_hp := VersusRules.escalation_hp_scale(elapsed)
			var vs_dmg := VersusRules.escalation_damage_scale(elapsed)
			enemy.hp = float(enemy.hp) * vs_hp
			enemy.max_hp = float(enemy.max_hp) * vs_hp
			enemy.damage_scale = float(enemy.get("damage_scale", 1.0)) * vs_dmg
	ScoreRules.note_spawn(self, enemy, health_ratio)
	Rifts.on_spawn(self, enemy)
	enemies.append(enemy)
	# The infected system can set this flag before appending or emit the rift cue
	# while staging its portal; keeping the hook here avoids coupling audio to its AI.
	if bool(enemy.get("infected", false)): event.emit("infected_emerge")
	return enemy

func infected_count() -> int:
	var count := 0
	for enemy: Dictionary in enemies:
		if enemy.hp > 0.0 and bool(enemy.get("infected", false)): count += 1
	return count

func _roll_infected_spawn() -> bool:
	if not bool(Difficulty.value(self, "infected")): return false
	# 감염 급증 rift (P6-02): an extra roll, before the final boss too, under the same cap.
	if Rifts.surge_roll(self): return true
	# 불가능: infected meteors from the start (after the first half minute); otherwise only after the final boss.
	if bool(Difficulty.value(self, "infected_early")):
		if elapsed < 30.0: return false
	elif final_boss_defeated_at < 0.0 or elapsed < final_boss_defeated_at + INFECTED_SPAWN_GRACE: return false
	if infected_count() >= INFECTED_CAP: return false
	var chosen: bool = infected_misses >= INFECTED_PITY - 1 or rng.randf() < infected_chance()
	if chosen:
		infected_misses = 0
		return true
	infected_misses += 1
	return false

## Infected enemies do not use spacing/orbit AI between their skill actions:
## they bear straight down on the player. Teleports and active dash/laser
## sequences keep their authored movement.
func _infected_chase(enemy: Dictionary, dt: float) -> void:
	if not bool(enemy.get("infected", false)) or dt <= 0.0: return
	if float(enemy.get("warning", 0.0)) > 0.0 or float(enemy.get("dash", 0.0)) > 0.0 or float(enemy.get("laser", 0.0)) > 0.0: return
	if String(enemy.get("rush_stage", "")) == "dash": return
	var from: Vector2 = enemy.previous_pos
	# A teleport or other authored displacement is never overwritten.
	if from.distance_to(enemy.pos) > float(enemy.speed) * dt * 2.0 + 8.0: return
	# 0.8 of its speed, near the plain chase (0.7): at the full speed it overrode that factor and an infected black hole ran
	# about 1.86x a plain one (2026-12-11).
	var desired := from.direction_to(nearest_pilot_pos(from)) * float(enemy.speed) * 0.8
	enemy.pos = from + desired * dt
	enemy.velocity = desired

static func is_minion(enemy: Dictionary) -> bool:
	return enemy.get("summoned",false) or enemy.get("hatchling",false)

func minion_count() -> int:
	var count := 0
	for enemy: Dictionary in enemies:
		if is_minion(enemy): count += 1
	return count

func has_spawn_slot() -> bool:
	# Minions do not use ordinary slots.
	return not BossFlow.fighting(self) and boss_waiting == 0 and enemies.size()-minion_count() < ORDINARY_CAP + Rifts.extra_cap(self)

## Room for one more summoned or hatched minion (warnings about to become one count too).
func has_minion_slot() -> bool:
	return minion_count() + temporal_summons.size() < MINION_CAP

func queue_temporal_summon(at: Vector2, mini: bool = false) -> void:
	# User rule (2026-10-12): every hit summons; the 10 s lifetime bounds the crowd. `mini`: from an infected shot (2026-10-29).
	if BossFlow.fighting(self) or not has_minion_slot(): return
	temporal_summons.append({"pos":at.clamp(BOUNDS.position,BOUNDS.end),"life":0.8,"duration":0.8,"mini":mini})
	effect.emit("temporal_warning",at,Vector2.ZERO,42)

## Whether hurt(amount, lethal) now would take the last health, before any revive -- hurt()'s own order, changing nothing (오라클's
## 예지 회피 asks before a shot lands).
func would_kill(amount: float, lethal: bool = false) -> bool:
	if over or dying or pilot0_downed or amount <= 0: return false
	if ice_stasis > 0.0 or parry_time > 0.0 or ult_fortress > 0.0 or invincible > 0: return false
	if is_inf(amount): amount = max_hp + maxf(0.0, shield) + 1.0
	amount = ShipKits.focus_guard(self, amount)
	if ult_guard > 0.0: amount *= 0.5
	if phase_charges > 0: return false
	if shield > 0 and shield_lock <= 0 and not lethal: return false
	amount *= Synergy.hp_hit_factor(self)
	if lethal: amount = maxf(amount, hp)
	if tutorial_safe: return false
	return amount >= hp

## `lethal` (the 절단자): the shield cannot take it; only invincibility, an invincible dash or a 무적 charge stops it.
func hurt(amount: float, lethal: bool = false, attacker_id: int = 0) -> void:
	var src_id: int = attacker_id if attacker_id != 0 else last_attacker_id
	last_attacker_id = 0
	if over or dying or pilot0_downed or amount <= 0: return
	if ice_stasis > 0.0: return # 순간 동결: inside the ice nothing hurts the ship (SwiftKit)
	# A boundless hit (infected 레이저/저격, INF) is no bigger than all the ship has: the shield still stops it once, and nothing
	# downstream (stored fortress power, records) sees infinity (2026-10-30).
	# 철벽 요새 catching a boundless hit (infected 레이저 / 저격) stores the full 1000% at once (2026-10-30 user).
	if is_inf(amount) and ult_fortress > 0.0:
		ult_absorbed = maxf(ult_absorbed, Ultimates.FORTRESS_CAP * max_hp)
		return
	if is_inf(amount): amount = max_hp + maxf(0.0, shield) + 1.0
	if parry_time > 0.0:
		# 패링's window blocks almost any hit (lasers, zones, bodies too; only shots are returned).
		parry_landed = true
		feedback.emit("phase", player)
		return
	if ult_fortress > 0.0:
		ult_absorbed += amount * Ultimates.FORTRESS_STORE_MULTIPLIER # blocked damage becomes 250% stored release power
		return
	if invincible > 0: return
	if ship_module != null and not lethal and ship_module.absorb_hit(amount): return
	amount = ShipKits.focus_guard(self, amount) # 완벽주의자: the first hit in focus is halved
	if ult_guard > 0.0: amount *= 0.5 # 재정비
	if ship_module != null and not lethal: amount *= ship_module.on_damage_taken_scale()
	if not lethal:
		var meta_dr := clampf(float(meta_mods.get("dmg_reduce", 0.0)), 0.0, 0.5)
		if meta_dr > 0.0: amount *= 1.0 - meta_dr
		# Anti-facetank floor on Nightmare (8%) and Impossible (14%): maxed meta HP/Shield cannot brute-force hits without dodging/parrying.
		var min_pct := float(Difficulty.value(self, "min_hit_pct"))
		if min_pct > 0.0:
			amount = maxf(amount, (maxf(1.0, max_hp) + maxf(0.0, stat("shield"))) * min_pct)
	if phase_charges > 0:
		phase_charges -= 1
		phase_blocks += 1
		invincible = 0.25
		feedback.emit("phase", player)
		return
	if shield > 0 and shield_lock <= 0 and not lethal:
		var absorbed := minf(shield, amount)
		player_hurt.emit(player, amount, true, absorbed)
		shield_absorbed += absorbed
		if ship_module != null: ship_module.on_shield_absorbed(absorbed)
		hits_taken += 1
		if ship_module != null: ship_module.on_player_hit(amount)
		if is_multi_pilot(): CoopRules.add(coop_tally, 0, "hits_taken", 1.0)
		ShipKits.on_hurt(self)
		shield = maxf(0, shield - amount)
		invincible = 0.28 + stat("barrier_invuln")
		shake.emit(2.0, 0.12)
		if shield <= 0:
			var lock_scale := meta_trait("shield_lock_scale")
			shield_lock = Synergy.shield_lock_time(self) * (lock_scale if lock_scale > 0.0 else 1.0)
			event.emit("shield_break")
			Synergy.on_shield_break(self)
			if ship_module != null: ship_module.on_shield_break()
			# 비상 요새: the shield breaking from 1+ to 0 starts a 1.0 s fortress (once per break).
			if StartUpgrades.active(self, "su_titan_emergency") and ult_fortress <= 0.0:
				ult_fortress = StartUpgrades.value(self, "su_titan_emergency", "fortress_time", 0.0)
				ult_absorbed = 0.0
				fortress_half = true
				event.emit("ultimate_titan")
		feedback.emit("shield_break" if shield <= 0 else "shield", player)
		return
	amount *= Synergy.hp_hit_factor(self)
	if lethal: amount = maxf(amount, hp)
	var hp_dmg := amount
	if not lethal and overhealth > 0.0:
		var oh_soaked := minf(overhealth, hp_dmg)
		overhealth -= oh_soaked
		hp_dmg -= oh_soaked
	shake.emit(5.0, 0.25)
	player_hurt.emit(player, amount, false, minf(amount, hp + overhealth)) # health can only lose what it has (999 on 100 health shows 100)
	hp = maxf(1.0 if tutorial_safe else 0.0, hp - hp_dmg)
	ShipKits.on_hurt(self)
	invincible = 1.0 + stat("hurt_invuln")
	damage_taken += amount
	hits_taken += 1
	if ship_module != null: ship_module.on_player_hit(amount)
	if is_multi_pilot(): CoopRules.add(coop_tally, 0, "hits_taken", 1.0)
	# Source hurt(): only an HP hit with a live combo spends a guard; shield and
	# phase blocks return above and never reach this point.
	if combo > 0 and combo_guards > 0:
		combo_guards -= 1
		feedback.emit("combo_safe", player)
	elif combo > 0:
		combo_breaks += 1
		combo = 0
	feedback.emit("hurt", player)
	event.emit("hit")
	if hp <= 0:
		if ship_module != null and ship_module.on_fatal_hit(src_id, amount): return
		if SwiftKit.stasis_save(self): return # 순간 동결
		if ship_module != null and ship_module.save_from_death(): return
		if stat("perk_lastword") > 0 and not last_word_used:
			# 최후의 반격: the fatal hit is held off, the shots vanish and a big blast goes off. Raised 2026-10-23: back to 50% health and
			# a 40x blast. It works once a run (last_word_used); last_word_ready_at / LAST_WORD_RECHARGE are kept for the reuse rule the
			# user has not settled yet (MASTER_PLAN_V2 3-2 #2: whether every revive recharges every 120 s).
			last_word_used = true
			last_word_ready_at = elapsed + LAST_WORD_RECHARGE
			hp = maxf(1.0, max_hp * 0.5)
			hostile.clear()
			_revived()
			for enemy: Dictionary in enemies:
				if enemy.hp > 0 and player.distance_to(enemy.pos) < 520.0 + enemy.radius: Effects.hit(self, "perk_lastword", enemy, attack_damage() * 40.0, true, true, "blast")
			Effects.visual(self, "judgment", player, 500)
			return
		if stat("revive") > 0:
			stats.revive = stat("revive") - 1
			hp = max_hp
			_revived()
		elif is_multi_pilot():
			pilot0_downed = true
			hp = 0.0
			pilots[0].downed = true
			pilots[0].hp = 0.0
			pilots[0].revive_progress = 0.0
			feedback.emit("death", player)
			_check_team_wipe()
		else: start_death()

## Coming back from a fatal hit (부활 cards, 최후의 반격), whatever dealt it -- a 차원 추격자 too (2026-12-11 user): one second of
## invulnerability (3 s until then), the meteors around thrown back, and a burst of light on the ship.
const REVIVE_INVULN := 1.0
const REVIVE_PUSH_REACH := 340.0
const REVIVE_PUSH_POWER := 1300.0
const STUN_SLIDE_BRAKE := 6.0 # a hard-stunned meteor's slide on the revive's throw (비상 방전, stun_slide) dies away this fast
## Every revive pushes (MASTER_PLAN_V2 P1-04, user: "부활할 때 주위 적을 밀어줘"); `push` false is kept for a caller that must not.
## The invulnerability is exactly REVIVE_INVULN s: the fatal hit's own (1 s + 피격 무적 cards) does not carry over.
func _revived(push: bool = true) -> void:
	invincible = REVIVE_INVULN
	if push: SpecialEnemies.MeteorShove.shove(self, player, REVIVE_PUSH_REACH, REVIVE_PUSH_POWER, {}, false)
	effect.emit("revive_burst", player, Vector2.ZERO, REVIVE_PUSH_REACH)
	shake.emit(9.0, 0.4)
	feedback.emit("revive", player)

func is_solo_mode() -> bool:
	return match_mode != "versus" and match_mode != "coop" and not is_multi_pilot()

func total_continue_revives() -> int:
	return (1 if ad_revive_used else 0) + gem_revives_used

func can_offer_continue() -> bool:
	return allow_continue_prompt and is_solo_mode() and not revive_prompt_open and total_continue_revives() < 1

func can_ad_revive() -> bool:
	return is_solo_mode() and total_continue_revives() < 1

func revive_from_death(kind: String = "gem") -> bool:
	if over or not is_solo_mode() or total_continue_revives() >= 1: return false
	if kind == "ad":
		if ad_revive_used: return false
		ad_revive_used = true
	else:
		gem_revives_used += 1
	dying = false
	revive_prompt_open = false
	paused = false
	death_timer = 0.0
	hp = max_hp
	shield_lock = 0.0
	shield = stat("shield")
	stamina = max_stamina()
	player_burn_ticks = 0
	player_burn_timer = 0.0
	hostile.clear()
	boss_shots.clear()
	_revived(true)
	invincible = maxf(invincible, 3.5) # generous post-revive invulnerability even at 2x/3x speed
	return true

func decline_revive() -> void:
	revive_prompt_open = false
	paused = false
	finish()

func start_death() -> void:
	# Source start_death(): the result is settled DEATH_DURATION later by advance_frame.
	if dying or over: return
	ice_stasis = 0.0
	hp = 0
	dying = true
	death_timer = DEATH_DURATION
	death_pos = player
	combo = 0 # Cleared even when a combo guard was just spent.
	destination = Vector2.INF
	feedback.emit("death", player)
	shake.emit(11.0, 1.0)
	event.emit("kill")

## Side offset of the outer muzzles (the 스플리터's twin barrels sit 9 px either side of its line).
const MUZZLE_SIDE := 9.0
## Below this distance, or when the target is not ahead of a muzzle, shots fly straight along the aim.
const CONVERGE_MIN := 48.0
const OVERCHARGE_GAP := 6.0 # 과충전's bundle: the shots at most this far apart across the nose

## One volley of the main gun at `target`, every shot at `factor` of its damage.
## Aim (user request 2026-10-20): the shots leave from side-by-side muzzles and the middle ones are
## aimed at the target's position at the moment of firing, so they meet on it instead of passing on
## both sides; an odd count keeps one shot on the centre line. Shots beyond the middle pair keep the
## usual 0.12 rad fan outward from there, so multishot spreads as before (no extra hits are given).
## The flame's reach: as far as the kit's flame flies (speed x life), about 270 px.
func flame_reach() -> float:
	var kit: Dictionary = ShipKits.weapon("flare")
	return 304.75 * velocity_scale() * float(kit.speed) * float(kit.life) * (Ultimates.FIRE_REACH if ult_fire > 0.0 else 1.0) * (float(ship_module.flame_reach_factor()) if ship_module != null else 1.0)

## The cone's half angle: 30 degrees, 15 more each side during 태양 폭발.
func flame_half_angle() -> float:
	var widen: float = 1.30 if meta_trait("mech_2") > 0.0 else 1.0
	return FLAME_HALF_ANGLE * widen + (Ultimates.FIRE_WIDEN if ult_fire > 0.0 else 0.0)

## Damage a second of the stream on one enemy: four of the old five tongues' worth at the fire rate (the stream never misses inside).
func flame_dps() -> float:
	var kit: Dictionary = ShipKits.weapon("flare")
	var rate := 2.0 * rate_scale() * Synergy.crisis_rate(self) * Synergy.focus_rate_factor(self) * float(kit.rate) * ShipKits.rate_factor(self)
	if ult_fire > 0.0 and StartUpgrades.active(self, "su_flare_ring"): rate *= Ultimates.FIRE_RING_DAMAGE # 태양 폭발 with 전방위 화염
	var tongues: float = float(1 + int(stat("shots")) + int(kit.pellets)) * 0.8 # a stream lands more than flying tongues did
	return attack_damage() * float(kit.damage) * ShipKits.attack_factor(self) * tongues * rate * (1.0 + 0.7 * stat("double_tap"))

func flame_rate_factor() -> float:
	var kit: Dictionary = ShipKits.weapon("flare")
	return minf(3.0, rate_scale() * Synergy.crisis_rate(self) * Synergy.focus_rate_factor(self) * float(kit.rate) * ShipKits.rate_factor(self))

## One flame ray, split at the first wall when the reflection perk is active.
## The two segments always share the original range; reflecting never creates a
## second full-range cone, which previously produced the huge overlapping fan.
func flame_ray_segments(direction: Vector2) -> Array[Dictionary]:
	var ray := direction.normalized() if direction.length_squared() > 0.0 else Vector2.UP
	var reach := flame_reach()
	var result: Array[Dictionary] = []
	if stat("perk_laser") > 0.0:
		# 레이저 (2026-10-28 user): unlimited reach -- each ray runs to the wall, and with 벽 반사탄 on to the next wall.
		var wall_box := (bounce_box if bounce_box.has_area() else field).grow(-4.0)
		var first: Array = Synergy.ray_exit(wall_box, player, ray)
		var wall_at: Vector2 = player + ray * float(first[0])
		result.append({"from": player, "to": wall_at, "reflected": false})
		if stat("perk_bounce") > 0.0:
			var back := ray
			if bool(first[1]): back.x = -back.x
			else: back.y = -back.y
			var second: Array = Synergy.ray_exit(wall_box, wall_at, back)
			result.append({"from": wall_at, "to": wall_at + back * float(second[0]), "reflected": true})
		return result
	if stat("perk_bounce") <= 0.0:
		result.append({"from": player, "to": player + ray * reach, "reflected": false})
		return result
	var box := (bounce_box if bounce_box.has_area() else field).grow(-4.0)
	var tx := INF if absf(ray.x) < 0.0001 else ((box.end.x if ray.x > 0.0 else box.position.x) - player.x) / ray.x
	var ty := INF if absf(ray.y) < 0.0001 else ((box.end.y if ray.y > 0.0 else box.position.y) - player.y) / ray.y
	var travel := minf(tx if tx > 0.0 else INF, ty if ty > 0.0 else INF)
	if travel >= reach or is_inf(travel):
		result.append({"from": player, "to": player + ray * reach, "reflected": false})
		return result
	var wall := player + ray * travel
	var reflected := ray
	if tx < ty: reflected.x *= -1.0
	else: reflected.y *= -1.0
	result.append({"from": player, "to": wall, "reflected": false})
	result.append({"from": wall, "to": wall + reflected * (reach - travel), "reflected": true})
	return result

## The visual laser fan and its hit test use the exact same five-degree rays.
func flame_fan_directions() -> Array[Vector2]:
	var facing := aim.normalized() if aim.length_squared() > 0.0 else Vector2.UP
	var half := PI if StartUpgrades.active(self, "su_flare_ring") else flame_half_angle()
	# 레이저: one ray every 10 degrees (user 2026-10-28; was 5); the reflected flame sheet keeps 5-degree samples.
	var count := maxi(1, ceili(half * 2.0 / deg_to_rad(10.0 if stat("perk_laser") > 0.0 else 5.0)))
	var directions: Array[Vector2] = []
	for index in count + (0 if half >= PI else 1):
		var fraction := float(index) / float(count)
		directions.append(facing.rotated(lerpf(-half, half, fraction)))
	return directions

func flame_reflection() -> Dictionary:
	var direction := aim.normalized() if aim.length_squared() > 0.0 else Vector2.UP
	var segments := flame_ray_segments(direction)
	if segments.size() < 2: return {}
	var reflected: Dictionary = segments[1]
	return {"wall": reflected.from, "direction": Vector2(reflected.from).direction_to(reflected.to), "reach": Vector2(reflected.from).distance_to(reflected.to)}

func _flame_segment_covers(segment: Dictionary, at: Vector2, radius: float) -> bool:
	var start: Vector2 = segment.from
	var finish: Vector2 = segment.to
	var delta := finish - start
	if delta.length_squared() <= 0.0001: return start.distance_to(at) <= radius
	var along := clampf((at - start).dot(delta) / delta.length_squared(), 0.0, 1.0)
	return (start + delta * along).distance_to(at) <= radius + 3.0

func flame_laser_hits(at: Vector2, radius: float) -> Dictionary:
	return flame_segment_hits(flame_fan_segments(), at, radius)

## Reflection/laser rays are invariant during one damage tick. Build them once and share them across every candidate.
func flame_fan_segments() -> Array:
	var rays: Array = []
	for direction in flame_fan_directions(): rays.append(flame_ray_segments(direction))
	return rays

func flame_segment_hits(rays_cache: Array, at: Vector2, radius: float) -> Dictionary:
	var direct := false
	var reflected := false
	var rays := 0
	for segments: Array in rays_cache:
		var touched := false
		for segment: Dictionary in segments:
			if not _flame_segment_covers(segment, at, radius): continue
			touched = true
			if bool(segment.reflected): reflected = true
			else: direct = true
		if touched: rays += 1
	return {"direct": direct, "reflected": reflected, "rays": rays}

## 레이저 per-ray damage (2026-10-28 user: each ray adds damage, balanced): the first ray counts fully, each further ray on the
## same enemy +25%, at most 2x. Rays are 5 degrees apart, so a big or close enemy takes several; an unbounded sum made a
## point-blank boss take ten rays' worth.
const LASER_RAY_STEP := 0.25
const LASER_RAY_MAX := 2.0
static func laser_ray_factor(rays: int) -> float:
	return minf(LASER_RAY_MAX, 1.0 + LASER_RAY_STEP * float(maxi(0, rays - 1)))

func flame_reflected_covers(at: Vector2, radius: float) -> bool:
	for segments: Array in flame_fan_segments():
		if segments.size() >= 2 and _flame_segment_covers(segments[1], at, radius): return true
	return false

func flame_covers(at: Vector2, radius: float) -> bool:
	if ship_module != null and ship_module.breath_on(): return ship_module.breath_covers(at, radius) # 용의 숨결's jet
	var offset := at - player
	if offset.length() - radius > flame_reach(): return false
	if StartUpgrades.active(self, "su_flare_ring"): return true
	var facing := aim if aim.length_squared() > 0.0 else Vector2.UP
	if absf(facing.angle_to(offset)) > flame_half_angle() + atan2(radius, maxf(1.0, offset.length())): return false
	# Stop the primary flame at the wall instead of burning through it underneath
	# the reflected graphics.
	return _flame_segment_covers(flame_ray_segments(offset)[0], at, radius)

func _flamethrower(dt: float) -> void:
	# The picture: puffs born at the nozzle drift out to the reach and fade; a capped pool, fewer on the low graphics levels.
	for puff_index in range(flame_puffs.size() - 1, -1, -1):
		var puff: Dictionary = flame_puffs[puff_index]
		puff.age = float(puff.age) + dt
		var edge: Rect2 = (bounce_box if bounce_box.has_area() else field).grow(-4.0)
		var next: Vector2 = Vector2(puff.pos) + Vector2(puff.vel) * dt
		if stat("perk_bounce") > 0.0 and not bool(puff.get("bounced", false)):
			if next.x < edge.position.x or next.x > edge.end.x:
				puff.vel.x *= -1.0; puff.bounced = true
			if next.y < edge.position.y or next.y > edge.end.y:
				puff.vel.y *= -1.0; puff.bounced = true
		if bool(puff.get("returning", false)) and not bool(puff.get("turned", false)) and float(puff.age) >= FLAME_PUFF_LIFE:
			puff.turned = true; puff.return_age = 0.0
			puff.vel = Vector2(puff.pos).direction_to(player) * Vector2(puff.vel).length()
		if bool(puff.get("turned", false)):
			puff.return_age = float(puff.get("return_age", 0.0)) + dt
			var step := Vector2(puff.vel).length() * dt
			puff.vel = Vector2(puff.pos).direction_to(player) * Vector2(puff.vel).length()
			if Vector2(puff.pos).distance_to(player) <= step + 12.0:
				flame_puffs.remove_at(puff_index); continue
		puff.pos = Vector2(puff.pos) + Vector2(puff.vel) * dt
		if (not bool(puff.get("returning", false)) and float(puff.age) >= FLAME_PUFF_LIFE) or float(puff.get("return_age", 0.0)) >= FLAME_PUFF_LIFE * 2.0:
			flame_puffs.remove_at(puff_index)
	if not flame_on:
		flame_tick = 0.0
		return
	var ring: bool = StartUpgrades.active(self, "su_flare_ring")
	var laser_flame := stat("perk_laser") > 0.0
	if laser_flame:
		flame_puffs.clear()
		flame_recycle = 0
	else: flame_spawn += dt * (90.0 if ring else 32.0) * flame_rate_factor()
	var cap := 70 if ring else 36
	while not laser_flame and flame_spawn >= 1.0:
		flame_spawn -= 1.0
		var facing := aim if aim.length_squared() > 0.0 else Vector2.UP
		var direction := Vector2.from_angle(rng.randf() * TAU) if ring else facing.rotated(rng.randf_range(-flame_half_angle(), flame_half_angle()) * 0.9)
		if ship_module != null and ship_module.breath_on(): direction = ship_module.breath_puff_dir(facing, ring) # 용의 숨결: a jet
		var speed := flame_reach() / FLAME_PUFF_LIFE * rng.randf_range(0.85, 1.05)
		var values := {"pos": player + direction * 18.0, "vel": direction * speed + velocity * 0.4, "age": 0.0,
			"seed": rng.randf(), "returning": stat("perk_boomerang") > 0.0, "turned": false, "bounced": false, "return_age": 0.0}
		if flame_puffs.size() < cap:
			flame_puffs.append(values)
		else:
			# The visual pool is a ring buffer: high fire rate refreshes an existing puff instead of shifting the array and allocating
			# another dictionary every time. Damage remains the continuous-area calculation below.
			flame_recycle %= cap
			var recycled: Dictionary = flame_puffs[flame_recycle]
			recycled.clear()
			recycled.merge(values)
			flame_recycle = (flame_recycle + 1) % cap
	# The damage: steady ticks to everything inside.
	flame_tick += dt
	if flame_tick < FLAME_TICK: return
	var span := flame_tick
	flame_tick = 0.0
	var amount := flame_dps() * span
	var covered: Array[Dictionary] = []
	var can_reflect := stat("perk_bounce") > 0.0
	var shared_rays: Array = flame_fan_segments() if laser_flame or can_reflect else []
	var reach := flame_reach()
	for candidates: Array in [enemies, boss_cores]:
		for candidate: Dictionary in candidates:
			if candidate.hp <= 0: continue
			# Every finite segment remains inside the original reach, including a remaining-range wall bounce.
			# Reject distant enemies before testing the fan rays; laser flame reaches the walls and cannot use this bound.
			var broad_radius := reach + float(candidate.radius) + 3.0
			if not laser_flame and player.distance_squared_to(Vector2(candidate.pos)) > broad_radius * broad_radius: continue
			var candidate_hits: Dictionary = flame_segment_hits(shared_rays, candidate.pos, float(candidate.radius)) if laser_flame or can_reflect else {}
			var candidate_direct: bool = bool(candidate_hits.direct) if laser_flame else flame_covers(candidate.pos, float(candidate.radius))
			var candidate_reflected: bool = bool(candidate_hits.get("reflected", false)) if can_reflect or laser_flame else false
			if candidate_direct or candidate_reflected: covered.append({"enemy": candidate, "direct": candidate_direct, "reflected": candidate_reflected, "rays": int(candidate_hits.get("rays", 1)) if laser_flame else 1})
	var ring_factor := 1.0
	if ring: ring_factor += StartUpgrades.value(self, "su_flare_ring", "enemy_damage", 0.05) * float(covered.size())
	for entry: Dictionary in covered:
		var enemy: Dictionary = entry.enemy
		var direct: bool = bool(entry.direct)
		var reflected: bool = bool(entry.reflected)
		# Returning flame crosses the same path once more at full (100%) damage.
		# Laser is a perk bonus: the ordinary Flare DPS remains the baseline and the
		# perk's +30% is added on top instead of dividing that baseline among rays.
		# A wall-reflected segment retains the reflection perk's +50% modifier.
		var path_damage := amount * ring_factor * (1.3 if laser_flame else 1.0) * (2.0 if stat("perk_boomerang") > 0.0 else 1.0) * (float(ship_module.flame_factor()) if ship_module != null else 1.0)
		# A ring already covers every direction, so its reflected path overlaps the direct circle; reflected contact still earns the
		# perk's +50%. The cone keeps the old reflected-only rule to avoid double-rewarding an overlap.
		if reflected and (ring or not direct): path_damage *= 1.5
		if laser_flame: path_damage *= laser_ray_factor(int(entry.rays))
		var crit: bool = (ship_module != null and bool(ship_module.force_crit())) or rng.randf() < minf(1.0, 0.05 + stat("crit") + (float(ship_module.bonus_crit()) if ship_module != null else 0.0))
		var crit_extra: float = float(ship_module.bonus_crit_dmg()) if ship_module != null else 0.0
		var dealt: float = path_damage * ((2.0 + 0.01 * (stat("crit_dmg") + crit_extra)) if crit else 1.0)
		if int(enemy.id) < 0: BossSpecial.hit_core(self, enemy, dealt)
		else: Effects.impact(self, {"damage": dealt, "hit": {}, "src": "main", "velocity": player.direction_to(enemy.pos), "radius": 10.0, "crit": crit, "flame": true}, enemy)
	if ship_module != null: ship_module.on_flame_tick(span) # 불길 지대 lights the ground under the flame
	# The flame itself is a continuous loop in Run (2026-10-28 user: the repeated short cue broke up and was loud); the laser keeps its cue.
	if laser_flame: event.emit("laser")

## 전방위 화염: each ring grows from the ship to the cone's reach over its time and burns every enemy it passes, once.
func _step_flame_rings(dt: float) -> void:
	for ring_index in range(flame_rings.size() - 1, -1, -1):
		var ring: Dictionary = flame_rings[ring_index]
		var before: float = float(ring.r)
		ring.age = float(ring.age) + dt
		ring.r = float(ring.reach) * clampf(float(ring.age) / float(ring.time), 0.0, 1.0)
		for candidates: Array in [enemies, boss_cores]:
			for enemy: Dictionary in candidates:
				if enemy.hp <= 0 or (ring.hit as Dictionary).has(enemy.id): continue
				var d: float = player.distance_to(enemy.pos)
				if d - float(enemy.radius) <= float(ring.r) and d + float(enemy.radius) >= before - 30.0:
					ring.hit[enemy.id] = true
					var flame := {"damage": float(ring.damage), "hit": {}, "src": "main", "velocity": player.direction_to(enemy.pos), "radius": 10.0}
					if int(enemy.id) < 0: BossSpecial.hit_core(self, enemy, float(ring.damage))
					else: Effects.impact(self, flame, enemy)
		if float(ring.age) >= float(ring.time): flame_rings.remove_at(ring_index)

func barrel_stage() -> int:
	if int(owned.get("volley", 0)) > 0: return 3
	if int(owned.get("scatter", 0)) > 0: return 2
	if int(owned.get("double", 0)) > 0: return 1
	return 0

func barrel_bonus_shots() -> int:
	return [0, 1, 2, 4][barrel_stage()]

func barrel_damage_factor() -> float:
	return [1.0, 0.3, 0.5, 1.0][barrel_stage()]

func double_tap_damage_factor() -> float:
	return [1.0, 0.3, 0.5, 1.0][clampi(int(owned.get("line:double_tap", 0)), 0, 3)]

func _volley(target: Dictionary, factor: float, count_override: int = -1, count_cycle: bool = true, allow_special: bool = true) -> int:
	var kit: Dictionary = ShipKits.weapon(ship_id)
	var count := count_override
	if count < 0: count = mini(7, 1 + int(stat("shots")) + int(meta_trait("bonus_shots")) + (2 if active_buffs.has("triple") else 0)) + int(kit.pellets) + ShipKits.extra_shots(self)
	if allow_special and count_cycle and ShipKits.beam_volley(self):
		# 녹뢰 광선 (2026-10-24): this volley is the laser alone, not its shots.
		ShipKits.splitter_beam(self, attack_damage() * factor * float(kit.damage) * ShipKits.attack_factor(self))
		event.emit("laser") # every-fifth special beam has its own sound
		return count
	if allow_special: swift_attacks += 1
	var accel_pair: bool = allow_special and StartUpgrades.active(self, "su_swift_twin") and swift_attacks % 2 == 0
	if allow_special and StartUpgrades.active(self, "su_flare_ring"):
		# 전방위 화염: the cone becomes a ring of flame round the ship, same reach, same damage per enemy.
		var reach: float = 304.75 * velocity_scale() * float(kit.speed) * float(kit.life)
		flame_rings.append({"r": 0.0, "reach": reach, "time": StartUpgrades.value(self, "su_flare_ring", "ring_time", 0.4), "age": 0.0, "hit": {}, "damage": attack_damage() * factor * float(kit.damage) * ShipKits.attack_factor(self) * float(count) * 0.5})
		event.emit("flame_shoot")
		return count
	if ship_module != null and ship_module.volley(target, factor, count): return count # 스플리터's 레일건: one rail for the tap
	var shot_base := attack_damage() * factor * float(kit.damage) * ShipKits.attack_factor(self)
	var bullet_start := bullets.size()
	var side := aim.orthogonal()
	var centre := player + aim * 20
	var target_at: Vector2 = target.get("pos", centre + aim * 400.0)
	var near := centre.distance_to(target_at) < CONVERGE_MIN
	var charged_pull: bool = ship_module != null and ship_module.charged_pull()
	var barrel_added := mini(count, barrel_bonus_shots())
	var ordinary_count := count - barrel_added
	for i in count:
		var amount := attack_damage() * factor * float(kit.damage) * ShipKits.attack_factor(self)
		if i >= ordinary_count: amount *= barrel_damage_factor()
		# 번개 폭풍: 지속 중에는 주포와 주포에서 파생된 레이저/분신탄까지 모두 확정 치명타.
		var disrupt_cycle := allow_special and (shots_fired + 1) % int(StartUpgrades.find("su_orion_twin").disrupt_every) == 0
		var disrupt_shot := allow_special and StartUpgrades.active(self, "su_orion_twin") and kit_flag("twin_disrupt") and disrupt_cycle
		if disrupt_shot: amount *= StartUpgrades.value(self, "su_orion_twin", "damage_factor", 1.0)
		var crit: bool = disrupt_shot or (kit_flag("storm") and ult_storm > 0.0) or (ship_module != null and bool(ship_module.force_crit())) or rng.randf() < minf(1.0, 0.05 + stat("crit") + (float(ship_module.bonus_crit()) if ship_module != null else 0.0))
		if crit: amount *= 2.0 + 0.01 * (stat("crit_dmg") + (float(ship_module.bonus_crit_dmg()) if ship_module != null else 0.0))
		var place := float(i) - float(count - 1) / 2.0
		var origin := centre + side * clampf(place * 2.0, -1.0, 1.0) * MUZZLE_SIDE
		var fan := signf(place) * maxf(0.0, absf(place) - (0.5 if count % 2 == 0 else 0.0)) * 0.12 * float(kit.spread)
		if charged_pull:
			# 과충전: the pull's shots leave as a tight bundle across the nose (min(6, 30/(n-1)) px apart, no fan) and close on the
			# target (ShipModule.shaped aims each one); from two muzzles they would draw as two.
			origin = centre + side * place * minf(OVERCHARGE_GAP, 30.0 / maxf(1.0, float(count - 1)))
			fan = 0.0
		var heading := aim
		if not near and origin.direction_to(target_at).dot(aim) > 0.5: heading = origin.direction_to(target_at)
		if accel_pair:
			# 쌍열 가속탄 (2026-10-24): the plain shot down the middle plus two shots from the sides that start slow and speed up.
			_fire_main(origin, heading.rotated(fan), amount, int(target.id), crit, disrupt_shot)
			var up: Dictionary = StartUpgrades.find("su_swift_twin")
			for k in 2:
				fire_bullet(origin + side * (16.0 if k == 0 else -16.0), heading.rotated(fan), amount, int(target.id), false, crit)
				var shot: Dictionary = bullets[bullets.size() - 1]
				var top: float = Vector2(shot.velocity).length() * float(up.top_speed)
				shot.velocity = Vector2(shot.velocity) * float(up.start_speed)
				shot.accel = (top - Vector2(shot.velocity).length()) / float(up.ramp); shot.max_speed = top
				shot.accel_shot = true
		else:
			_fire_main(origin, heading.rotated(fan), amount, int(target.id), crit, disrupt_shot)
		if allow_special and stat("perk_mirror") > 0:
			var ghost := mirror_position()
			_fire_main(ghost, ghost.direction_to(target_at).rotated(fan), amount * 0.7, int(target.id), crit, disrupt_shot)
	if allow_special and count_cycle: ShipKits.splitter_beam(self, shot_base)
	var disrupt_sound := false
	for new_bullet: Dictionary in bullets.slice(bullet_start):
		if bool(new_bullet.get("disrupt", false)): disrupt_sound = true; break
	var shot_cue := "shoot"
	if disrupt_sound: shot_cue = "disrupt_shot"
	elif accel_pair: shot_cue = "swift_accel"
	elif kit_flag("burst_cue") and int(volleys) % (int(ship_module.burst_every()) if ship_module != null else 4) == 0: shot_cue = "splitter_burst" # 과충전: every 3rd
	elif stat("perk_rift_lance") > 0: shot_cue = "rift_lance" # 차원 창 (the laser's cue until it has its own)
	event.emit(shot_cue)
	if ship_module != null and allow_special and count_cycle: ship_module.on_volley_fired(target, factor, count)
	return count

## How much bigger the field is than the screen (1, or 1.5 for the evolved final boss).
func field_k() -> float:
	return field.size.x / SCREEN.size.x

## Where enemies can be aimed at and the HUD does not cover (the strip under the top bar left out).
func play_rect() -> Rect2:
	var k := field_k()
	return Rect2(field.position + Vector2(0, 78.0 * k), field.size - Vector2(0, 78.0 * k))

## Where the ship may go (BOUNDS scaled to the field).
## Where boss patterns aim (2026-10-24: they stopped at the old HUD strip, 78 px down, while the ship can fly to the top).
func attack_rect() -> Rect2:
	return player_bounds().grow(12.0)

func player_bounds() -> Rect2:
	var k := field_k()
	return Rect2(field.position + BOUNDS.position * k, BOUNDS.size * k)

## Shots outside this are gone (the source's -40..1320 by 50 above / 40 below, scaled).
func cull_rect() -> Rect2:
	return Rect2(field.position - Vector2(40, 50), field.size + Vector2(80, 90))

## Card fire rate (capped at +300%) times the ship's own rate and score-linked rate.
func rate_scale() -> float:
	return minf(4.0, 1.0 + stat("rate")) * (1.0 + ship_rate) * Sabotage.rate_factor(self) * Synergy.score_rate(self)

## Card move speed (capped at +120%) times the ship's own speed.
func speed_scale() -> float:
	return minf(2.2, 1.0 + stat("speed")) * (1.0 + ship_speed) * Sabotage.speed_factor(self)

## Card shot speed times the ship's own shot speed.
func velocity_scale() -> float:
	return (1.0 + stat("velocity")) * (1.0 + ship_velocity)

func attack_damage() -> float:
	# User request 2026-10-15: the base shot is 7 (was 10): a small meteor (12 hp) takes two hits and an ordinary
	# one (24 hp) four, instead of dying to one. Damage cards still scale it.
	# 2026-10-23: flat cards (`flat_damage`) raise the base shot itself before every % increase.
	var mod_atk: float = ship_module.attack_bonus_factor() if ship_module != null else 1.0
	var dash_atk_mult: float = (1.0 + meta_trait("dash_atk")) if dash_atk_timer > 0.0 else 1.0
	return (base_damage + stat("flat_damage")) * (1 + stat("damage")) * (1.0 + ship_damage) * (1.8 if stat("rage") > 0 and hp < max_hp * 0.4 else 1.0) * (2.0 if active_buffs.has("overcharge") else 1.0) * (1.3 if elapsed < parry_power_until else 1.0) * (1.0 + Hack.AMP_ATTACK if Hack.amp_on(self) else 1.0) * Synergy.attack_factor(self) * mod_atk * dash_atk_mult

## The ship's point-mirrored twin (거울 분신): the other side of the field's centre.
func mirror_position() -> Vector2:
	var bounds := player_bounds()
	return (bounds.position + bounds.end - player).clamp(bounds.position, bounds.end)

## One main-gun shot: a bullet, or a beam with the 레이저 perk (스위프트: 얼음 광선).
func _fire_main(at: Vector2, direction: Vector2, amount: float, target_id: int, crit: bool = false, force_disrupt: bool = false) -> void:
	# 2026-10-29 (user): 오리온 집중 교란's third shot stays its own shot under the laser perk (the beam had swallowed it).
	if Synergy.beam_weapon(stats) and not force_disrupt: Synergy.fire_beam(self, at, direction, amount, crit, force_disrupt)
	else: fire_bullet(at, direction, amount, target_id, false, crit, force_disrupt)

func fire_bullet(at: Vector2, direction: Vector2, amount: float, target_id: int = 0, drone: bool = false, crit: bool = false, force_disrupt: bool = false) -> void:
	if bullets.size() >= 180: return
	var shot_damage := amount * (1 + 0.35 * stat("plasma"))
	var bullet := {"pos": at, "velocity": direction * 304.75 * velocity_scale(), "damage": shot_damage, "return_damage": shot_damage, "radius": 4.0 * bullet_size_factor(), "pierce": int(stat("pierce")) + (3 if active_buffs.has("pierce") else 0), "hit": {}, "age": 0.0, "drone": drone, "crit": crit, "boomerang": stat("perk_boomerang") > 0 and not drone, "bounce_left": 1 if stat("perk_bounce") > 0 and not drone else 0, "launch_angle": direction.angle(), "target_id": target_id if stat("homing") > 0 else 0}
	for key: String in ["missile","cascade","incendiary","execute","knockback","rebound","shrapnel"]: bullet[key] = stat(key)
	bullet.aim_id = target_id # the enemy this shot was fired at (a ship module may lead it)
	if not drone:
		# The ship's own gun (ShipKits, 2026-10-22): speed, hitbox, reach, acceleration and look.
		var kit: Dictionary = ShipKits.weapon(ship_id)
		bullet.velocity = Vector2(bullet.velocity) * float(kit.speed)
		bullet.radius = float(kit.radius) * bullet_size_factor()
		if float(kit.life) > 0.0: bullet.life_max = float(kit.life)
		if float(kit.accel) > 0.0: bullet.accel = float(kit.accel); bullet.max_speed = float(kit.max_speed)
		if kit.has("falloff"):
			var reach_scale: float = ship_module.falloff_reach_factor() if ship_module != null else 1.0
			var base_falloff: Array = kit.falloff
			bullet.falloff = [float(base_falloff[0]) * reach_scale, float(base_falloff[1]) * reach_scale, float(base_falloff[2])]
			bullet.travel = 0.0
		if kit.has("pierce"): bullet.pierce = maxi(int(bullet.pierce), int(kit.pierce)) # 플레어's flame passes through
		# Piercer's built-in bounce and the wall-bounce perk are separate sources.
		# A Piercer that owns the perk therefore bounces twice, not max(1, 1) once.
		if int(kit.get("bounce", 0)) > 0: bullet.bounce_left = int(bullet.bounce_left) + int(kit.bounce)
		bullet.style = ship_id
		# The third Orion shot is identifiable before impact: its own projectile
		# picture and firing cue communicate the coming radius-50 disruption.
		if StartUpgrades.active(self, "su_orion_twin") and kit_flag("twin_disrupt"):
			bullet.disrupt = force_disrupt or (shots_fired + 1) % int(StartUpgrades.find("su_orion_twin").disrupt_every) == 0
	if not drone and ship_module != null: ship_module.shaped(bullet)
	bullets.append(bullet)
	shots_fired += 1

## Spatial grid for shot collisions (performance O9, 2026-10-22): enemies are bucketed by centre into GRID_CELL cells once per
## tick, and a shot only tests the enemies in the cells around its swept segment (widened by the largest enemy radius). The
## candidates keep list order, so ties resolve as before; with few enemies, or when the list changed mid-tick (a split, a
## spawn), the whole list is used.
const GRID_CELL := 160.0
const GRID_MIN := 12
const GRID_SLACK := 60.0 # knockback within the tick, the treasure meteor's +10
var _grid: Dictionary = {}
var _grid_list: Array = []
var _grid_reach := 0.0

func _grid_build() -> void:
	_grid = {}
	_grid_list = enemies + boss_cores
	_grid_reach = 0.0
	if _grid_list.size() < GRID_MIN: return
	for index in _grid_list.size():
		var enemy: Dictionary = _grid_list[index]
		_grid_reach = maxf(_grid_reach, float(enemy.radius))
		var cell := Vector2i((Vector2(enemy.pos) / GRID_CELL).floor())
		var bucket: PackedInt32Array = _grid.get(cell, PackedInt32Array())
		bucket.append(index)
		_grid[cell] = bucket # packed arrays are values: store it back

func _grid_near(from: Vector2, to: Vector2, bullet_radius: float) -> Array:
	# `_grid_list` is already the exact ordered combined list. Reuse it instead of allocating
	# enemies + boss_cores for every bullet and every pierced-contact iteration.
	if _grid.is_empty(): return _grid_list
	if enemies.size() + boss_cores.size() != _grid_list.size(): return enemies + boss_cores
	var reach := _grid_reach + bullet_radius + GRID_SLACK
	var low := Vector2i(((from.min(to) - Vector2(reach, reach)) / GRID_CELL).floor())
	var high := Vector2i(((from.max(to) + Vector2(reach, reach)) / GRID_CELL).floor())
	if (high.x - low.x + 1) * (high.y - low.y + 1) > _grid.size(): return _grid_list
	var picked := PackedInt32Array()
	for x in range(low.x, high.x + 1):
		for y in range(low.y, high.y + 1):
			var bucket: Variant = _grid.get(Vector2i(x, y))
			if bucket != null: picked.append_array(bucket)
	picked.sort()
	var out: Array = []
	for index in picked: out.append(_grid_list[index])
	return out

static func segment_contact(a: Vector2, b: Vector2, center: Vector2, radius: float) -> float:
	var offset := a - center
	if offset.length_squared() <= radius * radius: return 0.0
	var step := b - a
	var length_squared := step.length_squared()
	if length_squared < 0.000001: return INF
	var projection := offset.dot(step)
	var discriminant := projection * projection - length_squared * (offset.length_squared() - radius * radius)
	if discriminant < 0: return INF
	var t := (-projection - sqrt(discriminant)) / length_squared
	return t if t >= 0 and t <= 1 else INF

func finish() -> void:
	if over: return
	over = true
	dying = false
	ended_at = Time.get_datetime_string_from_system(false)
	# Hostile damage is resolved after player shots, before the normal death loop.
	# Preserve already-earned boss records before the result signal snapshots them.
	# Do not run healing/proc effects after terminal player death.
	for enemy: Dictionary in enemies.duplicate():
		if int(enemy.kind) not in BossFlow.KINDS or enemy.hp > 0: continue
		enemies.erase(enemy)
		BossFlow.defeated(self,enemy)
		_record_defeat(enemy)
		_drop_gem(enemy)
	cards.clear()
	chest_choices = false
	special_draw = false
	chest_selected = -1
	add_score(int(elapsed) * 10)
	if is_multi_pilot():
		var surv := int(elapsed) * 10
		for i in range(1, pilots.size()):
			pilots[i].add_score(CoopRules.kill_score(surv, float(pilots[i].score_multiplier())))
	finished.emit()

func _check_level() -> void:
	# No draw can open during the death sequence; it would block the result.
	# While a boss dies (special_delay) no draw may interrupt the death sequence and the felled card.
	if over or dying or not cards.is_empty() or special_delay > 0.0: return
	if _show_next_wish_reward(): return
	if special_pending > 0:
		special_pending -= 1
		if _open_special_chest(): return
	if xp < next_xp: return
	xp -= next_xp
	level += 1
	next_xp = int(2.4 * (36 + level * 9 + pow(maxi(0, level - 8), 1.6) * 3)) # 1.2x slower levelling (user request 2026-10-16)
	draw_count += 1
	# The perks come from the perk gauge now (2026-10-22), not from levels 10/20/30; the special cards come from the bosses.
	luck_roulette = false # the every-10-levels x10 draw is gone (user request 2026-10-23: it had no animation)
	cards = draw_cards(available_cards(2 if luck_roulette else 0), offer_size())
	level_rerolls_left = int(stat("special_reroll")) + int(meta_trait("extra_reroll"))
	level_upgrades_left = int(stat("special_upgrade"))
	destroy_shield_left = int(meta_trait("destroy_shield"))
	destroy_shield_armed = false
	if is_multi_pilot() and not cards.is_empty():
		var offers: Array = [cards]
		for i in range(1, pilots.size()):
			var sz := 4 if float(pilots[i].stat("special_choice")) > 0.0 else 3
			offers.append(_draw_cards_for_pilot(pilots[i], sz))
		coop_draft = CoopRules.new_draft(offers)
	if not cards.is_empty(): cards_requested.emit()

func add_score(base: int) -> void:
	var multiplier := stat("special_score")
	if multiplier <= 0.0: multiplier = 1.0
	score += roundi(float(base) * multiplier)

func _apply_wish() -> void:
	# Source Game.tick level-up: a wish replaces the normal draw with up to three
	# cards of the highest available tier in 4..min(6, 3 + stage). The token is
	# kept when nothing qualifies.
	if wish_tokens <= 0: return
	var ceiling := mini(6, 3 + int(stat("special_wish")))
	var top := -1
	for card: Dictionary in available_cards():
		var tier := int(card.tier)
		if tier >= 4 and tier <= ceiling: top = maxi(top, tier)
	if top < 0: return
	var wished: Array[Dictionary] = []
	for card: Dictionary in available_cards():
		if int(card.tier) == top: wished.append(card)
	cards = CardRules.sample(wished, 3, rng)
	Glitch.roll_offer(self, cards)
	wish_tokens -= 1

## Shot size as a factor (2026-10-29 user: in percent, not +1): 중입자 플라즈마 +25% a rank, the 탄두 확장 line its own percent.
func bullet_size_factor() -> float:
	return 1.0 + 0.25 * stat("plasma") + 0.01 * stat("bullet_size")

## 선택지 확장 (2026-10-28 user design): four cards a level-up instead of three.
func offer_size() -> int:
	return 4 if (stat("special_choice") > 0.0 or meta_trait("extra_card_choice") > 0.0) else 3

## 등급 상승 (2026-10-28 user design): on a level-up offer the player may try to raise one card's rarity, `special_upgrade` tries
## per level-up (1, 2, 3 by stage). 60%: the card becomes a random card one rarity higher; 25%: nothing changes; 15%: the card
## breaks, turns grey and cannot be chosen (user, same day: 30/10 -> 25/15). Returns "success" / "fail" / "break", or "" when the try was not possible.
## 2026-12-11 (user chose plan A): the odds fall with the card's rarity -- [success, keep, break] by its current tier (일반 .. 신화) --
## and up to 에픽 a 대성공 (UPGRADE_DOUBLE, taken from the success share) lifts it two rarities. A legendary card reached 신성 about
## 36% of the time on one level-up before; now about 4.5%.
## 2026-12-15 (user rebalance): low rarities nearly guaranteed with high 대성공 & tiny/zero break;
## higher rarities taper smoothly so Legendary -> Mythic -> Divine is 40% x 25% = 10.0%, with reduced break rates.
const UPGRADE_ODDS := [
	[0.95, 0.05, 0.00], # 일반 -> 고급 (95% 성공 / 5% 유지 / 0% 파괴, 대성공 35%)
	[0.90, 0.08, 0.02], # 고급 -> 희귀 (90% 성공 / 8% 유지 / 2% 파괴, 대성공 25%)
	[0.78, 0.17, 0.05], # 희귀 -> 에픽 (78% 성공 / 17% 유지 / 5% 파괴, 대성공 15%)
	[0.60, 0.32, 0.08], # 에픽 -> 전설 (60% 성공 / 32% 유지 / 8% 파괴, 대성공 8%)
	[0.40, 0.48, 0.12], # 전설 -> 신화 (40% 성공 / 48% 유지 / 12% 파괴)
	[0.25, 0.60, 0.15], # 신화 -> 신성 (25% 성공 / 60% 유지 / 15% 파괴 -> 전설->신성 10.0%)
]
const UPGRADE_DOUBLE := 0.08 # 에픽 tier 3 baseline (kept for fallback tests)
const UPGRADE_DOUBLE_BY_TIER := [0.35, 0.25, 0.15, 0.08, 0.0, 0.0]
const UPGRADE_DOUBLE_MAX_TIER := 3
static func upgrade_odds(tier: int) -> Array:
	return UPGRADE_ODDS[clampi(tier, 0, UPGRADE_ODDS.size() - 1)]
static func upgrade_double(tier: int) -> float:
	if tier < 0 or tier > UPGRADE_DOUBLE_MAX_TIER: return 0.0
	return float(UPGRADE_DOUBLE_BY_TIER[clampi(tier, 0, UPGRADE_DOUBLE_BY_TIER.size() - 1)])
var level_upgrades_left := 0
var destroy_shield_left := 0
var destroy_shield_armed := false
## The run screen plays the lift's result sound itself when the charge ends (P5-03); a bare state sounds it at once.
var upgrade_sound_deferred := false
func upgrade_level_card(index: int) -> String:
	if over or wish_reward_active or level_upgrades_left <= 0 or special_draw or chest_choices or perk_draw or index < 0 or index >= cards.size(): return ""
	var card: Dictionary = cards[index]
	if bool(card.get("destroyed", false)) or int(card.tier) >= 6: return ""
	level_upgrades_left -= 1
	var used_shield := destroy_shield_armed and destroy_shield_left > 0
	if used_shield:
		destroy_shield_left -= 1
		destroy_shield_armed = false
	var odds := upgrade_odds(int(card.tier))
	var suc_p := minf(0.98, float(odds[0]) + meta_trait("upgrade_success_bonus"))
	var roll := rng.randf()
	var result := "success" if roll < suc_p else ("fail" if roll < suc_p + float(odds[1]) else "break")
	if result == "break" and used_shield: result = "fail" # Armed shield saves card from destruction! (Also spent on success/fail)
	var steps := 1
	if result == "success" and int(card.tier) <= UPGRADE_DOUBLE_MAX_TIER and roll < upgrade_double(int(card.tier)): steps = 2
	if result == "success":
		var candidates: Array[Dictionary] = _upgrade_candidates(card, steps)
		if candidates.is_empty() and steps == 2:
			# A 대성공 with nothing two rarities up is a plain success, never worse than one (MASTER_PLAN_V2 P2-01).
			steps = 1
			candidates = _upgrade_candidates(card, steps)
		if candidates.is_empty():
			result = "fail" # nothing one rarity higher is left to become: it stays as it was
		else:
			var fresh: Array[Dictionary] = [candidates[rng.randi_range(0, candidates.size() - 1)]]
			Glitch.roll_offer(self, fresh)
			cards[index] = fresh[0]
			if steps == 2: result = "jackpot"
	elif result == "break":
		var broken := card.duplicate(true)
		broken.destroyed = true
		cards[index] = broken
		# Every card broken: a fresh offer, so a level-up never locks.
		if cards.all(func(c: Dictionary) -> bool: return bool(c.get("destroyed", false))):
			cards = draw_cards(available_cards(), offer_size())
	if not upgrade_sound_deferred: event.emit("card_upgrade_" + result)
	if is_multi_pilot() and not coop_draft.is_empty(): coop_draft.offers[0] = cards.duplicate(true)
	return result

## The cards `card` may become `steps` rarities up: in the pool, not already on offer.
func _upgrade_candidates(card: Dictionary, steps: int) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	for candidate: Dictionary in available_cards():
		if int(candidate.tier) != int(card.tier) + steps: continue
		if cards.any(func(c: Dictionary) -> bool: return Glitch.same(c, candidate)): continue
		candidates.append(candidate)
	return candidates

func choose_card(index: int) -> bool:
	# Compatibility path for deterministic bots: first input selects, the same
	# input confirms only after the reveal timer. The UI uses the explicit APIs.
	if perk_draw: return apply_perk(index)
	if special_draw: return apply_special(index)
	if chest_choices:
		if chest_selected < 0: return select_chest_card(index)
		if chest_selected == index: return confirm_chest_card()
		return false
	return _apply_card(index)

func _apply_card(index: int) -> bool:
	if is_multi_pilot() and not coop_draft.is_empty() and not wish_reward_active and not chest_choices and not special_draw and not perk_draw:
		return pick_coop_card(0, index)
	if over or index < 0 or index >= cards.size(): return false
	var card: Dictionary = cards[index]
	if bool(card.get("destroyed", false)): return false # broken by 등급 상승: grey, not choosable
	if int(owned.get(card.id, 0)) >= int(card.cap): return false
	owned[card.id] = int(owned.get(card.id, 0)) + 1
	if card.has("line_id"): # a line card also counts toward its rarity's cap (CardLines.PER_TIER)
		var key := CardLines.tier_key(String(card.line_id), int(card.line_index))
		line_picks[key] = int(line_picks.get(key, 0)) + 1
	if int(card.tier) >= 4: high_cards += 1
	stats[card.effect] = stat(card.effect) + float(card.value)
	_apply_card_effects(card)
	Glitch.picked(self, card)
	var from_wish: bool = wish_reward_active
	if from_wish:
		last_wish_reward = card.duplicate(true)
		event.emit("wish_grant")
		wish_reward_active = false
	_close_draw()
	if from_wish and _show_next_wish_reward(): return true
	_check_level()
	return true

## What a card does beyond adding its value to its stat (health, shield, the big cards). Shared by draws and start cards.
func _apply_card_effects(card: Dictionary) -> void:
	var strip_hp: bool = ship_module != null and ship_module.strip_hp_from_cards()
	if bool(card.get("line", false)):
		# An attribute line: the value is the stat it adds, plus what the stat has to move right away.
		match String(card.effect):
			"shield": if shield_lock <= 0: shield = stat("shield")
			"hp_pct":
				if not strip_hp:
					# A percentage of the maximum, as the card says (2026-10-24: it added the number as flat health).
					var gain := float(max_hp) * float(card.value) / 100.0
					max_hp += gain
					hp = minf(max_hp, hp + gain)
		_enforce_ship_caps()
		return
	if card.effect == "hp" and not strip_hp:
		max_hp += float(card.value)
		hp = minf(max_hp, hp + float(card.value))
	if card.effect == "shield" and shield_lock <= 0: shield = stat("shield")
	match String(card.effect):
		"heart":
			if not strip_hp:
				max_hp += 100
				hp = minf(max_hp, hp + 100)
			stats.damage = stat("damage") + 0.8
			stats.regen = stat("regen") + 2.0
		"nebula":
			# 2026-10-29 (user): no extra shots any more -- attack speed +120%, movement +50%.
			stats.rate = stat("rate") + 1.2
			stats.speed = stat("speed") + 0.5
		"aegis":
			stats.shield = stat("shield") + 80
			if shield_lock <= 0: shield = stat("shield")
			stats.regen = stat("regen") + 1.5
			invincible = maxf(invincible, 1.4)
		"creation": stats.xp = stat("xp") + 0.5
		"ruler":
			stats.damage = stat("damage") + 1.2
			stats.drone = stat("drone") + 3
			stats.shield = stat("shield") + 100
			if shield_lock <= 0: shield = stat("shield")
			stats.revive = stat("revive") + 1
		"cataclysm":
			stats.damage = stat("damage") + 1.2
			if not strip_hp:
				max_hp += 120
				hp = minf(max_hp, hp + 120)
			Effects.meteor(self, 10, "cataclysm")
		"judgment":
			for enemy: Dictionary in enemies: Effects.hit(self, "judgment", enemy, attack_damage() * (Effects.JUDGMENT_BOSS if int(enemy.kind) in [13, 14] else Effects.JUDGMENT_HIT), true, true, "execute")
			Effects.visual(self, "judgment", player, 500)
	_enforce_ship_caps()

## Applies a ship once per run: its stat changes, its start cards (ordinary pool cards, counted as owned) and its attribute.
## A second call, or an unknown id, falls back safely and changes nothing more.
func apply_ship(id: Variant) -> bool:
	if ship_applied: return false
	ship_applied = true
	var ship := Ships.by_id(id)
	ship_id = String(ship.id)
	for key: String in ship.mods:
		var value := float(ship.mods[key])
		match key:
			"hp":
				max_hp += value
				hp = max_hp
			"shield":
				stats["shield"] = stat("shield") + value
				shield = stat("shield")
			"rate": ship_rate += value
			"damage": ship_damage += value
			"speed": ship_speed += value
			"velocity": ship_velocity += value
			_: stats[key] = stat(key) + value
	for card_id: String in ship.cards:
		for card: Dictionary in pool:
			if card.id != card_id: continue
			owned[card.id] = int(owned.get(card.id, 0)) + 1
			stats[card.effect] = stat(card.effect) + float(card.value)
			_apply_card_effects(card)
			break
	attribute = String(ship.attr)
	stamina = max_stamina()
	ship_module = ShipModules.make(self, ship_id)
	# Activate initial focus ceiling immediately at sortie start so Orion starts at 100% HP (195/195) cleanly.
	ShipKits.step(self)
	if focus_hp_bonus > 0.0:
		hp = max_hp
	_enforce_ship_caps()
	return true

## Applies permanent meta progression bonuses (ship level + 16 base upgrades + shared skill tree).
## Empty dictionary is a no-op so baseline/snapshot runs remain unchanged.
func apply_meta_mods(mods: Dictionary) -> void:
	if mods.is_empty(): return
	meta_mods = mods.duplicate()
	var hp_add := float(mods.get("hp", 0.0))
	if hp_add != 0.0:
		max_hp += hp_add
		hp = max_hp
	var sh_add := float(mods.get("shield", 0.0))
	if sh_add != 0.0:
		stats["shield"] = stat("shield") + sh_add
		shield = stat("shield")
	for key: String in ["damage", "rate", "crit", "crit_dmg", "shield_regen", "speed", "xp", "magnet", "pierce", "drone", "exec_base", "luck", "chest_luck"]:
		var val := float(mods.get(key, 0.0))
		if val != 0.0: stats[key] = stat(key) + val
	var rev_add := int(mods.get("start_revive", 0.0))
	if rev_add > 0: stats["revive"] = stat("revive") + float(rev_add)
	var perk_start := float(mods.get("start_perk_pct", 0.0))
	if perk_start > 0.0 and not PERK_COSTS.is_empty():
		perk_gauge = maxf(perk_gauge, float(PERK_COSTS[0]) * clampf(perk_start, 0.0, 1.0))
	var vel_add := float(mods.get("velocity", 0.0))
	if vel_add != 0.0: ship_velocity += vel_add
	stamina = max_stamina()
	var start_ult := float(mods.get("start_ult_pct", 0.0))
	if start_ult > 0.0:
		ult_charge = maxf(ult_charge, Ultimates.MAX * clampf(start_ult, 0.0, 1.0))
	_enforce_ship_caps()

## How many drones circle the ship (a ship module may change it: 스웜's ultimate doubles them).
func drone_count() -> int:
	return ship_module.drone_count() if ship_module != null else mini(7, int(stat("drone")))

func draw_cards(available: Array[Dictionary], count: int, fixed_tier: int = -1) -> Array[Dictionary]:
	available = available.filter(card_compatible)
	# Ordinary level-ups go through the attribute draw (card lines + old cards); chests and the luck roulette keep the tier draw.
	var drawn: Array[Dictionary]
	if fixed_tier < 0 and not luck_roulette and not chest_choices:
		drawn = CardLines.draw(available, stats, owned.merged(line_picks), level, attribute, luck_multiplier(false), count, rng, true, featured_card_misses, card_compatible)
	else: drawn = CardRules.draw(available, count, rng, luck_multiplier(luck_roulette), fixed_tier)
	Glitch.roll_offer(self, drawn) # rolled once here and kept in the offered copies
	_sanitize_offered_cards(drawn)
	return drawn

func _sanitize_offered_cards(list: Array[Dictionary]) -> void:
	if ship_module == null or not ship_module.strip_hp_from_cards(): return
	for i in list.size():
		var eff := String(list[i].get("effect", ""))
		if eff == "heart":
			var copy: Dictionary = list[i].duplicate(true)
			copy.description = "공격력 +80%, 초당 체력 재생 +2"
			list[i] = copy
		elif eff == "cataclysm":
			var copy: Dictionary = list[i].duplicate(true)
			copy.description = "공격력 +120%, 유성 10발 낙하"
			list[i] = copy

func set_attribute(group: String) -> bool:
	if group not in CardLines.GROUPS and not CardLines.DUAL_ATTR.has(group): return false
	attribute = group
	return true

## Draw odds in percent per group for the current attribute (the HUD window prints them).
func attribute_odds() -> Dictionary:
	return CardLines.odds(attribute)

func card_compatible(card: Dictionary) -> bool:
	var effect := String(card.get("effect", ""))
	if ShipKits.excluded(ship_id, card) or not Glitch.allowed(stats, card) or not Hack.allowed(stats, card): return false
	if ship_module != null and ship_module.excluded(card): return false
	if ship_module != null and ship_module.strip_hp_from_cards() and effect in ["hp", "hp_pct"]: return false
	if not Synergy.card_allowed(stats, card): return false
	if effect == "bullet_size" and kit_flag("flame_gun"): return false
	if Synergy.beam_weapon(stats) and effect in ["pierce", "homing", "velocity"]: return false
	# A one-copy card may still add useful stats (HP, rate, luck, drones).
	# Only true unlocks are redundant when their effect is already built in.
	if effect in ["incendiary", "seeker", "homing", "knockback", "missile"] and stat(effect) > 0: return false
	if effect in ["freeze", "frost_shot"] and (stat("freeze") > 0 or stat("frost_shot") > 0): return false
	if effect == "crit" and int(card.get("tier", 0)) < 7 and stat("crit") >= 0.95: return false
	if effect in ["execute", "exec_pct"] and Synergy.execute_threshold(self, stat("execute")) >= Synergy.execute_cap(self) - 0.0001: return false
	if effect == "drone" and stat("drone") >= 7: return false
	if effect == "rate" and stat("rate") >= 3.0: return false
	if effect == "speed" and stat("speed") >= 1.2: return false
	if effect == "buff_drop" and stat("buff_drop") >= 0.07: return false
	if effect == "slow" and stat("slow") >= 0.7: return false
	if effect == "nebula" and stat("rate") >= 3.0 and stat("speed") >= 1.2: return false
	return true

func available_cards(min_tier: int = 0) -> Array[Dictionary]:
	var eff_min := maxi(min_tier, 1 if meta_trait("no_common_cards") > 0.0 else 0)
	var available := CardRules.available(pool, owned, level, eff_min)
	return available.filter(card_compatible)

func luck_multiplier(roulette: bool = false) -> float:
	return (1.0 + floorf(elapsed / 60.0) * 0.2 + stat("luck")) * (10.0 if roulette else 1.0)

func tier_probabilities() -> Array[float]:
	return CardRules.probabilities(available_cards(2 if luck_roulette else 0), luck_multiplier(luck_roulette))

func chest_weights() -> Array[float]:
	var sectors := [[62.0,25.0,9.0,3.0,0.8,0.18,0.02], [48.0,29.0,15.0,6.0,1.6,0.35,0.05], [36.0,30.0,20.0,9.0,3.5,1.2,0.3], [25.0,27.0,24.0,14.0,6.5,2.8,0.7]]
	var weights: Array[float] = []
	for tier in 7:
		weights.append(float(sectors[mini(3, int(elapsed / 90))][tier]) + (maxf(0, stat("chest_luck")) * 100 if tier >= 2 else 0.0))
	return weights

func roll_chest_tier() -> int:
	# Source chest_tier_roll('treasure'): a fixed 1% special roll comes first, then
	# the conditional normal-chest weights. Boss chests are always tier 7 (BossFlow).
	if rng.randf() < SPECIAL_CHEST_CHANCE: return 7
	var weights := chest_weights()
	var total := 0.0
	for value: float in weights: total += value
	var roll := rng.randf() * total
	for i in weights.size():
		roll -= weights[i]
		if roll <= 0: return i
	return 0

func open_chest(tier: int) -> bool:
	if over or dying: return false
	if tier == 7: return _open_special_chest()
	var available: Array[Dictionary] = []
	for card: Dictionary in available_cards():
		if int(card.tier) == tier: available.append(card)
	if available.is_empty(): return false
	cards = draw_cards(available, 3, tier)
	chest_choices = true
	special_draw = false
	chest_tier = tier
	chest_selected = -1
	chest_reveal_timer = 0.0
	chests_opened += 1
	cards_requested.emit()
	return true

## The perk gauge: `amount` points toward the next perk (nothing after the third).
func add_perk_gauge(amount: float) -> void:
	if not perks_enabled or perk_tier >= PERK_COSTS.size() or amount <= 0.0: return
	var scaled := amount * (1.0 + float(meta_mods.get("perk", 0.0)))
	var remaining_cost := 0.0
	for tier in range(perk_tier, PERK_COSTS.size()): remaining_cost += float(PERK_COSTS[tier])
	perk_gauge = minf(remaining_cost, perk_gauge + scaled)

func _consume_perk_charge() -> void:
	if perk_tier >= PERK_COSTS.size(): return
	perk_gauge = maxf(0.0, perk_gauge - float(PERK_COSTS[perk_tier]))
	perk_tier += 1
	if perk_tier >= PERK_COSTS.size(): perk_gauge = 0.0

func perk_ready() -> bool:
	return perk_tier < PERK_COSTS.size() and perk_gauge >= float(PERK_COSTS[perk_tier]) - 0.001

## 0..1 toward the next perk (1 when all three are taken).
func perk_part() -> float:
	if perk_tier >= PERK_COSTS.size(): return 1.0
	return clampf(perk_gauge / float(PERK_COSTS[perk_tier]), 0.0, 1.0)

## The pair offered at the current perk tier (the pairs keep their old level keys 10/20/30).
func perk_level_key() -> int:
	var keys: Array = Synergy.pairs_for(ship_id).keys()
	keys.sort()
	return int(keys[mini(perk_tier, keys.size() - 1)])

## Old behaviour for headless bots and tests: open the perk choice as a draw by itself.
var auto_perk_draw := false

## The pair on offer now for the ALT picker (empty while the gauge is not full). A pair already taken moves the tier on.
func perk_choices() -> Array[Dictionary]:
	if over or dying or not perk_ready(): return []
	var pair := Synergy.perk_pair(ship_id, perk_level_key(), owned)
	if pair.is_empty():
		_consume_perk_charge()
	return pair

## Takes perk `index` of the pair on offer without any draw window (the ALT picker; the fight keeps going).
func take_perk(index: int) -> bool:
	var pair := perk_choices()
	if index < 0 or index >= pair.size(): return false
	var perk: Dictionary = pair[index]
	owned[perk.id] = 1
	perks[perk.id] = true
	_consume_perk_charge()
	stats[perk.effect] = 1.0
	high_cards += 1
	event.emit("divine")
	feedback.emit("revive", player)
	return true

func _open_perk_draw() -> bool:
	if not perk_ready(): return false
	var pair := Synergy.perk_pair(ship_id, perk_level_key(), owned)
	if pair.is_empty():
		_consume_perk_charge()
		return false
	cards = pair
	perk_draw = true
	special_draw = false
	chest_choices = false
	luck_roulette = false
	cards_requested.emit()
	return true

func apply_perk(index: int) -> bool:
	if over or not perk_draw or index < 0 or index >= cards.size(): return false
	var perk: Dictionary = cards[index]
	owned[perk.id] = 1
	perks[perk.id] = true
	_consume_perk_charge()
	stats[perk.effect] = 1.0
	high_cards += 1
	event.emit("divine")
	_close_draw()
	_check_level()
	return true

## A fallen boss pays one special-card draw; it waits when another draw is open.
func queue_special_draw(delay: float = 0.0) -> void:
	special_pending += 1
	special_delay = maxf(special_delay, delay)
	_check_level()

## Radius of the live enemy with this id (damage numbers float above it); 14 when it is gone.
func enemy_radius(id: int) -> float:
	for enemy: Dictionary in enemies:
		if int(enemy.id) == id: return float(enemy.radius)
	return 14.0

## The mid boss's shards stop a shot dead and are never harmed (user request 2026-10-16).
func _shard_block(bullet: Dictionary, previous: Vector2) -> bool:
	for enemy: Dictionary in enemies:
		if int(enemy.kind) != 13 or enemy.hp <= 0: continue
		var reach := SpecialEnemies.boss_shard_radius(enemy) + float(bullet.get("radius", 4))
		for at: Vector2 in SpecialEnemies.boss_shards(enemy, elapsed):
			if segment_contact(previous, bullet.pos, at, reach) < INF:
				effect.emit("shard_block", at.lerp(bullet.pos, 0.4), Vector2.ZERO, float(enemy.radius))
				bullets.erase(bullet)
				return true
	return false

## Ultimate charge (user request 2026-10-16: the system exists, the effects are still to be designed).
func add_ult(amount: float) -> void:
	var mod_ult: float = ship_module.ult_charge_factor() if ship_module != null else 1.0
	var meta_ult := 1.0 + float(meta_mods.get("ult", 0.0))
	ult_charge = minf(Ultimates.MAX, ult_charge + amount * (1.0 + stat("ult_gain")) * Ultimates.charge_rate(ship_id if ship_id != "" else Ships.DEFAULT) * StartUpgrades.value(self, "su_piercer_rift", "rift_charge", 1.0) * mod_ult * meta_ult)

## The ship's kit traits (ShipModules.kit: the KIT table of scripts/ships/<id>.gd; P3-01). The shared rules read these instead
## of asking which ship flies; no ship (the empty id) has none.
func kit_flag(key: String) -> bool:
	return bool(ShipModules.kit(ship_id).get(key, false))

func kit_value(key: String, fallback: Variant) -> Variant:
	return ShipModules.kit(ship_id).get(key, fallback)

func ult_ready() -> bool:
	return ult_charge >= Ultimates.MAX - 0.0001

func ult_active() -> bool:
	if ult_fortress > 0.0 or ult_storm > 0.0 or ult_fire > 0.0 or ult_freeze > 0.0 or not ult_zone.is_empty(): return true
	if ship_module != null and ship_module.ult_left() > 0.0: return true
	return false

func cancel_active_ultimate() -> bool:
	if ult_fortress > 0.0:
		ult_fortress = 0.0
		Ultimates._fortress_burst(self)
		return true
	if ult_storm > 0.0:
		ult_storm = 0.0
		Ultimates._storm_refund(self)
		return true
	if ult_fire > 0.0:
		ult_fire = 0.0
		return true
	if ult_freeze > 0.0:
		ult_freeze = 0.0
		return true
	if not ult_zone.is_empty():
		ult_zone = {}
		return true
	if ship_module != null and ship_module.cancel_ultimate():
		return true
	return false

## Fires the ultimate when it is charged: the charge is spent and the ship's ultimate runs (see ultimates.gd).
## Pressing Space again (>= 0.35s after cast) cancels an active duration ultimate (Titan detonates Fortress immediately; Seraphim detonates Sanctuary immediately).
func try_ultimate() -> bool:
	if over or dying or paused or pilot0_downed: return false
	if ship_module != null and ship_module.on_ult_pressed(): return true
	if ult_active() and elapsed - ult_started_at >= 0.35:
		return cancel_active_ultimate()
	if not ult_ready() or Ultimates.locked(self): return false
	ult_charge = 0.0
	ult_uses += 1
	ult_started_at = elapsed
	event.emit("ultimate")
	event.emit("ultimate_" + (ship_id if ship_id != "" else Ships.DEFAULT)) # a sound per ultimate (SFX owner)
	Ultimates.activate(self, ship_id if ship_id != "" else Ships.DEFAULT)
	return true

## Right click: 스위프트's 빙결 반사탄 parry (Parry). False without the perk or while it recharges.
func try_parry() -> bool:
	return Parry.try(self)

func _open_special_chest() -> bool:
	# Source open_chest(7): the chest stays on the ground while every special card is capped.
	var sp_count := 4 if meta_trait("extra_special_choice") > 0.0 else 3
	var picks := CardRules.special_choices(available_special_cards(), owned, rng, sp_count)
	if picks.is_empty(): return false
	cards = picks
	chest_choices = true
	special_draw = true
	special_picks = 0
	chest_tier = 7
	chest_selected = -1
	chest_reveal_timer = 2.0
	luck_roulette = false
	chests_opened += 1
	if is_multi_pilot():
		coop_special_ballots = []
		for i in pilots.size(): coop_special_ballots.append(-1)
	event.emit("divine")
	cards_requested.emit()
	return true

func apply_special(index: int) -> bool:
	# Source choose_chest_card/apply_special: each pick applies at once, three picks
	# per chest, no reveal/confirm step.
	if over or not special_draw or index < 0 or index >= cards.size(): return false
	var card: Dictionary = cards[index]
	var stage := int(owned.get(card.id, 0))
	if stage >= int(card.cap): return false
	var next_stage := stage + 1
	owned[card.id] = next_stage
	high_cards += 1
	match String(card.effect):
		"damage":
			_apply_special_delta("damage", stage, next_stage)
			_apply_special_delta("rate", stage, next_stage)
		"crit":
			_apply_special_delta("crit", stage, next_stage)
			_apply_special_delta("crit_dmg", stage, next_stage)
		"hp":
			var gain := _apply_special_delta("hp", stage, next_stage)
			max_hp += gain
			hp = minf(max_hp, hp + gain)
			_apply_special_delta("regen", stage, next_stage)
		"shield":
			var gain := _apply_special_delta("shield", stage, next_stage)
			if shield_lock <= 0: shield = minf(stat("shield"), shield + gain)
			_apply_special_delta("shield_regen", stage, next_stage)
		"special_dash":
			_apply_special_delta("special_dash", stage, next_stage)
			stamina = minf(max_stamina(), stamina + CELL)
		"special_score": stats.special_score = CardRules.special_total("special_score", next_stage)
		"special_combo": stats.special_combo = 1.0
		"special_reroll":
			stats.special_reroll = CardRules.special_total("special_reroll", next_stage)
			level_rerolls_left = int(stats.special_reroll)
		"special_wish": wish_reward_queue.append(clampi(next_stage + 3, 4, 6))
		"special_upgrade": stats.special_upgrade = float(next_stage) # 1, 2, 3 tries a level-up
		"special_choice": stats.special_choice = 1.0
		_:
			_apply_special_delta(String(card.effect), stage, next_stage)
	_enforce_ship_caps()
	special_picks += 1
	event.emit("divine")
	var replacements := CardRules.special_choices(available_special_cards(), owned, rng)
	if special_picks >= SPECIAL_PICKS or replacements.is_empty():
		# The second condition cannot occur through chests (stages are spent three at
		# a time) but keeps a hand-built state from locking the modal.
		_close_draw()
		if _show_next_wish_reward(): return true
		_check_level()
		return true
	for i in cards.size():
		if int(owned.get(cards[i].id, 0)) < int(cards[i].cap): continue
		var replacement: Dictionary = replacements[0]
		for candidate: Dictionary in replacements:
			if not cards.has(candidate):
				replacement = candidate
				break
		cards[i] = replacement
	return true

func available_special_cards() -> Array[Dictionary]:
	# Composite specials retain their useful secondary effect (e.g. crit damage
	# even at 100% critical chance). Only entirely exhausted effects are hidden.
	# 대결 has no 점수 배율 special: the score decides the match (2026-12-11 user, MP-VS-NO-SCORE-MULT).
	var versus := match_mode == "versus"
	var strip_hp: bool = ship_module != null and ship_module.strip_hp_from_cards()
	return special_pool.filter(func(card: Dictionary) -> bool:
		if versus and String(card.effect) == "special_score": return false
		if strip_hp and String(card.effect) == "hp": return false
		return String(card.effect) != "slow" or stat("slow") < 0.7)

## 대결: an ordinary level-up draw is open, so the sabotage card can be taken in place of a card.
func can_sabotage() -> bool:
	return match_mode == "versus" and not over and not cards.is_empty() and not perk_draw and not special_draw \
		and not chest_choices and not wish_reward_active

## 대결: takes the sabotage card `id` instead of a level-up card. The draw closes with no card; the match delivers the effect.
func take_sabotage(id: String) -> bool:
	if not can_sabotage() or not Sabotage.CARDS.has(id): return false
	_close_draw()
	sabotage_sent.append(id)
	event.emit("sabotage_sent")
	_check_level()
	return true

func _apply_special_delta(effect: String, old_stage: int, new_stage: int) -> float:
	var delta := CardRules.special_total(effect, new_stage) - CardRules.special_total(effect, old_stage)
	stats[effect] = stat(effect) + delta
	return delta

func _show_next_wish_reward() -> bool:
	# One visible reward per Wish, always before queued level-up draws.
	while not wish_reward_queue.is_empty():
		var target_tier: int = wish_reward_queue.pop_front()
		var available: Array[Dictionary] = available_cards()
		var candidates: Array[Dictionary] = available.filter(func(card: Dictionary) -> bool: return int(card.tier) == target_tier)
		if candidates.is_empty():
			var closest := -1
			var distance := 100
			for card: Dictionary in available:
				var delta := absi(int(card.tier) - target_tier)
				if delta < distance or (delta == distance and int(card.tier) < closest):
					closest = int(card.tier)
					distance = delta
			candidates = available.filter(func(card: Dictionary) -> bool: return int(card.tier) == closest)
			if not candidates.is_empty(): push_warning("소원 성취: 목표 등급 카드가 없어 가장 가까운 등급으로 대체했습니다.")
		if candidates.is_empty():
			push_warning("소원 성취: 지급 가능한 카드가 없어 보상을 건너뜁니다.")
			continue
		cards = [candidates[rng.randi_range(0, candidates.size() - 1)]]
		wish_reward_active = true
		chest_choices = false
		special_draw = false
		perk_draw = false
		luck_roulette = false
		cards_requested.emit()
		return true
	return false

func reroll_level_card(index: int) -> bool:
	# The special reroll perk refreshes one chosen level-up card while preserving
	# its exact rarity.  Other offered cards are excluded to keep all three distinct.
	if special_draw: return reroll_special_card(index)
	if over or wish_reward_active or level_rerolls_left <= 0 or special_draw or chest_choices or perk_draw or index < 0 or index >= cards.size(): return false
	var old: Dictionary = cards[index]
	var candidates: Array[Dictionary] = []
	for candidate: Dictionary in available_cards():
		if int(candidate.tier) != int(old.tier) or cards.any(func(c: Dictionary) -> bool: return Glitch.same(c, candidate)): continue
		candidates.append(candidate)
	if candidates.is_empty(): return false
	var fresh: Array[Dictionary] = [candidates[rng.randi_range(0, candidates.size() - 1)]]
	Glitch.roll_offer(self, fresh)
	cards[index] = fresh[0]
	level_rerolls_left -= 1
	if is_multi_pilot() and not coop_draft.is_empty(): coop_draft.offers[0] = cards.duplicate(true)
	event.emit("upgrade")
	return true

## 새로고침 in a special draw (2026-12-11 user): one shown special card becomes another special card that is not on offer and not yet
## at its last stage. It spends the same 새로고침 count as the level-up cards.
func reroll_special_card(index: int) -> bool:
	if over or not special_draw or level_rerolls_left <= 0 or index < 0 or index >= cards.size(): return false
	var shown: Array = cards.map(func(c: Dictionary) -> String: return String(c.id))
	var candidates: Array[Dictionary] = []
	for candidate: Dictionary in available_special_cards():
		if bool(candidate.get("removed", false)) or String(candidate.id) in shown or int(owned.get(candidate.id, 0)) >= int(candidate.cap): continue
		candidates.append(candidate)
	if candidates.is_empty(): return false
	cards[index] = candidates[rng.randi_range(0, candidates.size() - 1)]
	level_rerolls_left -= 1
	if is_multi_pilot() and not coop_draft.is_empty(): coop_draft.offers[0] = cards.duplicate(true)
	event.emit("upgrade")
	return true

func reroll_card(index: int) -> bool:
	# Source reroll_card: never inside a special draw; a chest reroll keeps the tier;
	# an invalid index or an empty replacement pool costs nothing.
	if over or card_rerolls <= 0 or special_draw or index < 0 or index >= cards.size(): return false
	var old: Dictionary = cards[index]
	var candidates: Array[Dictionary] = []
	for card: Dictionary in available_cards():
		if cards.any(func(c: Dictionary) -> bool: return Glitch.same(c, card)) or (chest_choices and int(card.tier) != int(old.tier)): continue
		candidates.append(card)
	if candidates.is_empty(): return false
	var fresh: Array[Dictionary] = [candidates[rng.randi_range(0, candidates.size() - 1)]]
	Glitch.roll_offer(self, fresh)
	cards[index] = fresh[0]
	card_rerolls -= 1
	if is_multi_pilot() and not coop_draft.is_empty(): coop_draft.offers[0] = cards.duplicate(true)
	event.emit("upgrade")
	return true

func _close_draw() -> void:
	CardLines.commit_featured_offer(cards, featured_card_misses)
	cards.clear()
	perk_draw = false
	chest_choices = false
	special_draw = false
	chest_tier = -1
	chest_selected = -1
	chest_reveal_timer = 0.0
	luck_roulette = false

static func round_half_even(numerator: int, denominator: int) -> int:
	# Python round() on an exact .5 goes to the even neighbour; special_score uses
	# int(round(score * 1.5)).
	var quotient := numerator / denominator
	var remainder := numerator % denominator
	if remainder * 2 > denominator or (remainder * 2 == denominator and quotient % 2 == 1): quotient += 1
	return quotient

func select_chest_card(index: int) -> bool:
	if special_draw: return apply_special(index)
	if not chest_choices or chest_selected >= 0 or index < 0 or index >= cards.size(): return false
	chest_selected = index
	chest_reveal_timer = 0.0
	return true

func confirm_chest_card() -> bool:
	if not Progression.chest_ready(self): return false
	return _apply_card(chest_selected)

static func combo_multiplier(count: int) -> float:
	var thresholds := [5,15,30,50,80,120,175,250,350,500,700,950,1250,1650,2200,3000]
	var values := [1.1,1.2,1.3,1.4,1.5,1.6,1.7,1.8,1.9,2.0,2.5,3.0,3.5,4.0,4.5,5.0]
	var result := 1.0
	for i in thresholds.size():
		if count >= thresholds[i]: result = values[i]
	return result

## TEMPORARY test tool (codex 테스트 소환, 2026-10-29): one meteor of `kind` above the ship, optionally infected exactly as a
## natural infected spawn is. Bosses are refused.
func spawn_test_enemy(kind: int, infected: bool) -> Dictionary:
	if kind in BossFlow.KINDS or kind < 0 or kind >= meteors.size(): return {}
	var at := (player + Vector2(rng.randf_range(-200.0, 200.0), -260.0)).clamp(Vector2(80, 80), Vector2(1200, 640))
	var enemy: Dictionary = spawn_enemy(at, kind)
	if enemy.is_empty() or not infected or bool(enemy.get("infected", false)): return enemy
	enemy.infected = true
	enemy.max_hp = float(enemy.max_hp) * INFECTED_HEALTH
	enemy.hp = enemy.max_hp
	enemy.speed = float(enemy.speed) * INFECTED_SPEED
	enemy.radius = float(enemy.radius) * INFECTED_SIZE
	enemy.damage_scale = INFECTED_DAMAGE
	SpecialEnemies.apply_infected(enemy)
	if int(enemy.kind) in [15, 20]: enemy.speed = float(enemy.speed) * 0.75
	event.emit("infected_rift_form")
	return enemy

## The chance a spawn is infected: 3% plus 0.1% for every 절단자 that has arrived this run.
func infected_chance() -> float:
	return (INFECTED_CHANCE + INFECTED_CHANCE_PER_CUTTER * float(rush_spawned)) * float(Difficulty.value(self, "infected_chance"))

# --- P12-01 Multi-pilot shared field coordinator ---------------------------------------------------------------------------

## Sets up a shared multi-pilot field (2..4 pilots). Solo runs never call this, keeping pilots empty and 1-pilot paths exact.
func setup_coop(ship_ids: Array, names: Array = [], human_index: int = 0) -> void:
	var n := CoopRules.pilots(ship_ids.size())
	match_mode = "coop"
	coop_pilots = n
	pilots.clear()
	pilot0_downed = false
	coop_draft = {}
	coop_special_ballots = []
	var first_ship := String(ship_ids[0]) if not ship_ids.is_empty() else Ships.DEFAULT
	if not ship_applied: apply_ship(first_ship)
	var span := 90.0 * float(n - 1)
	for i in n:
		var p = PilotState.new()
		p.index = i
		p.human = i == human_index
		p.name = String(names[i]) if i < names.size() and String(names[i]) != "" else ("나" if p.human else "봇 %d" % i)
		var spawn_pos := Vector2(640.0 - span * 0.5 + 90.0 * float(i), 380.0)
		if i == 0:
			player = spawn_pos
			p.sync_from_run(self)
		else:
			var sid := String(ship_ids[i]) if i < ship_ids.size() else Ships.DEFAULT
			p.apply_ship(sid, base_damage, pool)
			p.pos = spawn_pos
			p.pool = pool
		pilots.append(p)
	coop_tally = CoopRules.new_tally(n)

func is_multi_pilot() -> bool:
	return pilots.size() > 1

func alive_pilots() -> Array:
	var out: Array = []
	for p: RefCounted in pilots:
		if bool(p.is_alive()): out.append(p)
	return out

func nearest_pilot(from: Vector2) -> RefCounted:
	if pilots.size() <= 1: return null
	var best: RefCounted = null
	var best_d2 := INF
	for p: RefCounted in pilots:
		if not bool(p.is_alive()): continue
		var d2 := from.distance_squared_to(Vector2(p.pos))
		if d2 < best_d2:
			best_d2 = d2
			best = p
	return best

func nearest_pilot_pos(from: Vector2) -> Vector2:
	if pilots.size() <= 1: return player
	var np := nearest_pilot(from)
	return Vector2(np.pos) if np != null else player

func nearest_pilot_vel(from: Vector2) -> Vector2:
	if pilots.size() <= 1: return velocity
	var np := nearest_pilot(from)
	return Vector2(np.velocity) if np != null else velocity

func hurt_pilot(p: RefCounted, amount: float, lethal: bool = false) -> bool:
	if p == null or over or dying or amount <= 0.0: return false
	if not bool(p.is_alive()): return false
	if int(p.index) == 0:
		var before_hits := hits_taken
		var before_phase := phase_blocks
		hurt(amount, lethal)
		return hits_taken > before_hits or phase_blocks > before_phase or pilot0_downed or dying
	if float(p.ice_stasis) > 0.0 or float(p.parry_time) > 0.0 or float(p.ult_fortress) > 0.0 or float(p.invincible) > 0.0: return false
	var dmg := amount
	if is_inf(dmg): dmg = float(p.max_hp) + maxf(0.0, float(p.shield)) + 1.0
	if float(p.ult_guard) > 0.0: dmg *= 0.5
	if int(p.phase_charges) > 0:
		p.phase_charges = int(p.phase_charges) - 1
		p.invincible = 0.25
		feedback.emit("phase", Vector2(p.pos))
		return true
	if float(p.shield) > 0.0 and float(p.shield_lock) <= 0.0 and not lethal:
		p.shield_absorbed = float(p.shield_absorbed) + minf(float(p.shield), dmg)
		p.hits_taken = int(p.hits_taken) + 1
		CoopRules.add(coop_tally, int(p.index), "hits_taken", 1.0)
		p.shield = maxf(0.0, float(p.shield) - dmg)
		p.invincible = 0.28 + float(p.stat("barrier_invuln"))
		if float(p.shield) <= 0.0:
			p.shield_lock = Synergy.shield_lock_time(p)
			if float(p.stat("break_invuln")) > 0.0: p.invincible = maxf(float(p.invincible), 1.0)
			event.emit("shield_break")
		feedback.emit("shield_break" if float(p.shield) <= 0.0 else "shield", Vector2(p.pos))
		return true
	dmg *= Synergy.hp_hit_factor(p)
	if lethal: dmg = maxf(dmg, float(p.hp))
	var p_hp_dmg := dmg
	if not lethal and float(p.overhealth) > 0.0:
		var p_oh := minf(float(p.overhealth), p_hp_dmg)
		p.overhealth = float(p.overhealth) - p_oh
		p_hp_dmg -= p_oh
	p.hp = maxf(0.0, float(p.hp) - p_hp_dmg)
	p.invincible = 1.0 + float(p.stat("hurt_invuln"))
	p.damage_taken = float(p.damage_taken) + dmg
	p.hits_taken = int(p.hits_taken) + 1
	CoopRules.add(coop_tally, int(p.index), "hits_taken", 1.0)
	if int(p.combo) > 0 and int(p.combo_guards) > 0:
		p.combo_guards = int(p.combo_guards) - 1
		feedback.emit("combo_safe", Vector2(p.pos))
	elif int(p.combo) > 0:
		p.combo = 0
	feedback.emit("hurt", Vector2(p.pos))
	if float(p.hp) <= 0.0:
		if float(p.stat("revive")) > 0.0:
			p.stats["revive"] = float(p.stat("revive")) - 1.0
			p.hp = float(p.max_hp)
			p.invincible = REVIVE_INVULN
			SpecialEnemies.MeteorShove.shove(self, Vector2(p.pos), REVIVE_PUSH_REACH, REVIVE_PUSH_POWER, {}, false)
			effect.emit("revive_burst", Vector2(p.pos), Vector2.ZERO, REVIVE_PUSH_REACH)
			feedback.emit("revive", Vector2(p.pos))
		else:
			p.downed = true
			p.hp = 0.0
			p.revive_progress = 0.0
			feedback.emit("death", Vector2(p.pos))
			_check_team_wipe()
	return true

func hurt_pilots_in_circle(center: Vector2, radius: float, amount: float, lethal: bool = false) -> int:
	if pilots.size() <= 1:
		if hit_center().distance_to(center) < hit_radius() + radius:
			hurt(amount, lethal)
			return 1
		return 0
	var count := 0
	for p: RefCounted in pilots:
		if not bool(p.is_alive()): continue
		if Vector2(p.hit_center()).distance_to(center) < float(p.hit_radius()) + radius:
			if hurt_pilot(p, amount, lethal): count += 1
	return count

func hurt_pilots_on_segment(a: Vector2, b: Vector2, half_width: float, amount: float, lethal: bool = false) -> int:
	if pilots.size() <= 1:
		if segment_hits(a, b, hit_center(), hit_radius() + half_width):
			hurt(amount, lethal)
			return 1
		return 0
	var count := 0
	for p: RefCounted in pilots:
		if not bool(p.is_alive()): continue
		if segment_hits(a, b, Vector2(p.hit_center()), float(p.hit_radius()) + half_width):
			if hurt_pilot(p, amount, lethal): count += 1
	return count

func hurt_pilots_outside_circle(center: Vector2, radius: float, amount: float, lethal: bool = false) -> int:
	if pilots.size() <= 1:
		if player.distance_to(center) > radius:
			hurt(amount, lethal)
			return 1
		return 0
	var count := 0
	for p: RefCounted in pilots:
		if not bool(p.is_alive()): continue
		if Vector2(p.pos).distance_to(center) > radius:
			if hurt_pilot(p, amount, lethal): count += 1
	return count

func hurt_pilots_in_polygon(points: PackedVector2Array, amount: float, lethal: bool = false) -> int:
	if pilots.size() <= 1:
		if Geometry2D.is_point_in_polygon(player, points):
			hurt(amount, lethal)
			return 1
		return 0
	var count := 0
	for p: RefCounted in pilots:
		if not bool(p.is_alive()): continue
		if Geometry2D.is_point_in_polygon(Vector2(p.pos), points):
			if hurt_pilot(p, amount, lethal): count += 1
	return count

func hurt_pilots_on_segment_exact(a: Vector2, b: Vector2, radius: float, amount: float, lethal: bool = false) -> int:
	if pilots.size() <= 1:
		if Geometry2D.get_closest_point_to_segment(player, a, b).distance_to(player) <= radius:
			hurt(amount, lethal)
			return 1
		return 0
	var count := 0
	for p: RefCounted in pilots:
		if not bool(p.is_alive()): continue
		var pp := Vector2(p.pos)
		if Geometry2D.get_closest_point_to_segment(pp, a, b).distance_to(pp) <= radius:
			if hurt_pilot(p, amount, lethal): count += 1
	return count

func pull_all_pilots(toward: Vector2, step_dist: float) -> void:
	if pilots.size() <= 1:
		player = player.move_toward(toward, step_dist)
		return
	if not pilot0_downed: player = player.move_toward(toward, step_dist)
	pilots[0].pos = player
	for i in range(1, pilots.size()):
		var p: RefCounted = pilots[i]
		if bool(p.is_alive()): p.pos = Vector2(p.pos).move_toward(toward, step_dist)

func constrain_all_pilots(center: Vector2, max_dist: float) -> void:
	if pilots.size() <= 1:
		player = center + (player - center).limit_length(max_dist - hit_radius())
		return
	player = center + (player - center).limit_length(max_dist - hit_radius())
	pilots[0].pos = player
	for i in range(1, pilots.size()):
		var p: RefCounted = pilots[i]
		p.pos = center + (Vector2(p.pos) - center).limit_length(max_dist - float(p.hit_radius()))

func _check_team_wipe() -> void:
	if not is_multi_pilot() or dying or over: return
	if alive_pilots().is_empty():
		pilot0_downed = false
		start_death()

func _step_wingmen(dt: float) -> void:
	var bounds := player_bounds()
	for i in range(1, pilots.size()):
		var p: RefCounted = pilots[i]
		for tp: Dictionary in p.dash_trail: tp.life = float(tp.life) - dt
		p.dash_trail = p.dash_trail.filter(func(tp: Dictionary) -> bool: return float(tp.life) > 0.0)
		if not bool(p.is_alive()): continue
		p.invincible = maxf(0.0, float(p.invincible) - dt)
		var w_locked := float(p.shield_lock) > 0.0
		p.shield_lock = maxf(0.0, float(p.shield_lock) - dt)
		if w_locked and float(p.shield_lock) <= 0.0 and float(p.stat("special_combo")) > 0.0:
			p.combo_guards = 1
		if float(p.shield_lock) <= 0.0: p.shield = minf(float(p.stat("shield")), float(p.shield) + dt * float(p.shield_regen_rate()))
		p.heal(float(p.hp_regen_rate()) * dt)
		p.combo_timer = maxf(0.0, float(p.combo_timer) - dt)
		if float(p.combo_timer) <= 0.0: p.combo = 0
		p.ult_guard = maxf(0.0, float(p.ult_guard) - dt)
		p.ult_fortress = maxf(0.0, float(p.ult_fortress) - dt)
		if boss_intro <= 0.0: p.add_ult(Ultimates.PASSIVE_RATE * dt)
		var mv := Vector2(p.input_move)
		var aim_pt := Vector2(p.input_mouse)
		if bool(p.input_dash):
			p.input_dash = false
			p.try_dash(mv, aim_pt)
		if bool(p.input_ult):
			p.input_ult = false
			_activate_wingman_ultimate(p)
		var moving := mv.length_squared() > 0.0 or float(p.dash_time) > 0.0
		p.stamina = minf(float(p.max_stamina()), float(p.stamina) + dt * (5.0 if moving else 12.5))
		var target_vel := mv.limit_length() * 210.0 * float(p.speed_scale())
		var decay := exp(-4.5 * dt)
		p.pos = Vector2(p.pos) + target_vel * dt + (Vector2(p.velocity) - target_vel) * (1.0 - decay) / 4.5
		p.velocity = target_vel + (Vector2(p.velocity) - target_vel) * decay
		if float(p.dash_time) > 0.0:
			p.pos = Vector2(p.pos) + Vector2(p.dash_dir) * PilotState.DASH_SPEED * minf(dt, float(p.dash_time))
			p.velocity = Vector2(p.dash_dir) * PilotState.DASH_SPEED * 0.25
			p.dash_time = maxf(0.0, float(p.dash_time) - dt)
			p.dash_trail.append({"pos": Vector2(p.pos), "life": PilotState.DASH_TRAIL_LIFE, "aim": Vector2(p.aim)})
		p.pos = Vector2(p.pos) + Vector2(p.player_knock) * dt
		p.player_knock = Vector2(p.player_knock).move_toward(Vector2.ZERO, 1600.0 * dt)
		p.pos = Vector2(p.pos).clamp(bounds.position, bounds.end)
		# Aim at nearest visible enemy (or input_mouse when clear).
		var target: Dictionary = {}
		var closest := INF
		for enemy: Dictionary in enemies + boss_cores:
			if enemy.hp <= 0 or bool(enemy.get("untargetable", false)) or not field.has_point(enemy.pos): continue
			var d := Vector2(p.pos).distance_to(Vector2(enemy.pos)) - float(enemy.radius)
			if d < closest:
				closest = d
				target = enemy
		p.aim = Vector2(p.pos).direction_to(aim_pt if target.is_empty() else Vector2(target.pos))
		p.target_id = 0 if target.is_empty() else int(target.id)
		p.fire_timer = float(p.fire_timer) - dt
		if bool(p.input_firing) and float(p.fire_timer) <= 0.0 and not target.is_empty():
			var kit: Dictionary = ShipKits.weapon(String(p.ship_id))
			p.fire_timer = 1.0 / maxf(0.2, 2.0 * float(p.rate_scale()) * float(kit.rate))
			_fire_wingman_volley(p, target)

func _fire_wingman_volley(p: RefCounted, target: Dictionary) -> void:
	if bullets.size() >= 180: return
	var kit: Dictionary = ShipKits.weapon(String(p.ship_id))
	var count := mini(7, 1 + int(p.stat("shots"))) + int(kit.pellets)
	var base_dmg := float(p.attack_damage()) * float(kit.damage) * (1.0 + 0.35 * float(p.stat("plasma")))
	var centre := Vector2(p.pos) + Vector2(p.aim) * 20.0
	var side := Vector2(p.aim).orthogonal()
	var target_at := Vector2(target.get("pos", centre + Vector2(p.aim) * 400.0))
	for i in count:
		if bullets.size() >= 180: break
		var crit := rng.randf() < minf(1.0, 0.05 + float(p.stat("crit")))
		var amount := base_dmg * ((2.0 + 0.01 * float(p.stat("crit_dmg"))) if crit else 1.0)
		var place := float(i) - float(count - 1) / 2.0
		var origin := centre + side * clampf(place * 2.0, -1.0, 1.0) * MUZZLE_SIDE
		var fan := signf(place) * maxf(0.0, absf(place) - (0.5 if count % 2 == 0 else 0.0)) * 0.12 * float(kit.spread)
		var dir := origin.direction_to(target_at).rotated(fan)
		var w_rad := minf(float(kit.radius), 5.0)
		var w_style := "orion" if float(kit.radius) > 6.5 else String(p.ship_id)
		var b := {"pos": origin, "velocity": dir * 304.75 * float(p.velocity_scale()) * float(kit.speed),
			"damage": amount, "return_damage": amount, "radius": w_rad,
			"pierce": maxi(int(p.stat("pierce")), int(kit.get("pierce", 0))), "hit": {}, "age": 0.0,
			"drone": false, "crit": crit, "boomerang": false, "bounce_left": int(kit.get("bounce", 0)),
			"launch_angle": dir.angle(), "target_id": int(target.id) if float(p.stat("homing")) > 0.0 else 0,
			"aim_id": int(target.id), "style": w_style, "pilot_id": int(p.index)}
		for key: String in ["missile", "cascade", "incendiary", "execute", "knockback", "rebound", "shrapnel"]:
			b[key] = float(p.stat(key))
		if float(kit.life) > 0.0: b.life_max = float(kit.life)
		if float(kit.accel) > 0.0: b.accel = float(kit.accel); b.max_speed = float(kit.max_speed)
		if kit.has("falloff"): b.falloff = kit.falloff; b.travel = 0.0
		bullets.append(b)
		p.shots_fired = int(p.shots_fired) + 1

func _activate_wingman_ultimate(p: RefCounted) -> bool:
	if not bool(p.ult_ready()): return false
	p.ult_charge = 0.0
	p.ult_uses = int(p.ult_uses) + 1
	p.ult_guard = Ultimates.GUARD_TIME
	p.invincible = maxf(float(p.invincible), 1.0)
	var prev_pid := active_pilot_id
	active_pilot_id = int(p.index)
	var dmg := float(p.attack_damage()) * 8.0
	for enemy: Dictionary in enemies:
		if enemy.hp > 0 and Vector2(p.pos).distance_to(Vector2(enemy.pos)) < 380.0 + float(enemy.radius):
			Effects.hit(self, "ultimate", enemy, dmg, true, true, "blast")
	active_pilot_id = prev_pid
	effect.emit("revive_burst", Vector2(p.pos), Vector2.ZERO, 260.0)
	event.emit("ultimate")
	return true

func _resolve_wingman_contacts() -> void:
	for i in range(1, pilots.size()):
		var p: RefCounted = pilots[i]
		if not bool(p.is_alive()) or over: continue
		var centre := Vector2(p.hit_center())
		var p_rad := float(p.hit_radius())
		for enemy: Dictionary in enemies:
			if over or not bool(p.is_alive()): break
			if enemy.hp <= 0 or int(enemy.kind) == 26 or float(enemy.get("held_until", -1.0)) > elapsed: continue
			if Hack.is_hacked(enemy): continue
			var amount := float(SpecialEnemies.CONTACT_DAMAGE.get(int(enemy.kind), CONTACT_DAMAGE.get(int(enemy.kind), 14.0))) * threat(0.12) * Synergy.enemy_damage_factor(self, enemy)
			if SpecialEnemies.player_hits_satellite(enemy, centre, p_rad): hurt_pilot(p, amount)
			if int(enemy.kind) == 13:
				for shard_at: Vector2 in SpecialEnemies.boss_shards(enemy, elapsed):
					if centre.distance_to(shard_at) < SpecialEnemies.boss_shard_radius(enemy) + p_rad: hurt_pilot(p, amount * 0.6)
			var reach := (maxf(p_rad, SpecialEnemies.DASH_MARGIN) if int(enemy.kind) in SpecialEnemies.DASH_KINDS else p_rad) + float(enemy.radius)
			var body_hit := centre.distance_to(Vector2(enemy.pos)) < reach
			var swept_hit := bool(enemy.get("swept_contact", false)) and segment_hits(enemy.previous_pos, enemy.pos, centre, reach)
			if body_hit or swept_hit:
				hurt_pilot(p, amount)
				if body_hit and int(enemy.kind) not in [4, 5, 26] and float(p.dash_time) <= 0.0:
					var gap := Vector2(p.pos) - Vector2(enemy.pos)
					var dist := gap.length()
					var normal := gap / dist if dist > 0.001 else Vector2.UP
					p.pos = Vector2(p.pos) + normal * maxf(0.0, reach - dist) * 0.6
					p.player_knock = normal * PUSH_SPEED * 0.6

func _step_coop_revives(dt: float) -> void:
	if dying or over: return
	var any_alive := false
	for p: RefCounted in pilots:
		if bool(p.is_alive()):
			any_alive = true
			break
	if not any_alive: return
	for d: RefCounted in pilots:
		if not bool(d.downed):
			d.auto_revive_timer = 0.0
			continue
		d.auto_revive_timer = float(d.auto_revive_timer) + dt
		var helper: RefCounted = null
		for h: RefCounted in pilots:
			if int(h.index) == int(d.index) or not bool(h.is_alive()): continue
			if Vector2(h.pos).distance_to(Vector2(d.pos)) <= COOP_REVIVE_RADIUS:
				helper = h
				break
		if helper != null:
			d.revive_progress = float(d.revive_progress) + dt
		else:
			d.revive_progress = maxf(0.0, float(d.revive_progress) - dt * 0.5)
		var by_helper := helper != null and float(d.revive_progress) >= COOP_REVIVE_TIME
		var by_auto := float(d.auto_revive_timer) >= CoopRules.AUTO_REVIVE_TIME
		if by_helper or by_auto:
			d.downed = false
			d.revive_progress = 0.0
			d.auto_revive_timer = 0.0
			d.hp = maxf(1.0, float(d.max_hp) * COOP_REVIVE_HP_RATIO)
			d.invincible = COOP_REVIVE_INVULN
			if int(d.index) == 0: d.sync_to_run(self)
			SpecialEnemies.MeteorShove.shove(self, Vector2(d.pos), REVIVE_PUSH_REACH, REVIVE_PUSH_POWER, {}, false)
			effect.emit("revive_burst", Vector2(d.pos), Vector2.ZERO, REVIVE_PUSH_REACH)
			feedback.emit("revive", Vector2(d.pos))
			if by_helper:
				CoopRules.add(coop_tally, int(helper.index), "revives", 1.0)

## Co-op pause gating: bot-only pauses immediately; multi-human pauses only when ALL humans open pause.
func set_human_pause(pilot_id: int, wants_pause: bool) -> bool:
	coop_human_pauses[pilot_id] = wants_pause
	var flags: Array = []
	for p: RefCounted in pilots:
		if bool(p.human): flags.append(bool(coop_human_pauses.get(int(p.index), false)))
	var bot_only := flags.size() <= 1
	return CoopRules.can_pause(flags, bot_only)

func _draw_cards_for_pilot(p: RefCounted, count: int) -> Array[Dictionary]:
	var p_attr := String(Ships.by_id(String(p.ship_id)).attr)
	var avail: Array[Dictionary] = CardRules.available(pool, p.owned, level, 0)
	return CardLines.draw(avail, p.stats, p.owned, level, p_attr, luck_multiplier(false), count, rng, true)

func coop_perk_paused() -> bool:
	if not is_multi_pilot(): return false
	var opens: Array = []
	for p: RefCounted in pilots: opens.append(bool(p.perk_open))
	return CoopRules.perk_pause(opens)

func set_pilot_perk_open(pilot_index: int, is_open: bool) -> bool:
	if pilot_index < 0 or pilot_index >= pilots.size(): return false
	pilots[pilot_index].perk_open = is_open
	return coop_perk_paused()

func pick_coop_card(pilot_index: int, card_index: int) -> bool:
	if over or not is_multi_pilot() or coop_draft.is_empty(): return false
	if pilot_index < 0 or pilot_index >= pilots.size(): return false
	var offer: Array = cards if pilot_index == 0 else (coop_draft.offers[pilot_index] as Array)
	if card_index < 0 or card_index >= offer.size(): return false
	var card: Dictionary = offer[card_index]
	if bool(card.get("destroyed", false)): return false
	var p_owned: Dictionary = owned if pilot_index == 0 else (pilots[pilot_index].owned as Dictionary)
	if int(p_owned.get(card.id, 0)) >= int(card.get("cap", 1)): return false
	if not CoopRules.pick(coop_draft, pilot_index, card_index): return false
	if pilot_index == 0:
		owned[card.id] = int(owned.get(card.id, 0)) + 1
		if card.has("line_id"):
			var key := CardLines.tier_key(String(card.line_id), int(card.line_index))
			line_picks[key] = int(line_picks.get(key, 0)) + 1
		if int(card.tier) >= 4: high_cards += 1
		stats[card.effect] = stat(card.effect) + float(card.value)
		_apply_card_effects(card)
		Glitch.picked(self, card)
		pilots[0].sync_from_run(self)
	else:
		pilots[pilot_index].apply_card(card)
	if CoopRules.draft_done(coop_draft):
		coop_draft = {}
		_close_draw()
		_check_level()
	return true

func cast_coop_special_vote(pilot_index: int, option_index: int) -> int:
	if not is_multi_pilot() or not special_draw or pilot_index < 0 or pilot_index >= pilots.size(): return -1
	if option_index < 0 or option_index >= cards.size(): return -1
	if coop_special_ballots.size() != pilots.size():
		coop_special_ballots = []
		for i in pilots.size(): coop_special_ballots.append(-1)
	coop_special_ballots[pilot_index] = option_index
	if coop_special_ballots.all(func(b: int) -> bool: return b >= 0):
		return resolve_coop_special_vote()
	return -1

func resolve_coop_special_vote() -> int:
	if not is_multi_pilot() or not special_draw or cards.is_empty(): return -1
	var winner := CoopRules.vote(cards.size(), coop_special_ballots, rng)
	if winner < 0 or winner >= cards.size(): return -1
	var chosen: Dictionary = cards[winner].duplicate(true)
	if not apply_special(winner): return -1
	for i in range(1, pilots.size()): _apply_special_to_pilot(pilots[i], chosen)
	coop_special_ballots = []
	for i in pilots.size(): coop_special_ballots.append(-1)
	return winner

func _apply_special_to_pilot(p: RefCounted, card: Dictionary) -> void:
	var stage := int(p.owned.get(card.id, 0))
	if stage >= int(card.cap): return
	var next_stage := stage + 1
	p.owned[card.id] = next_stage
	var eff := String(card.effect)
	var delta_fn := func(k: String) -> float:
		var d := CardRules.special_total(k, next_stage) - CardRules.special_total(k, stage)
		p.stats[k] = float(p.stat(k)) + d
		return d
	match eff:
		"damage":
			delta_fn.call("damage"); delta_fn.call("rate")
		"crit":
			delta_fn.call("crit"); delta_fn.call("crit_dmg")
		"hp":
			var g := float(delta_fn.call("hp"))
			p.max_hp = float(p.max_hp) + g
			p.hp = minf(float(p.max_hp), float(p.hp) + g)
			delta_fn.call("regen")
		"shield":
			var g := float(delta_fn.call("shield"))
			if float(p.shield_lock) <= 0.0: p.shield = minf(float(p.stat("shield")), float(p.shield) + g)
			delta_fn.call("shield_regen")
		"special_dash":
			delta_fn.call("special_dash")
			p.stamina = minf(float(p.max_stamina()), float(p.stamina) + CELL)
		"special_score":
			p.stats["special_score"] = CardRules.special_total("special_score", next_stage)
		"special_combo":
			p.stats["special_combo"] = 1.0
		_:
			delta_fn.call(eff)

func coop_report() -> Array:
	if coop_tally.is_empty(): return []
	var rows := CoopRules.report(coop_tally)
	for row: Dictionary in rows:
		var idx := int(row.pilot)
		if idx >= 0 and idx < pilots.size():
			var p: RefCounted = pilots[idx]
			row.name = String(p.name)
			row.ship_id = String(p.ship_id)
			row.score = int(score if idx == 0 else p.score)
			row.alive = bool(p.is_alive())
	return rows
