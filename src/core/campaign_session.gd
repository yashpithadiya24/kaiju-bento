class_name CampaignSession
extends RefCounted

var unlocked_stage: int = 1
var coins: int = 0
var completed_stages: Dictionary = {}
var upgrade_levels: Dictionary = {"cannon_power": 0, "broth_heat": 0, "turbo_speed": 0}
var settings: Dictionary = {"muted": false, "haptics_enabled": true}
var endless_best_wave: int = 0
var tutorial_seen: bool = false
var boosters: Dictionary = {"tray_reroll": 1, "mega_bowl": 0, "turbo_freeze": 0}
var unlocked_skins: Array[String] = ["classic_red"]
var equipped_skin: String = "classic_red"

func reset() -> void:
	unlocked_stage = 1
	coins = 0
	completed_stages = {}
	upgrade_levels = {"cannon_power": 0, "broth_heat": 0, "turbo_speed": 0}
	settings = {"muted": false, "haptics_enabled": true}
	endless_best_wave = 0
	tutorial_seen = false
	boosters = {"tray_reroll": 1, "mega_bowl": 0, "turbo_freeze": 0}
	unlocked_skins = ["classic_red"]
	equipped_skin = "classic_red"

func to_dict() -> Dictionary:
	var stages_out: Dictionary = {}
	for sid: Variant in completed_stages.keys():
		stages_out[str(sid)] = int(completed_stages[sid])
	return {
		"schema_version": 1, "unlocked_stage": unlocked_stage, "coins": coins,
		"completed_stages": stages_out, "upgrade_levels": upgrade_levels.duplicate(),
		"settings": settings.duplicate(), "endless_best_wave": endless_best_wave,
		"tutorial_seen": tutorial_seen, "boosters": boosters.duplicate(),
		"unlocked_skins": unlocked_skins.duplicate(), "equipped_skin": equipped_skin,
	}

func from_dict(data: Dictionary) -> void:
	reset()
	if data.is_empty(): return
	var max_stage: int = StageCatalog.get_stage_count()
	unlocked_stage = clampi(int(data.get("unlocked_stage", 1)), 1, max_stage)
	coins = maxi(0, int(data.get("coins", 0)))
	var raw_stages: Variant = data.get("completed_stages", {})
	if raw_stages is Dictionary:
		for key: Variant in (raw_stages as Dictionary).keys():
			var sid: int = int(str(key))
			if sid >= 1 and sid <= max_stage:
				completed_stages[sid] = clampi(int((raw_stages as Dictionary)[key]), 0, 3)
	var raw_upgrades: Variant = data.get("upgrade_levels", {})
	if raw_upgrades is Dictionary:
		for uid: String in UpgradeCatalog.get_upgrade_ids():
			upgrade_levels[uid] = clampi(int((raw_upgrades as Dictionary).get(uid, 0)), 0, UpgradeCatalog.MAX_LEVEL)
	var raw_settings: Variant = data.get("settings", {})
	if raw_settings is Dictionary:
		settings["muted"] = bool((raw_settings as Dictionary).get("muted", false))
		settings["haptics_enabled"] = bool((raw_settings as Dictionary).get("haptics_enabled", true))
	endless_best_wave = maxi(0, int(data.get("endless_best_wave", 0)))
	tutorial_seen = bool(data.get("tutorial_seen", false))
	var raw_boosters: Variant = data.get("boosters", {})
	if raw_boosters is Dictionary:
		for bid: String in StoreCatalog.get_booster_ids():
			boosters[bid] = maxi(0, int((raw_boosters as Dictionary).get(bid, boosters[bid])))
	var raw_skins: Variant = data.get("unlocked_skins", [])
	if raw_skins is Array:
		var valid_skins: Array[String] = StoreCatalog.get_skin_ids()
		for raw_s: Variant in (raw_skins as Array):
			var sid_s: String = str(raw_s)
			if valid_skins.has(sid_s) and not unlocked_skins.has(sid_s): unlocked_skins.append(sid_s)
	var eq: String = str(data.get("equipped_skin", "classic_red"))
	equipped_skin = eq if is_skin_unlocked(eq) else "classic_red"

func is_endless_unlocked() -> bool: return get_stage_stars(StageCatalog.get_stage_count()) > 0
func grant_bonus_coins(amount: int) -> int: coins += maxi(0, amount); return coins
func spend_coins(amount: int) -> bool:
	if amount <= 0 or coins < amount: return false
	coins -= amount
	return true

func get_booster_count(booster_id: String) -> int: return maxi(0, int(boosters.get(booster_id, 0)))
func add_booster(booster_id: String, qty: int = 1) -> int:
	if StoreCatalog.get_booster_info(booster_id).is_empty() or qty <= 0: return get_booster_count(booster_id)
	boosters[booster_id] = get_booster_count(booster_id) + qty
	return int(boosters[booster_id])
func consume_booster(booster_id: String) -> bool:
	var cnt: int = get_booster_count(booster_id)
	if cnt <= 0: return false
	boosters[booster_id] = cnt - 1
	return true
func purchase_booster(booster_id: String) -> bool:
	var info: Dictionary = StoreCatalog.get_booster_info(booster_id)
	if info.is_empty(): return false
	var cost: int = int(info.get("cost", 0))
	if cost <= 0 or not spend_coins(cost): return false
	add_booster(booster_id, 1)
	return true

func grant_free_upgrade(upgrade_id: String) -> Dictionary:
	var current_lv: int = get_upgrade_level(upgrade_id)
	if UpgradeCatalog.get_upgrade_info(upgrade_id).is_empty() or current_lv >= UpgradeCatalog.MAX_LEVEL:
		return {"granted": false, "upgrade_id": upgrade_id, "new_level": current_lv}
	var new_lv: int = current_lv + 1
	upgrade_levels[upgrade_id] = new_lv
	return {"granted": true, "upgrade_id": upgrade_id, "new_level": new_lv}

func is_skin_unlocked(skin_id: String) -> bool: return unlocked_skins.has(skin_id)
func purchase_or_equip_skin(skin_id: String) -> Dictionary:
	var info: Dictionary = StoreCatalog.get_skin_info(skin_id)
	if str(info.get("id", "")) != skin_id: return {"ok": false, "purchased": false, "equipped": equipped_skin}
	if is_skin_unlocked(skin_id):
		equipped_skin = skin_id
		return {"ok": true, "purchased": false, "equipped": equipped_skin}
	var cost: int = int(info.get("cost", 0))
	if cost > 0 and not spend_coins(cost): return {"ok": false, "purchased": false, "equipped": equipped_skin}
	unlocked_skins.append(skin_id)
	equipped_skin = skin_id
	return {"ok": true, "purchased": true, "equipped": equipped_skin}

func record_endless_wave(wave: int, coins_earned: int) -> Dictionary:
	endless_best_wave = maxi(endless_best_wave, wave)
	var earned: int = maxi(0, coins_earned)
	coins += earned
	return {"wave": wave, "best_wave": endless_best_wave, "coins_earned": earned, "total_coins": coins}

func get_upgrade_level(upgrade_id: String) -> int: return clampi(int(upgrade_levels.get(upgrade_id, 0)), 0, UpgradeCatalog.MAX_LEVEL)
func can_purchase_upgrade(upgrade_id: String) -> bool:
	var cost: int = UpgradeCatalog.get_next_cost(upgrade_id, get_upgrade_level(upgrade_id))
	return cost > 0 and coins >= cost
func purchase_upgrade(upgrade_id: String) -> Dictionary:
	var current_lv: int = get_upgrade_level(upgrade_id)
	if not can_purchase_upgrade(upgrade_id):
		return {"purchased": false, "upgrade_id": upgrade_id, "new_level": current_lv, "coins_left": coins}
	coins -= UpgradeCatalog.get_next_cost(upgrade_id, current_lv)
	var new_lv: int = current_lv + 1
	upgrade_levels[upgrade_id] = new_lv
	return {"purchased": true, "upgrade_id": upgrade_id, "new_level": new_lv, "coins_left": coins}
func get_upgrade_modifiers() -> Dictionary: return UpgradeCatalog.compute_modifiers(upgrade_levels)
func is_stage_unlocked(stage_id: int) -> bool: return stage_id >= 1 and stage_id <= unlocked_stage and stage_id <= StageCatalog.get_stage_count()
func get_stage_stars(stage_id: int) -> int: return int(completed_stages.get(stage_id, 0))
func record_victory(stage_id: int, distance_ratio: float) -> Dictionary:
	var cfg: Dictionary = StageCatalog.get_stage(stage_id)
	var reward: int = int(cfg.get("coin_reward", 100))
	var stars: int = 3 if distance_ratio >= 0.55 else (2 if distance_ratio >= 0.25 else 1)
	coins += reward
	completed_stages[stage_id] = maxi(get_stage_stars(stage_id), stars)
	var max_stage: int = StageCatalog.get_stage_count()
	if stage_id >= unlocked_stage and unlocked_stage < max_stage: unlocked_stage = mini(max_stage, stage_id + 1)
	var next_id: int = stage_id + 1 if stage_id < max_stage else -1
	return {"stage_id": stage_id, "coins_earned": reward, "total_coins": coins, "stars": stars, "unlocked_stage": unlocked_stage, "next_stage_id": next_id}
