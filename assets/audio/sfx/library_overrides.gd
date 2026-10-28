extends RefCounted
## Curated ElevenLabs layer: lighter frequent cues, weight reserved for major events.
const CUES := {
	"shoot": [preload("res://assets/audio/sfx/09_generated_light/shoot_refined_01.wav"), preload("res://assets/audio/sfx/09_generated_light/shoot_refined_02.wav"), preload("res://assets/audio/sfx/09_generated_light/shoot_refined_03.wav")],
	"drone": [preload("res://assets/audio/sfx/09_generated_light/drone_01.wav")],
	"hit_enemy": [preload("res://assets/audio/sfx/09_generated_light/hit_enemy_01.wav"), preload("res://assets/audio/sfx/09_generated_light/hit_enemy_02.wav"), preload("res://assets/audio/sfx/09_generated_light/hit_enemy_03.wav")],
	"hurt": [preload("res://assets/audio/sfx/09_generated_light/hurt_01.wav")],
	"enemy_dash": [preload("res://assets/audio/sfx/09_generated_light/enemy_dash_01.wav"), preload("res://assets/audio/sfx/09_generated_light/enemy_dash_02.wav"), preload("res://assets/audio/sfx/09_generated_light/enemy_dash_03.wav"), preload("res://assets/audio/sfx/09_generated_light/enemy_dash_04.wav")],
	"rush": [preload("res://assets/audio/sfx/09_generated_light/rush_01.wav"), preload("res://assets/audio/sfx/09_generated_light/rush_02.wav"), preload("res://assets/audio/sfx/09_generated_light/rush_03.wav"), preload("res://assets/audio/sfx/09_generated_light/rush_04.wav")],
	"teleport": [preload("res://assets/audio/sfx/09_generated_light/teleport_01.wav")],
	"explosion": [preload("res://assets/audio/sfx/09_generated_light/explosion_01.wav")],
	"mine": [preload("res://assets/audio/sfx/09_generated_light/mine_refined_01.wav")],
	"wave": [preload("res://assets/audio/sfx/09_generated_light/wave_01.wav")],
	"gravity_pull": [preload("res://assets/audio/sfx/09_generated_light/gravity_pull_01.wav")],
	"shield_hit": [preload("res://assets/audio/sfx/09_generated_light/shield_hit_refined_01.wav")],
	"shield_break": [preload("res://assets/audio/sfx/09_generated_light/shield_break_01.wav")],
	"sniper": [preload("res://assets/audio/sfx/09_generated_light/sniper_01.wav")],
	"laser": [preload("res://assets/audio/sfx/09_generated_light/laser_refined_01.wav")],
	"boss_skill": [preload("res://assets/audio/sfx/09_generated_light/boss_skill_01.wav")],
	"boss_laser": [preload("res://assets/audio/sfx/09_generated_light/boss_laser_01.wav")],
	"boss_phase": [preload("res://assets/audio/sfx/09_generated_light/boss_phase_01.wav")],
	"boss_defeated": [preload("res://assets/audio/sfx/09_generated_light/boss_defeated_01.wav")],
	# Card flip deliberately stays on the original library cue.
}

## Cues introduced by the expanded enemy/card sound pass. These use the same
## schema as library.gd, so the director can treat built-in and generated cues alike.
const NEW_CUES := {
	# One familiar flip timbre rises gently through 일반→에픽.  전설 and above
	# keep the rising pitch but add an anticipation roll and the existing rare sting.
	"card_reveal_0": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 3, "voices": 2, "cooldown": 0.04, "pitch": 0.90},
	"card_reveal_1": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 3, "voices": 2, "cooldown": 0.04, "pitch": 0.98},
	"card_reveal_2": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 3, "voices": 2, "cooldown": 0.04, "pitch": 1.07},
	"card_reveal_3": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 3, "voices": 2, "cooldown": 0.04, "pitch": 1.16},
	"card_reveal_4": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 4, "voices": 2, "cooldown": 0.04, "pitch": 1.22},
	"card_reveal_5": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 4, "voices": 2, "cooldown": 0.04, "pitch": 1.30},
	"card_reveal_6": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 5, "voices": 2, "cooldown": 0.04, "pitch": 1.38},
	"card_reveal_7": {"streams": [preload("res://assets/audio/sfx/05_성장보상/card_flip_01.wav")], "bus": "Hit", "priority": 5, "voices": 2, "cooldown": 0.04, "pitch": 1.46},
	"card_roll": {"streams": [preload("res://assets/audio/sfx/09_generated_light/card_roll_clean_01.wav")], "bus": "Hit", "priority": 4, "voices": 1, "cooldown": 0.45},
	"enemy_single_shot": {"streams": [preload("res://assets/audio/sfx/09_generated_light/enemy_single_clean_01.wav")], "bus": "Enemy", "priority": 2, "voices": 1, "cooldown": 0.08},
	"enemy_rapid_shot": {"streams": [preload("res://assets/audio/sfx/09_generated_light/enemy_rapid_clean_01.wav")], "bus": "Enemy", "priority": 2, "voices": 1, "cooldown": 0.055},
	"enemy_scatter_shot": {"streams": [preload("res://assets/audio/sfx/09_generated_light/enemy_scatter_clean_01.wav")], "bus": "Enemy", "priority": 2, "voices": 1, "cooldown": 0.12},
	"pulse_core_shot": {"streams": [preload("res://assets/audio/sfx/09_generated_light/pulse_core_clean_01.wav")], "bus": "Enemy", "priority": 2, "voices": 1, "cooldown": 0.12},
	"flame_shoot": {"streams": [preload("res://assets/audio/sfx/09_generated_light/flame_clean_01.wav")], "bus": "Shot", "priority": 2, "voices": 2, "cooldown": 0.075},
	"ship_special": {"streams": [preload("res://assets/audio/sfx/09_generated_light/ship_special_clean_01.wav"), preload("res://assets/audio/sfx/09_generated_light/ship_special_clean_02.wav")], "bus": "Shot", "priority": 3, "voices": 1, "cooldown": 0.12},
	"orion_disrupt": {"streams": [preload("res://assets/audio/sfx/09_generated_light/shoot_refined_02.wav")], "bus": "Shot", "priority": 3, "voices": 1, "cooldown": 0.07, "pitch": 0.82},
	"warning_general": {"streams": [preload("res://assets/audio/sfx/09_generated_light/warning_general_01.wav")], "bus": "Enemy", "priority": 4, "voices": 1, "cooldown": 0.45},
	"warning_lethal": {"streams": [preload("res://assets/audio/sfx/09_generated_light/warning_lethal_01.wav")], "bus": "Enemy", "priority": 6, "voices": 1, "cooldown": 0.3},
	# The sniper uses the same concise identity at a lower, less fatiguing level.
	"warning_sniper": {"streams": [preload("res://assets/audio/sfx/09_generated_light/warning_lethal_01.wav")], "bus": "Enemy", "priority": 4, "voices": 1, "cooldown": 0.3},
	"infected_rift_form": {"streams": [preload("res://assets/audio/sfx/09_generated_light/infected_rift_form_01.wav")], "bus": "Enemy", "priority": 5, "voices": 1, "cooldown": 1.5},
	"infected_emerge": {"streams": [preload("res://assets/audio/sfx/09_generated_light/infected_emerge_01.wav")], "bus": "Enemy", "priority": 5, "voices": 1, "cooldown": 0.8},
	"infected_death": {"streams": [preload("res://assets/audio/sfx/09_generated_light/infected_death_01.wav")], "bus": "Enemy", "priority": 4, "voices": 1, "cooldown": 0.25},
	"blackhole_loop": {"streams": [preload("res://assets/audio/sfx/09_generated_light/blackhole_loop_01.wav")], "bus": "Enemy", "priority": 3, "voices": 1, "cooldown": 0.28},
	"blackhole_collapse": {"streams": [preload("res://assets/audio/sfx/09_generated_light/blackhole_collapse_01.wav")], "bus": "Enemy", "priority": 5, "voices": 1, "cooldown": 0.8},
	"projectile_curve": {"streams": [preload("res://assets/audio/sfx/09_generated_light/projectile_curve_01.wav")], "bus": "Enemy", "priority": 2, "voices": 1, "cooldown": 0.25},
	"crystal_break": {"streams": [preload("res://assets/audio/sfx/09_generated_light/crystal_break_refined_01.wav")], "bus": "Shield", "priority": 4, "voices": 1, "cooldown": 0.15},
	"card_failure": {"streams": [preload("res://assets/audio/sfx/09_generated_light/card_failure_01.wav")], "bus": "Hit", "priority": 4, "voices": 1, "cooldown": 0.25},
}
