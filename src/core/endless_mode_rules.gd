class_name EndlessModeRules
extends RefCounted

const BOSS_CYCLE: Array[Dictionary] = [
	{"boss_id": "noodle_rex", "boss_name": "Noodle Rex", "hazard_type": "road_stomp"},
	{"boss_id": "frost_octozilla", "boss_name": "Frost Octo-Zilla", "hazard_type": "freeze_cell"},
	{"boss_id": "magma_dragon", "boss_name": "Magma Dragon", "hazard_type": "magma_sprint"},
]


static func build_wave_config(wave: int) -> Dictionary:
	var w: int = maxi(1, wave)
	var boss: Dictionary = BOSS_CYCLE[(w - 1) % BOSS_CYCLE.size()]
	return {
		"stage_id": 100 + w,
		"wave": w,
		"is_endless": true,
		"name": "Endless Wave %d" % w,
		"boss_id": str(boss["boss_id"]),
		"boss_name": str(boss["boss_name"]),
		"target_fullness": 800.0 + float(w - 1) * 350.0,
		"start_distance": 100.0,
		"max_distance": 120.0,
		"approach_speed": minf(4.6, 2.6 + float(w - 1) * 0.25),
		"knockback_per_100_fp": maxf(6.5, 8.5 - float(w - 1) * 0.2),
		"hazard_type": str(boss["hazard_type"]),
		"hazard_interval": maxf(9.0, 15.0 - float(w - 1) * 0.8),
		"coin_reward": 120 + (w - 1) * 40,
	}
