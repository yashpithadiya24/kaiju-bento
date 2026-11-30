class_name StageCatalog
extends RefCounted

const STAGES: Array[Dictionary] = [
	{
		"stage_id": 1,
		"name": "Bayshore Warmup",
		"boss_id": "noodle_rex",
		"boss_name": "Noodle Rex",
		"target_fullness": 600.0,
		"start_distance": 100.0,
		"max_distance": 120.0,
		"approach_speed": 2.2,
		"knockback_per_100_fp": 9.0,
		"hazard_type": "road_stomp",
		"hazard_interval": 18.0,
		"coin_reward": 100,
	},
	{
		"stage_id": 2,
		"name": "Rainbow Bridge Rush",
		"boss_id": "noodle_rex",
		"boss_name": "Noodle Rex",
		"target_fullness": 900.0,
		"start_distance": 100.0,
		"max_distance": 120.0,
		"approach_speed": 2.7,
		"knockback_per_100_fp": 8.5,
		"hazard_type": "road_stomp",
		"hazard_interval": 15.0,
		"coin_reward": 150,
	},
	{
		"stage_id": 3,
		"name": "Odaiba Frost Pier",
		"boss_id": "frost_octozilla",
		"boss_name": "Frost Octo-Zilla",
		"target_fullness": 1200.0,
		"start_distance": 100.0,
		"max_distance": 120.0,
		"approach_speed": 2.9,
		"knockback_per_100_fp": 8.0,
		"hazard_type": "freeze_cell",
		"hazard_interval": 15.0,
		"coin_reward": 220,
	},
	{
		"stage_id": 4,
		"name": "Glacier Expressway",
		"boss_id": "frost_octozilla",
		"boss_name": "Frost Octo-Zilla",
		"target_fullness": 1550.0,
		"start_distance": 100.0,
		"max_distance": 120.0,
		"approach_speed": 3.2,
		"knockback_per_100_fp": 7.5,
		"hazard_type": "freeze_cell",
		"hazard_interval": 13.0,
		"coin_reward": 300,
	},
	{
		"stage_id": 5,
		"name": "Volcanic Overpass",
		"boss_id": "magma_dragon",
		"boss_name": "Magma Dragon",
		"target_fullness": 1950.0,
		"start_distance": 100.0,
		"max_distance": 120.0,
		"approach_speed": 3.5,
		"knockback_per_100_fp": 7.5,
		"hazard_type": "magma_sprint",
		"hazard_interval": 14.0,
		"coin_reward": 400,
	},
	{
		"stage_id": 6,
		"name": "Tokyo Bay Finale",
		"boss_id": "magma_dragon",
		"boss_name": "Magma Dragon",
		"target_fullness": 2400.0,
		"start_distance": 96.0,
		"max_distance": 120.0,
		"approach_speed": 3.7,
		"knockback_per_100_fp": 7.0,
		"hazard_type": "magma_sprint",
		"hazard_interval": 12.0,
		"coin_reward": 550,
	},
]


static func get_stage_count() -> int:
	return STAGES.size()


static func get_stage(stage_id: int) -> Dictionary:
	for stage: Dictionary in STAGES:
		if int(stage["stage_id"]) == stage_id:
			return stage.duplicate(true)
	return {}


static func get_all_stages() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for stage: Dictionary in STAGES:
		result.append(stage.duplicate(true))
	return result
