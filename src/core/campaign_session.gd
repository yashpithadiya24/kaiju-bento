class_name CampaignSession
extends RefCounted

var unlocked_stage: int = 1
var coins: int = 0
var completed_stages: Dictionary = {}


func is_stage_unlocked(stage_id: int) -> bool:
	return stage_id >= 1 and stage_id <= unlocked_stage and stage_id <= StageCatalog.get_stage_count()


func get_stage_stars(stage_id: int) -> int:
	return int(completed_stages.get(stage_id, 0))


func record_victory(stage_id: int, distance_ratio: float) -> Dictionary:
	var cfg: Dictionary = StageCatalog.get_stage(stage_id)
	var reward: int = int(cfg.get("coin_reward", 100))
	var stars: int = 1
	if distance_ratio >= 0.55:
		stars = 3
	elif distance_ratio >= 0.25:
		stars = 2

	coins += reward
	var prev_stars: int = get_stage_stars(stage_id)
	completed_stages[stage_id] = maxi(prev_stars, stars)

	var max_stage: int = StageCatalog.get_stage_count()
	if stage_id >= unlocked_stage and unlocked_stage < max_stage:
		unlocked_stage = mini(max_stage, stage_id + 1)

	var next_id: int = stage_id + 1 if stage_id < max_stage else -1
	return {
		"stage_id": stage_id,
		"coins_earned": reward,
		"total_coins": coins,
		"stars": stars,
		"unlocked_stage": unlocked_stage,
		"next_stage_id": next_id,
	}
