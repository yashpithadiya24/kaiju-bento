class_name TrayGenerator
extends RefCounted

const TRAY_SIZE: int = 3
const HIGH_OCCUPANCY_THRESHOLD: float = 0.65
const FLAVOR_CLUSTER_CHANCE: float = 0.35

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_value: int = -1) -> void:
	if seed_value >= 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()


func deal_tray(board: BoardState, allowed_flavors: Array[int] = []) -> Array[Dictionary]:
	var flavors: Array[int] = _resolve_flavors(allowed_flavors)
	var all_shapes: PackedStringArray = PieceCatalog.get_all_shape_ids()
	var placeable_shapes: PackedStringArray = _get_placeable_shapes(board, all_shapes)
	var occupancy_ratio: float = 0.0
	if board != null:
		occupancy_ratio = float(board.get_occupied_count()) / float(BoardState.CELL_COUNT)

	var chosen_shapes: Array[String] = []
	var guaranteed_slot: int = _rng.randi_range(0, TRAY_SIZE - 1)

	for slot: int in range(TRAY_SIZE):
		var pool: PackedStringArray = all_shapes
		if slot == guaranteed_slot and not placeable_shapes.is_empty():
			pool = placeable_shapes
		var shape_id: String = _pick_weighted_shape(pool, occupancy_ratio, chosen_shapes)
		chosen_shapes.append(shape_id)

	var tray: Array[Dictionary] = []
	var prev_flavor: int = PieceCatalog.Flavor.NONE
	for shape_id: String in chosen_shapes:
		var flavor: int = _pick_flavor(flavors, prev_flavor)
		prev_flavor = flavor
		tray.append(PieceCatalog.create_piece(shape_id, flavor))

	return tray


static func has_remaining_pieces(tray: Array[Dictionary]) -> bool:
	for piece: Dictionary in tray:
		if not piece.is_empty():
			return true
	return false


static func count_placeable_in_tray(board: BoardState, tray: Array[Dictionary]) -> int:
	if board == null:
		return 0
	var count: int = 0
	for piece: Dictionary in tray:
		if not piece.is_empty() and GridRules.has_any_valid_placement(board, piece):
			count += 1
	return count


static func is_game_over(board: BoardState, tray: Array[Dictionary]) -> bool:
	if board == null or not has_remaining_pieces(tray):
		return false
	return count_placeable_in_tray(board, tray) == 0


func _resolve_flavors(allowed_flavors: Array[int]) -> Array[int]:
	var valid: Array[int] = []
	for flv: int in allowed_flavors:
		if PieceCatalog.is_valid_flavor(flv):
			valid.append(flv)
	if valid.is_empty():
		return PieceCatalog.FLAVOR_IDS.duplicate()
	return valid


func _get_placeable_shapes(board: BoardState, shape_ids: PackedStringArray) -> PackedStringArray:
	var placeable: PackedStringArray = PackedStringArray()
	if board == null:
		return placeable
	for shape_id: String in shape_ids:
		var probe: Dictionary = PieceCatalog.create_piece(shape_id, PieceCatalog.Flavor.BROTH)
		if GridRules.has_any_valid_placement(board, probe):
			placeable.append(shape_id)
	return placeable


func _pick_weighted_shape(
	pool: PackedStringArray,
	occupancy_ratio: float,
	already_chosen: Array[String]
) -> String:
	if pool.is_empty():
		return "dot_1x1"
	if pool.size() == 1:
		return pool[0]

	var weights: PackedFloat32Array = PackedFloat32Array()
	var total_weight: float = 0.0
	for shape_id: String in pool:
		var w: float = PieceCatalog.get_shape_weight(shape_id)
		var tier: String = PieceCatalog.get_shape_tier(shape_id)
		if occupancy_ratio >= HIGH_OCCUPANCY_THRESHOLD:
			if tier == "small":
				w *= 2.0
			elif tier == "large":
				w *= 0.35
		if already_chosen.has(shape_id):
			w *= 0.25
		weights.append(w)
		total_weight += w

	var roll: float = _rng.randf() * total_weight
	var acc: float = 0.0
	for i: int in range(pool.size()):
		acc += weights[i]
		if roll <= acc:
			return pool[i]
	return pool[pool.size() - 1]


func _pick_flavor(flavors: Array[int], prev_flavor: int) -> int:
	if flavors.size() == 1:
		return flavors[0]
	if prev_flavor != PieceCatalog.Flavor.NONE and flavors.has(prev_flavor):
		if _rng.randf() < FLAVOR_CLUSTER_CHANCE:
			return prev_flavor
	return flavors[_rng.randi_range(0, flavors.size() - 1)]
