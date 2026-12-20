class_name ObstacleType
extends RefCounted
## Tipi ostacolo built-in e ID dinamici registrati dal catalogo JSON.
const NONE := 0
const CRATE := 1
const COLOR_CRATE := 2
const CAGE := 3
const CARPET := 4

static var _custom_name_to_id: Dictionary = {}
static var _custom_id_to_name: Dictionary = {}
static var _custom_blocking: Dictionary = {}
static var _custom_locked: Dictionary = {}
static var _custom_blocks_gravity: Dictionary = {}
static var _next_custom_id: int = 1000

static func register_custom_type(name: String, blocks_movement: bool = false, locks_tile: bool = false, blocks_gravity: bool = false) -> int:
	var key: String = name.strip_edges().to_lower()
	if key.is_empty():
		return NONE
	match key:
		"crate": return CRATE
		"color_crate": return COLOR_CRATE
		"cage": return CAGE
		"carpet": return CARPET
	if _custom_name_to_id.has(key):
		return int(_custom_name_to_id[key])
	var id: int = _next_custom_id
	_next_custom_id += 1
	_custom_name_to_id[key] = id
	_custom_id_to_name[id] = key
	_custom_blocking[id] = blocks_movement
	_custom_locked[id] = locks_tile
	_custom_blocks_gravity[id] = blocks_gravity
	return id

static func name_of(t: int) -> String:
	match t:
		1: return "crate"
		2: return "color_crate"
		3: return "cage"
		4: return "carpet"
	return str(_custom_id_to_name.get(t, ""))

static func from_name(n: String) -> int:
	match n:
		"crate": return CRATE
		"color_crate": return COLOR_CRATE
		"cage": return CAGE
		"carpet": return CARPET
	return int(_custom_name_to_id.get(n.to_lower(), NONE))

static func is_blocking(t: int) -> bool:
	return t == CRATE or t == COLOR_CRATE or bool(_custom_blocking.get(t, false))

static func is_locked(t: int) -> bool:
	return t == CAGE or bool(_custom_locked.get(t, false))

static func blocks_gravity(t: int) -> bool:
	return t == CRATE or t == COLOR_CRATE or t == CAGE or bool(_custom_blocks_gravity.get(t, false))
