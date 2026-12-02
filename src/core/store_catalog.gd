class_name StoreCatalog
extends RefCounted

const BOOSTER_ORDER: Array[String] = ["tray_reroll", "mega_bowl", "turbo_freeze"]
const BOOSTERS: Dictionary = {
	"tray_reroll": {
		"id": "tray_reroll",
		"name": "Tray Reroll",
		"short": "REROLL",
		"desc": "Deal 3 fresh bento pieces instantly",
		"cost": 100,
		"icon": "reroll",
		"color": Color(0.24, 0.76, 0.96, 1.0),
	},
	"mega_bowl": {
		"id": "mega_bowl",
		"name": "Mega Bowl",
		"short": "MEGA",
		"desc": "Blast Kaiju for +160 FP & pushback",
		"cost": 150,
		"icon": "mega_bowl",
		"color": Color(0.98, 0.56, 0.18, 1.0),
	},
	"turbo_freeze": {
		"id": "turbo_freeze",
		"name": "Turbo Freeze",
		"short": "FREEZE",
		"desc": "Freeze Kaiju chase for 4.5 seconds",
		"cost": 125,
		"icon": "freeze",
		"color": Color(0.42, 0.88, 1.0, 1.0),
	},
}

const SKIN_ORDER: Array[String] = ["classic_red", "cyber_neon", "sakura_drift", "golden_shogun"]
const SKINS: Dictionary = {
	"classic_red": {
		"id": "classic_red",
		"name": "Classic Ramen Red",
		"cost": 0,
		"tint": Color(1.0, 1.0, 1.0, 1.0),
		"trail": Color(1.0, 0.86, 0.35, 1.0),
	},
	"cyber_neon": {
		"id": "cyber_neon",
		"name": "Cyber Tokyo Neon",
		"cost": 220,
		"tint": Color(0.58, 0.96, 1.0, 1.0),
		"trail": Color(0.25, 0.96, 1.0, 1.0),
	},
	"sakura_drift": {
		"id": "sakura_drift",
		"name": "Sakura Drift",
		"cost": 320,
		"tint": Color(1.0, 0.74, 0.90, 1.0),
		"trail": Color(1.0, 0.48, 0.78, 1.0),
	},
	"golden_shogun": {
		"id": "golden_shogun",
		"name": "Golden Shogun",
		"cost": 450,
		"tint": Color(1.0, 0.90, 0.45, 1.0),
		"trail": Color(1.0, 0.82, 0.18, 1.0),
	},
}


static func get_booster_ids() -> Array[String]:
	return BOOSTER_ORDER.duplicate()


static func get_booster_info(booster_id: String) -> Dictionary:
	return (BOOSTERS.get(booster_id, {}) as Dictionary).duplicate(true)


static func get_skin_ids() -> Array[String]:
	return SKIN_ORDER.duplicate()


static func get_skin_info(skin_id: String) -> Dictionary:
	return (SKINS.get(skin_id, SKINS["classic_red"]) as Dictionary).duplicate(true)


static func format_upgrade_green_delta(upgrade_id: String, current_level: int) -> String:
	if current_level >= UpgradeCatalog.MAX_LEVEL:
		return "MAX"
	match upgrade_id:
		"cannon_power":
			return "+18% POWER"
		"broth_heat":
			return "+20% COMBO"
		"turbo_speed":
			return "+12% SPEED"
		_:
			return "+1 LV"
