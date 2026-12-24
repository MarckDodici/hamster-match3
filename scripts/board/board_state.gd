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
var unlocked := PackedByteArray() # geometria presente ma eventualmente non ancora accessibile
var tiles := PackedInt32Array()
var specials := PackedInt32Array()
var obstacles := PackedInt32Array()
var obstacle_hp := PackedInt32Array()
var obstacle_color := PackedInt32Array()
var underlays := PackedInt32Array() # strato di superficie indipendente dall'ostacolo principale
var underlay_hp := PackedInt32Array()
var extra_obstacle_layers: Array = [] # ulteriori strati principali, dal basso verso l'alto
var mechanic_instances: Array = [] # meccaniche runtime indipendenti, per cella
var gravity_direction := Vector2i(0, 1)
var portal_links: Array = []
var goal_exits: Array = [] # celle di uscita per oggetti che devono essere raccolti raggiungendo il bordo
var tile_notes := PackedInt32Array() # note musicali sulle tessere (meccanica gramophone)
var color_count: int = 5 # colori in gioco (impostato dal generatore del livello)


func _init(p_cols: int, p_rows: int) -> void:
	cols = p_cols
	rows = p_rows
	active.resize(cols * rows)
	active.fill(1)
	unlocked.resize(cols * rows)
	unlocked.fill(1)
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
	underlays.resize(cols * rows)
	underlays.fill(0)
	underlay_hp.resize(cols * rows)
	underlay_hp.fill(0)
	extra_obstacle_layers.resize(cols * rows)
	for i in extra_obstacle_layers.size():
		extra_obstacle_layers[i] = []	
	tile_notes.resize(cols * rows)
	tile_notes.fill(0)
	mechanic_instances.resize(cols * rows)
	for i in mechanic_instances.size():
		mechanic_instances[i] = []


func _idx(c: Vector2i) -> int:
	return c.y * cols + c.x


func in_bounds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < cols and c.y < rows


func is_active(c: Vector2i) -> bool:
	return in_bounds(c) and active[_idx(c)] == 1 and unlocked[_idx(c)] == 1


## Cella presente nella forma ma ancora in un'area bloccata (non giocabile finche' non si sblocca).
func is_region_locked(c: Vector2i) -> bool:
	return in_bounds(c) and active[_idx(c)] == 1 and unlocked[_idx(c)] == 0


func set_active(c: Vector2i, value: bool) -> void:
	if in_bounds(c):
		active[_idx(c)] = 1 if value else 0
		unlocked[_idx(c)] = 1 if value else 0
		if not value:
			tiles[_idx(c)] = EMPTY
			specials[_idx(c)] = 0
			clear_all_obstacles(c)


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
		tile_notes[_idx(c)] = 0
	else:
		tile_notes[_idx(c)] = 0


func get_special(c: Vector2i) -> int:
	if not is_active(c):
		return 0
	return specials[_idx(c)]


func set_special(c: Vector2i, special: int) -> void:
	if is_active(c):
		specials[_idx(c)] = special


func swap_tiles(a: Vector2i, b: Vector2i) -> void:
	if not is_active(a) or not is_active(b):
		return
	var ia: int = _idx(a)
	var ib: int = _idx(b)
	var tile_a: int = tiles[ia]
	var special_a: int = specials[ia]
	var note_a: int = int(tile_notes[ia])
	tiles[ia] = tiles[ib]
	specials[ia] = specials[ib]
	tile_notes[ia] = tile_notes[ib]
	tiles[ib] = tile_a
	specials[ib] = special_a
	tile_notes[ib] = note_a

func move_tile(from: Vector2i, to: Vector2i) -> bool:
	if not is_active(from) or not is_active(to) or get_tile(from) == EMPTY or get_tile(to) != EMPTY:
		return false
	var source: int = _idx(from)
	var target: int = _idx(to)
	tiles[target] = tiles[source]
	specials[target] = specials[source]
	tile_notes[target] = tile_notes[source]
	tiles[source] = EMPTY
	specials[source] = 0
	tile_notes[source] = 0
	return true

func has_note(c: Vector2i) -> bool:
	return is_active(c) and tile_notes[_idx(c)] != 0

func set_note(c: Vector2i, enabled: bool) -> void:
	if is_active(c) and get_tile(c) != EMPTY:
		tile_notes[_idx(c)] = 1 if enabled else 0

func set_all_notes(enabled: bool) -> void:
	for y in rows:
		for x in cols:
			var cell := Vector2i(x, y)
			if is_active(cell) and get_tile(cell) != EMPTY:
				tile_notes[_idx(cell)] = 1 if enabled else 0

func cycle_noted_tiles() -> Array:
	var changed: Array = []
	for y in rows:
		for x in cols:
			var cell := Vector2i(x, y)
			var idx: int = _idx(cell)
			if is_active(cell) and tile_notes[idx] != 0 and tiles[idx] != EMPTY:
				tiles[idx] = (tiles[idx] + 1) % maxi(1, color_count)
				changed.append(cell)
	return changed


func clone() -> BoardState:
	var copy := BoardState.new(cols, rows)
	copy.active = active.duplicate()
	copy.unlocked = unlocked.duplicate()
	copy.tiles = tiles.duplicate()
	copy.specials = specials.duplicate()
	copy.tile_notes = tile_notes.duplicate()
	copy.color_count = color_count
	copy.obstacles = obstacles.duplicate()
	copy.obstacle_hp = obstacle_hp.duplicate()
	copy.obstacle_color = obstacle_color.duplicate()
	copy.underlays = underlays.duplicate()
	copy.underlay_hp = underlay_hp.duplicate()
	copy.extra_obstacle_layers = extra_obstacle_layers.duplicate(true)
	copy.mechanic_instances = mechanic_instances.duplicate(true)
	copy.gravity_direction = gravity_direction
	copy.portal_links = portal_links.duplicate(true)
	copy.goal_exits = goal_exits.duplicate(true)
	return copy


func set_region_unlocked(c: Vector2i, value: bool) -> void:
	if in_bounds(c) and active[_idx(c)] == 1:
		unlocked[_idx(c)] = 1 if value else 0
		if not value:
			tiles[_idx(c)] = EMPTY
			specials[_idx(c)] = 0


func unlock_cells(cells: Array) -> Array:
	var opened: Array = []
	for item in cells:
		var c := Vector2i(int(item[0]), int(item[1]))
		if in_bounds(c) and active[_idx(c)] == 1 and unlocked[_idx(c)] == 0:
			unlocked[_idx(c)] = 1
			opened.append(c)
	return opened


func get_main_obstacle(c: Vector2i) -> int:
	if not is_active(c):
		return 0
	var mechanics: Array = mechanic_instances[_idx(c)]
	if not mechanics.is_empty():
		return int(mechanics[mechanics.size() - 1].get("type", 0))
	var layers: Array = extra_obstacle_layers[_idx(c)]
	if not layers.is_empty():
		return int(layers[layers.size() - 1].get("type", 0))
	return obstacles[_idx(c)]


func get_obstacle_layers(c: Vector2i) -> Array:
	if not is_active(c):
		return []
	var result: Array = []
	if underlays[_idx(c)] != 0:
		result.append({"type": underlays[_idx(c)], "hp": underlay_hp[_idx(c)], "color": -1, "layer": "underlay"})
	if obstacles[_idx(c)] != 0:
		result.append({"type": obstacles[_idx(c)], "hp": obstacle_hp[_idx(c)], "color": obstacle_color[_idx(c)], "layer": "main"})
	for layer in extra_obstacle_layers[_idx(c)]:
		result.append(layer.duplicate(true))
	for mechanic in mechanic_instances[_idx(c)]:
		var visual_layer: Dictionary = mechanic.duplicate(true)
		visual_layer["layer"] = str(visual_layer.get("layer", "mechanic"))
		result.append(visual_layer)
	return result


func add_obstacle_layer(c: Vector2i, type: int, hp: int, color: int = -1, layer_name: String = "main") -> bool:
	if not is_active(c) or type == ObstacleType.NONE or hp <= 0:
		return false
	if type == ObstacleType.CARPET and underlays[_idx(c)] == 0:
		underlays[_idx(c)] = type
		underlay_hp[_idx(c)] = hp
		return true
	if obstacles[_idx(c)] == 0:
		obstacles[_idx(c)] = type
		obstacle_hp[_idx(c)] = hp
		obstacle_color[_idx(c)] = color
	else:
		extra_obstacle_layers[_idx(c)].append({"type": type, "hp": hp, "color": color, "layer": layer_name})
	if ObstacleType.is_blocking(type):
		tiles[_idx(c)] = EMPTY
		specials[_idx(c)] = 0
	return true


func damage_top_obstacle(c: Vector2i, hits: int) -> Dictionary:
	if not is_active(c) or hits <= 0:
		return {"kind": 0, "hp": 0, "destroyed": false, "color": -1}
	var idx: int = _idx(c)
	if not mechanic_instances[idx].is_empty():
		var mechanic_result: Dictionary = damage_mechanic(c, hits)
		return {"kind": int(mechanic_result.get("type", 0)), "hp": int(mechanic_result.get("hp", 0)), "color": -1, "destroyed": bool(mechanic_result.get("destroyed", false)), "id": str(mechanic_result.get("id", ""))}
	var layers: Array = extra_obstacle_layers[idx]
	if not layers.is_empty():
		var top: Dictionary = layers[layers.size() - 1]
		top["hp"] = int(top.get("hp", 1)) - hits
		var result := {"kind": int(top.get("type", 0)), "hp": maxi(0, int(top["hp"])), "color": int(top.get("color", -1)), "destroyed": int(top["hp"]) <= 0}
		if result["destroyed"]:
			layers.pop_back()
		return result
	var kind: int = obstacles[idx] if obstacles[idx] != 0 else underlays[idx]
	if kind == 0:
		return {"kind": 0, "hp": 0, "destroyed": false, "color": -1}
	var current_hp: int = obstacle_hp[idx] if obstacles[idx] != 0 else underlay_hp[idx]
	current_hp -= hits
	var result := {"kind": kind, "hp": maxi(0, current_hp), "color": obstacle_color[idx], "destroyed": current_hp <= 0}
	if current_hp <= 0:
		clear_obstacle(c)
	else:
		set_obstacle_hp(c, current_hp)
	return result


func get_underlay(c: Vector2i) -> int:
	return underlays[_idx(c)] if is_active(c) else 0


func get_underlay_hp(c: Vector2i) -> int:
	return underlay_hp[_idx(c)] if is_active(c) else 0


func get_obstacle(c: Vector2i) -> int:
	if not is_active(c):
		return 0
	var mechanics: Array = mechanic_instances[_idx(c)]
	if not mechanics.is_empty():
		return int(mechanics[mechanics.size() - 1].get("type", 0))
	var layers: Array = extra_obstacle_layers[_idx(c)]
	if not layers.is_empty():
		return int(layers[layers.size() - 1].get("type", 0))
	return obstacles[_idx(c)] if obstacles[_idx(c)] != 0 else underlays[_idx(c)]


func get_obstacle_hp(c: Vector2i) -> int:
	if not is_active(c):
		return 0
	var mechanics: Array = mechanic_instances[_idx(c)]
	if not mechanics.is_empty():
		return int(mechanics[mechanics.size() - 1].get("hp", 0))
	var layers: Array = extra_obstacle_layers[_idx(c)]
	if not layers.is_empty():
		return int(layers[layers.size() - 1].get("hp", 0))
	return obstacle_hp[_idx(c)] if obstacles[_idx(c)] != 0 else underlay_hp[_idx(c)]


func get_obstacle_color(c: Vector2i) -> int:
	if not is_active(c):
		return -1
	var mechanics: Array = mechanic_instances[_idx(c)]
	if not mechanics.is_empty():
		return int(mechanics[mechanics.size() - 1].get("color", -1))
	var layers: Array = extra_obstacle_layers[_idx(c)]
	if not layers.is_empty():
		return int(layers[layers.size() - 1].get("color", -1))
	return obstacle_color[_idx(c)] if obstacles[_idx(c)] != 0 else -1


func set_obstacle(c: Vector2i, type: int, hp: int, color: int = -1) -> void:
	if not is_active(c):
		return
	add_obstacle_layer(c, type, hp, color, "main")


func set_obstacle_hp(c: Vector2i, hp: int) -> void:
	if not is_active(c):
		return
	var idx: int = _idx(c)
	if not mechanic_instances[idx].is_empty():
		mechanic_instances[idx][mechanic_instances[idx].size() - 1]["hp"] = hp
	elif not extra_obstacle_layers[idx].is_empty():
		extra_obstacle_layers[idx][extra_obstacle_layers[idx].size() - 1]["hp"] = hp
	elif obstacles[idx] != 0:
		obstacle_hp[idx] = hp
	else:
		underlay_hp[idx] = hp


func clear_obstacle(c: Vector2i) -> void:
	if not in_bounds(c):
		return
	var idx: int = _idx(c)
	if not mechanic_instances[idx].is_empty():
		mechanic_instances[idx].pop_back()
	elif not extra_obstacle_layers[idx].is_empty():
		extra_obstacle_layers[idx].pop_back()
	elif obstacles[idx] != 0:
		obstacles[idx] = 0
		obstacle_hp[idx] = 0
		obstacle_color[idx] = -1
	else:
		clear_underlay(c)


func clear_underlay(c: Vector2i) -> void:
	if in_bounds(c):
		underlays[_idx(c)] = 0
		underlay_hp[_idx(c)] = 0


func clear_all_obstacles(c: Vector2i) -> void:
	if in_bounds(c):
		obstacles[_idx(c)] = 0
		obstacle_hp[_idx(c)] = 0
		obstacle_color[_idx(c)] = -1
		underlays[_idx(c)] = 0
		underlay_hp[_idx(c)] = 0
		extra_obstacle_layers[_idx(c)].clear()
		mechanic_instances[_idx(c)].clear()


## Cella occupata da un ostacolo bloccante (nessuna tessera).
func is_blocked(c: Vector2i) -> bool:
	if not is_active(c):
		return false
	var idx: int = _idx(c)
	if ObstacleType.is_blocking(obstacles[idx]):
		return true
	for layer in extra_obstacle_layers[idx]:
		if ObstacleType.is_blocking(int(layer.get("type", 0))):
			return true
	for mechanic in mechanic_instances[idx]:
		if ObstacleType.is_blocking(int(mechanic.get("type", 0))):
			return true
	return false


## Tessera imprigionata da almeno uno degli strati presenti.
func is_locked(c: Vector2i) -> bool:
	if not is_active(c):
		return false
	var idx: int = _idx(c)
	if ObstacleType.is_locked(obstacles[idx]):
		return true
	for layer in extra_obstacle_layers[idx]:
		if ObstacleType.is_locked(int(layer.get("type", 0))):
			return true
	for mechanic in mechanic_instances[idx]:
		if ObstacleType.is_locked(int(mechanic.get("type", 0))):
			return true
	return false


## Barriera per il sistema di caduta, distinta dal blocco degli scambi.
func is_refill_blocked(c: Vector2i) -> bool:
	if not is_active(c) or is_blocked(c):
		return true
	for instance in mechanic_instances[_idx(c)]:
		var state: Dictionary = instance.get("state", {})
		if bool(state.get("blocks_refill", false)):
			return true
	return false

func is_gravity_blocked(c: Vector2i) -> bool:
	if not is_active(c):
		return true
	var idx: int = _idx(c)
	if ObstacleType.blocks_gravity(obstacles[idx]):
		return true
	for layer in extra_obstacle_layers[idx]:
		if ObstacleType.blocks_gravity(int(layer.get("type", 0))):
			return true
	for mechanic in mechanic_instances[idx]:
		if ObstacleType.blocks_gravity(int(mechanic.get("type", 0))):
			return true
	return false


## Cella che puo' contenere tessere in movimento/refill.
func is_open(c: Vector2i) -> bool:
	return is_active(c) and not is_blocked(c)


func add_mechanic(c: Vector2i, id: String, hp: int = 1, state: Dictionary = {}) -> bool:
	if not is_active(c) or hp <= 0 or id.strip_edges().is_empty():
		return false
	var type_id: int = ObstacleType.from_name(id)
	if type_id == ObstacleType.NONE:
		type_id = ObstacleType.register_custom_type(id)
	var idx: int = _idx(c)
	mechanic_instances[idx].append({"id": id, "type": type_id, "hp": hp, "color": int(state.get("color", -1)), "layer": "mechanic", "state": state.duplicate(true)})
	if ObstacleType.is_blocking(type_id):
		tiles[idx] = EMPTY
		specials[idx] = 0
	return true

func get_mechanics(c: Vector2i) -> Array:
	if not is_active(c):
		return []
	return mechanic_instances[_idx(c)].duplicate(true)

func get_mechanic_state(c: Vector2i, id: String) -> Dictionary:
	if not in_bounds(c):
		return {}
	var instances: Array = mechanic_instances[_idx(c)]
	for i in range(instances.size() - 1, -1, -1):
		if str(instances[i].get("id", "")) == id:
			return instances[i].get("state", {}).duplicate(true)
	return {}

func set_mechanic_state(c: Vector2i, id: String, state: Dictionary) -> bool:
	if not in_bounds(c):
		return false
	var instances: Array = mechanic_instances[_idx(c)]
	for i in range(instances.size() - 1, -1, -1):
		if str(instances[i].get("id", "")) == id:
			instances[i]["state"] = state.duplicate(true)
			instances[i]["color"] = int(state.get("color", instances[i].get("color", -1)))
			return true
	return false

func damage_mechanic(c: Vector2i, hits: int) -> Dictionary:
	if not is_active(c) or hits <= 0:
		return {}
	var instances: Array = mechanic_instances[_idx(c)]
	if instances.is_empty():
		return {}
	var top: Dictionary = instances[instances.size() - 1]
	top["hp"] = int(top.get("hp", 1)) - hits
	var result := {"id": str(top.get("id", "")), "type": int(top.get("type", 0)), "hp": maxi(0, int(top["hp"])), "destroyed": int(top["hp"]) <= 0}
	if bool(result["destroyed"]):
		instances.pop_back()
	return result

func move_mechanic(from: Vector2i, to: Vector2i, id: String) -> bool:
	if not is_active(from) or not is_active(to) or from == to:
		return false
	var source: Array = mechanic_instances[_idx(from)]
	if source.is_empty() or not mechanic_instances[_idx(to)].is_empty():
		return false
	var index: int = -1
	for i in range(source.size() - 1, -1, -1):
		if str(source[i].get("id", "")) == id:
			index = i
			break
	if index < 0:
		return false
	var instance: Dictionary = source.pop_at(index)
	mechanic_instances[_idx(to)].append(instance)
	return true


func damage_mechanic_id(c: Vector2i, id: String, hits: int) -> Dictionary:
	if not is_active(c) or hits <= 0:
		return {}
	var instances: Array = mechanic_instances[_idx(c)]
	for i in range(instances.size() - 1, -1, -1):
		if str(instances[i].get("id", "")) != id:
			continue
		instances[i]["hp"] = int(instances[i].get("hp", 1)) - hits
		var result := {"id": id, "type": int(instances[i].get("type", 0)), "hp": maxi(0, int(instances[i]["hp"])), "destroyed": int(instances[i]["hp"]) <= 0}
		if bool(result["destroyed"]):
			instances.remove_at(i)
		return result
	return {}


func remove_mechanic(c: Vector2i, id: String) -> bool:
	if not in_bounds(c):
		return false
	var instances: Array = mechanic_instances[_idx(c)]
	for i in range(instances.size() - 1, -1, -1):
		if str(instances[i].get("id", "")) == id:
			instances.remove_at(i)
			return true
	return false


func can_clear_locked_tile_on_match(c: Vector2i) -> bool:
	if not is_active(c):
		return false
	var instances: Array = mechanic_instances[_idx(c)]
	if instances.is_empty():
		return false
	var state: Dictionary = instances[instances.size() - 1].get("state", {})
	return bool(state.get("match_tile_clears", false))
