class_name SpriteRegistry
extends RefCounted

const PATH_SKY: String = "res://assets/sprites/bg/tokyo_sunset_sky.png"
const PATH_SKYLINE: String = "res://assets/sprites/bg/tokyo_skyline_far.png"
const PATH_MECH_TRUCK: String = "res://assets/sprites/actors/mech_truck.png"
const PATH_RAMEN_BOWL: String = "res://assets/sprites/actors/ramen_bowl.png"
const PATH_CHEF_PORTRAIT: String = "res://assets/sprites/ui/chef_portrait.png"
const PATH_APP_ICON: String = "res://assets/sprites/ui/app_icon.png"

const TILE_PATHS: Dictionary = {
	PieceCatalog.Flavor.BROTH: "res://assets/sprites/tiles/tile_broth.png",
	PieceCatalog.Flavor.TEMPURA: "res://assets/sprites/tiles/tile_tempura.png",
	PieceCatalog.Flavor.CHIVE: "res://assets/sprites/tiles/tile_chive.png",
	PieceCatalog.Flavor.CHILI: "res://assets/sprites/tiles/tile_chili.png",
	PieceCatalog.Flavor.NARUTO: "res://assets/sprites/tiles/tile_naruto.png",
	PieceCatalog.Flavor.EGG: "res://assets/sprites/tiles/tile_egg.png",
}

const EXPR_SUFFIXES: Dictionary = {
	KaijuActor.KaijuExpression.HANGRY: "hangry",
	KaijuActor.KaijuExpression.CHEWING: "chewing",
	KaijuActor.KaijuExpression.STARRY_EYED: "starry",
}

const BOSS_IDS: Array[String] = [
	"noodle_rex",
	"frost_octozilla",
	"magma_dragon",
]

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func load_texture(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _cache.has(path):
		return _cache[path] as Texture2D
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex != null:
		_cache[path] = tex
	return tex


static func get_sky_texture() -> Texture2D:
	return load_texture(PATH_SKY)


static func get_skyline_texture() -> Texture2D:
	return load_texture(PATH_SKYLINE)


static func get_mech_truck_texture() -> Texture2D:
	return load_texture(PATH_MECH_TRUCK)


static func get_ramen_bowl_texture() -> Texture2D:
	return load_texture(PATH_RAMEN_BOWL)


static func get_chef_portrait_texture() -> Texture2D:
	return load_texture(PATH_CHEF_PORTRAIT)


static func get_app_icon_texture() -> Texture2D:
	return load_texture(PATH_APP_ICON)


static func get_tile_texture(flavor_id: int) -> Texture2D:
	if not TILE_PATHS.has(flavor_id):
		return null
	return load_texture(str(TILE_PATHS[flavor_id]))


static func get_kaiju_path(boss_id: String, expr: int) -> String:
	var clean_boss: String = boss_id if BOSS_IDS.has(boss_id) else "noodle_rex"
	var suffix: String = str(EXPR_SUFFIXES.get(expr, "hangry"))
	return "res://assets/sprites/kaiju/%s_%s.png" % [clean_boss, suffix]


static func get_kaiju_texture(boss_id: String, expr: int) -> Texture2D:
	return load_texture(get_kaiju_path(boss_id, expr))


static func get_all_expected_paths() -> Array[String]:
	var paths: Array[String] = [
		PATH_SKY,
		PATH_SKYLINE,
		PATH_MECH_TRUCK,
		PATH_RAMEN_BOWL,
		PATH_CHEF_PORTRAIT,
		PATH_APP_ICON,
	]
	for flv: int in PieceCatalog.FLAVOR_IDS:
		paths.append(str(TILE_PATHS[flv]))
	for b: String in BOSS_IDS:
		for expr: int in [
			KaijuActor.KaijuExpression.HANGRY,
			KaijuActor.KaijuExpression.CHEWING,
			KaijuActor.KaijuExpression.STARRY_EYED,
		]:
			paths.append(get_kaiju_path(b, expr))
	return paths
