class_name UpgradeCatalog
extends RefCounted

const MAX_LEVEL: int = 5
const LEVEL_COSTS: Array[int] = [80, 150, 240, 360, 520]

const UPGRADES: Dictionary = {
	"cannon_power": {
		"id": "cannon_power",
		"name": "Cannon Power",
		"desc": "+18% fullness per ramen bowl",
		"step": 0.18,
	},
	"broth_heat": {
		"id": "broth_heat",
		"name": "Broth Heat",
		"desc": "+20% pure-flavor combo bonus",
		"step": 0.20,
	},
	"turbo_speed": {
		"id": "turbo_speed",
		"name": "Turbo Speed",
		"desc": "+12% truck speed (slower Kaiju chase)",
		"step": 0.12,
	},
}

const UPGRADE_ORDER: Array[String] = [
	"cannon_power",
	"broth_heat",
	"turbo_speed",
]


static func get_upgrade_ids() -> Array[String]:
	return UPGRADE_ORDER.duplicate()


static func get_upgrade_info(upgrade_id: String) -> Dictionary:
	if not UPGRADES.has(upgrade_id):
		return {}
	return (UPGRADES[upgrade_id] as Dictionary).duplicate(true)


static func get_next_cost(upgrade_id: String, current_level: int) -> int:
	if not UPGRADES.has(upgrade_id):
		return -1
	if current_level < 0 or current_level >= MAX_LEVEL:
		return -1
	return LEVEL_COSTS[current_level]


static func compute_modifiers(upgrade_levels: Dictionary) -> Dictionary:
	var cannon_lv: int = clampi(int(upgrade_levels.get("cannon_power", 0)), 0, MAX_LEVEL)
	var broth_lv: int = clampi(int(upgrade_levels.get("broth_heat", 0)), 0, MAX_LEVEL)
	var turbo_lv: int = clampi(int(upgrade_levels.get("turbo_speed", 0)), 0, MAX_LEVEL)
	return {
		"cannon_power_mult": 1.0 + float(cannon_lv) * float(UPGRADES["cannon_power"]["step"]),
		"broth_heat_bonus": float(broth_lv) * float(UPGRADES["broth_heat"]["step"]),
		"turbo_speed_mult": 1.0 + float(turbo_lv) * float(UPGRADES["turbo_speed"]["step"]),
	}


static func format_stat_value(upgrade_id: String, level: int) -> String:
	var lv: int = clampi(level, 0, MAX_LEVEL)
	match upgrade_id:
		"cannon_power":
			return "%.2fx" % (1.0 + float(lv) * 0.18)
		"broth_heat":
			return "+%d%%" % int(round((0.50 + float(lv) * 0.20) * 100.0))
		"turbo_speed":
			return "%.2fx" % (1.0 + float(lv) * 0.12)
		_:
			return "Lv %d" % lv
