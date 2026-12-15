class_name BoardState
extends RefCounted
## Griglia con maschera di celle attive. y=0 e' la riga in alto.
## tiles: colore (>=0), EMPTY (-1) o ANY (-2, tessera senza colore: criceto speciale/dorato).
## specials: SpecialType per cella (0 = nessuno).

const EMPTY := -1
const ANY := -2

var cols: int
var rows: int
var active := PackedByteArray()
var tiles := PackedInt32Array()
var specials := PackedInt32Array()
var obstacles := PackedInt32Array()
var obstacle_hp := PackedInt32Array()
var obstacle_color := PackedInt32Array()


func _init(p_cols: int, p_rows: int) -> void:
	cols = p_cols
	rows = p_rows
	active.resize(cols * rows)
	active.fill(1)
	tiles.resize(cols * rows)
	tiles.fill(EMPTY)
	specials.resize(cols * rows)
	specials.fill(0)
	obstacles.resize(cols * rows)
	obstacles.fill(0)
	obstacle_hp.resize(cols * rows)
	obstacle_hp.fill(0)
	obstacle_color.resize(cols * rows)
	obstacle_color.fill(-1)


func _idx(c: Vector2i) -> int:
	return c.y * cols + c.x


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


func is_active(c: Vector2i) -> bool:
	return in_bounds(c) and active[_idx(c)] == 1


func set_active(c: Vector2i, value: bool) -> void:
	if in_bounds(c):
		active[_idx(c)] = 1 if value else 0
		if not value:
			tiles[_idx(c)] = EMPTY
			specials[_idx(c)] = 0
			clear_obstacle(c)


func get_tile(c: Vector2i) -> int:
	if not is_active(c):
		return EMPTY
	return tiles[_idx(c)]


func set_tile(c: Vector2i, tile: int) -> void:
	if not is_active(c):
		return
	if tile != EMPTY and is_blocked(c):
		return
	tiles[_idx(c)] = tile
	if tile == EMPTY:
		specials[_idx(c)] = 0


func get_special(c: Vector2i) -> int:
	if not is_active(c):
		return 0
	return specials[_idx(c)]


func set_special(c: Vector2i, special: int) -> void:
	if is_active(c):
		specials[_idx(c)] = special


func swap_tiles(a: Vector2i, b: Vector2i) -> void:
	var ta: int = get_tile(a)
	var sa: int = get_special(a)
	set_tile(a, get_tile(b))
	set_special(a, get_special(b))
	set_tile(b, ta)
	set_special(b, sa)


func clone() -> BoardState:
	var copy := BoardState.new(cols, rows)
	copy.active = active.duplicate()
	copy.tiles = tiles.duplicate()
	copy.specials = specials.duplicate()
	copy.obstacles = obstacles.duplicate()
	copy.obstacle_hp = obstacle_hp.duplicate()
	copy.obstacle_color = obstacle_color.duplicate()
	return copy


func get_obstacle(c: Vector2i) -> int:
	return obstacles[_idx(c)] if is_active(c) else 0


func get_obstacle_hp(c: Vector2i) -> int:
	return obstacle_hp[_idx(c)] if is_active(c) else 0


func get_obstacle_color(c: Vector2i) -> int:
	return obstacle_color[_idx(c)] if is_active(c) else -1


func set_obstacle(c: Vector2i, type: int, hp: int, color: int = -1) -> void:
	if not is_active(c):
		return
	obstacles[_idx(c)] = type
	obstacle_hp[_idx(c)] = hp
	obstacle_color[_idx(c)] = color
	if ObstacleType.is_blocking(type):
		tiles[_idx(c)] = EMPTY
		specials[_idx(c)] = 0


func set_obstacle_hp(c: Vector2i, hp: int) -> void:
	if is_active(c):
		obstacle_hp[_idx(c)] = hp


func clear_obstacle(c: Vector2i) -> void:
	if in_bounds(c):
		obstacles[_idx(c)] = 0
		obstacle_hp[_idx(c)] = 0
		obstacle_color[_idx(c)] = -1


## Cella occupata da un ostacolo bloccante (nessuna tessera).
func is_blocked(c: Vector2i) -> bool:
	return is_active(c) and ObstacleType.is_blocking(obstacles[_idx(c)])


## Tessera imprigionata in una gabbia (non si sposta).
func is_locked(c: Vector2i) -> bool:
	return is_active(c) and obstacles[_idx(c)] == ObstacleType.CAGE


## Cella che puo' contenere tessere in movimento/refill.
func is_open(c: Vector2i) -> bool:
	return is_active(c) and not is_blocked(c)
