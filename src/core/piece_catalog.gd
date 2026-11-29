class_name PieceCatalog
extends RefCounted

enum Flavor {
	NONE = 0,
	BROTH = 1,
	TEMPURA = 2,
	CHIVE = 3,
	CHILI = 4,
	NARUTO = 5,
	EGG = 6,
}

const FLAVOR_IDS: Array[int] = [
	Flavor.BROTH,
	Flavor.TEMPURA,
	Flavor.CHIVE,
	Flavor.CHILI,
	Flavor.NARUTO,
	Flavor.EGG,
]

const FLAVOR_NAMES: Dictionary = {
	Flavor.NONE: "None",
	Flavor.BROTH: "Broth",
	Flavor.TEMPURA: "Tempura",
	Flavor.CHIVE: "Chive",
	Flavor.CHILI: "Chili",
	Flavor.NARUTO: "Naruto",
	Flavor.EGG: "Egg",
}

const SHAPES: Dictionary = {
	"dot_1x1": {"tier": "small", "weight": 0.9, "cells": [Vector2i(0, 0)]},
	"line_2h": {"tier": "small", "weight": 1.2, "cells": [Vector2i(0, 0), Vector2i(1, 0)]},
	"line_2v": {"tier": "small", "weight": 1.2, "cells": [Vector2i(0, 0), Vector2i(0, 1)]},
	"line_3h": {"tier": "small", "weight": 1.3, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]},
	"line_3v": {"tier": "small", "weight": 1.3, "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]},
	"corner_3_tl": {"tier": "small", "weight": 1.1, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]},
	"corner_3_br": {"tier": "small", "weight": 1.1, "cells": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	"square_2x2": {"tier": "medium", "weight": 1.4, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	"line_4h": {"tier": "medium", "weight": 1.0, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]},
	"line_4v": {"tier": "medium", "weight": 1.0, "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)]},
	"t_4_up": {"tier": "medium", "weight": 1.0, "cells": [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]},
	"t_4_down": {"tier": "medium", "weight": 1.0, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, 1)]},
	"l_4_right": {"tier": "medium", "weight": 1.0, "cells": [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 2)]},
	"l_4_left": {"tier": "medium", "weight": 1.0, "cells": [Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(0, 2)]},
	"s_4": {"tier": "medium", "weight": 0.85, "cells": [Vector2i(1, 0), Vector2i(2, 0), Vector2i(0, 1), Vector2i(1, 1)]},
	"z_4": {"tier": "medium", "weight": 0.85, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 1)]},
	"line_5h": {"tier": "large", "weight": 0.65, "cells": [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0)]},
	"square_3x3": {
		"tier": "large",
		"weight": 0.55,
		"cells": [
			Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0),
			Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1),
			Vector2i(0, 2), Vector2i(1, 2), Vector2i(2, 2),
		],
	},
}


static func is_valid_flavor(flavor_id: int) -> bool:
	return flavor_id >= Flavor.BROTH and flavor_id <= Flavor.EGG


static func get_flavor_name(flavor_id: int) -> String:
	return str(FLAVOR_NAMES.get(flavor_id, "None"))


static func get_all_shape_ids() -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	for key: String in SHAPES.keys():
		ids.append(key)
	return ids


static func has_shape(shape_id: String) -> bool:
	return SHAPES.has(shape_id)


static func get_shape_cells(shape_id: String) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not SHAPES.has(shape_id):
		return cells
	var raw_cells: Array = SHAPES[shape_id]["cells"]
	for cell: Vector2i in raw_cells:
		cells.append(cell)
	return cells


static func get_shape_bounds(shape_id: String) -> Vector2i:
	var cells: Array[Vector2i] = get_shape_cells(shape_id)
	if cells.is_empty():
		return Vector2i.ZERO
	var max_x: int = 0
	var max_y: int = 0
	for cell: Vector2i in cells:
		max_x = maxi(max_x, cell.x)
		max_y = maxi(max_y, cell.y)
	return Vector2i(max_x + 1, max_y + 1)


static func get_shape_tier(shape_id: String) -> String:
	if not SHAPES.has(shape_id):
		return ""
	return str(SHAPES[shape_id]["tier"])


static func get_shape_weight(shape_id: String) -> float:
	if not SHAPES.has(shape_id):
		return 0.0
	return float(SHAPES[shape_id]["weight"])


static func create_piece(shape_id: String, flavor_id: int) -> Dictionary:
	if not has_shape(shape_id) or not is_valid_flavor(flavor_id):
		return {}
	return {
		"shape_id": shape_id,
		"flavor": flavor_id,
		"cells": get_shape_cells(shape_id),
		"size": get_shape_bounds(shape_id),
		"tier": get_shape_tier(shape_id),
	}
