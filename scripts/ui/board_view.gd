class_name BoardView
extends Control
## Vista della griglia: crea le tessere, gestisce swipe/tap e anima gli eventi del motore.
## Il motore e' gia' nello stato finale: le animazioni seguono gli eventi e alla fine la vista viene
## riallineata (sync() completo solo se necessario, altrimenti normalizzazione leggera: niente sfarfallio).
## Le attivazioni dei power-up sono animate da SpecialFx (mostrano cosa colpiscono).

signal swipe_requested(a: Vector2i, b: Vector2i)
signal cell_tapped(cell: Vector2i)
signal special_tapped(cell: Vector2i)

var engine: GameEngine
var ctx: GameContext
var cell_px: float = 80.0
var origin := Vector2.ZERO
var busy: bool = false
var tap_mode: bool = false
var tile_views: Dictionary = {}   # cella -> TileView
var under_views: Dictionary = {}  # tappeti
var over_views: Dictionary = {}   # casse e gabbie
var _under: Control
var _tiles: Control
var _over: Control
var _fx: Control
var _press_cell := Vector2i(-1, -1)
var _press_pos := Vector2.ZERO
var _selected := Vector2i(-1, -1)
var _resync_pending: bool = false
var gate_cells: Array = []        # punti di sblocco dell'area bloccata ([[x, y], ...])
var _shadow_cells: Dictionary = {} # celle appena sbloccate: l'ombra svanisce
var shadow_alpha: float = 0.0:
	set(v):
		shadow_alpha = v
		queue_redraw()


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	for layer in ["_under", "_tiles", "_over", "_fx"]:
		var n := Control.new()
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(n)
		set(layer, n)


func attach(e: GameEngine, c: GameContext) -> void:
	engine = e
	ctx = c
	resized.connect(_on_resized)
	sync()


## Durante le animazioni un resize non ricrea le viste: viene rimandato alla fine di play().
func _on_resized() -> void:
	if busy:
		_resync_pending = true
	else:
		sync()


func _layout() -> void:
	var b: BoardState = engine.board
	# la cornice occupa mezza cella in piu' per lato: la griglia e' sempre al centro esatto della vista
	var unit: float = minf(size.x / (float(b.cols) + 0.5), size.y / (float(b.rows) + 0.5))
	cell_px = maxf(10.0, floorf(unit))
	origin = (size - Vector2(float(b.cols), float(b.rows)) * cell_px) / 2.0


func cell_pos(c: Vector2i) -> Vector2:
	return origin + Vector2(float(c.x), float(c.y)) * cell_px


func cell_center(c: Vector2i) -> Vector2:
	return cell_pos(c) + Vector2(cell_px, cell_px) / 2.0


func cell_at(p: Vector2) -> Vector2i:
	var l: Vector2 = (p - origin) / cell_px
	var c := Vector2i(floori(l.x), floori(l.y))
	return c if engine.board.is_active(c) else Vector2i(-1, -1)


func _new_view(parent: Control, c: Vector2i) -> TileView:
	var v := TileView.new()
	v.size = Vector2(cell_px, cell_px)
	v.position = cell_pos(c)
	v.pivot_offset = v.size / 2.0
	parent.add_child(v)
	return v


func sync() -> void:
	if engine == null:
		return
	for layer in [_under, _tiles, _over]:
		for ch in layer.get_children():
			ch.queue_free()
	tile_views.clear()
	under_views.clear()
	over_views.clear()
	_layout()
	var b: BoardState = engine.board
	for y in b.rows:
		for x in b.cols:
			var c := Vector2i(x, y)
			if not b.is_active(c):
				continue
			var under_kind: int = b.get_underlay(c)
			if under_kind != ObstacleType.NONE:
				var u: TileView = _new_view(_under, c)
				u.set_obstacle(under_kind, b.get_underlay_hp(c))
				under_views[c] = u
			var layers: Array = b.get_obstacle_layers(c)
			var visible_layers: Array = []
			for layer in layers:
				if str(layer.get("layer", "main")) != "underlay":
					visible_layers.append(layer)
			for layer_index in visible_layers.size():
				var layer: Dictionary = visible_layers[layer_index]
				var o: TileView = _new_view(_over, c)
				o.set_obstacle(int(layer.get("type", 0)), int(layer.get("hp", 1)), int(layer.get("color", -1)))
				var inset: float = minf(float(visible_layers.size() - 1 - layer_index) * 0.09, 0.27)
				o.scale = Vector2.ONE * (1.0 - inset)
				if layer_index == visible_layers.size() - 1:
					o.set_meta("layers", visible_layers.size())
					over_views[c] = o
			if b.get_tile(c) != BoardState.EMPTY:
				var t: TileView = _new_view(_tiles, c)
				t.set_tile(b.get_tile(c), b.get_special(c))
				t.set_note(b.has_note(c))
				tile_views[c] = t
	queue_redraw()


## True se le viste non coincidono con lo stato del motore (serve un sync() completo).
func _needs_sync() -> bool:
	var b: BoardState = engine.board
	var tiles_n: int = 0
	var over_n: int = 0
	var under_n: int = 0
	for y in b.rows:
		for x in b.cols:
			var c := Vector2i(x, y)
			if not b.is_active(c):
				continue
			var t: int = b.get_tile(c)
			var v: Variant = tile_views.get(c)
			if t == BoardState.EMPTY:
				if v != null:
					return true
			else:
				tiles_n += 1
				if v == null or not is_instance_valid(v):
					return true
				if v.color_idx != t or v.special != b.get_special(c) or v.has_note != b.has_note(c):
					return true
			# sotto la tessera (tappeti ecc.)
			var under_kind: int = b.get_underlay(c)
			if under_kind != ObstacleType.NONE:
				under_n += 1
				var uv: Variant = under_views.get(c)
				if uv == null or not is_instance_valid(uv) or uv.obstacle != under_kind or uv.hp != b.get_underlay_hp(c):
					return true
			# sopra la tessera (casse, gabbie, meccaniche): conta lo strato in cima e quanti strati ci sono
			var top: Dictionary = {}
			var count: int = 0
			for layer in b.get_obstacle_layers(c):
				if str(layer.get("layer", "main")) != "underlay":
					top = layer
					count += 1
			if count > 0:
				over_n += 1
				var ov: Variant = over_views.get(c)
				if ov == null or not is_instance_valid(ov) or ov.obstacle != int(top.get("type", 0)) or ov.hp != int(top.get("hp", 1)):
					return true
				if int(ov.get_meta("layers", count)) != count:
					return true
	return tile_views.size() != tiles_n or over_views.size() != over_n or under_views.size() != under_n


## Riporta posizione, scala e opacita' delle viste allo stato di riposo (senza ricrearle).
func _normalize() -> void:
	for dict in [tile_views, under_views, over_views]:
		for c in dict.keys():
			var v: TileView = dict[c]
			v.position = cell_pos(c)
			v.scale = Vector2.ONE
			v.rotation = 0.0
			v.modulate.a = 1.0


func _draw() -> void:
	if engine == null:
		return
	var b: BoardState = engine.board
	var pad: float = cell_px * 0.22
	var frame := Rect2(origin - Vector2(pad, pad), Vector2(float(b.cols), float(b.rows)) * cell_px + Vector2(pad, pad) * 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#7a4a26")
	sb.set_corner_radius_all(int(cell_px * 0.36))
	sb.set_border_width_all(maxi(3, int(cell_px * 0.07)))
	sb.border_color = Color("#43240f")
	sb.shadow_size = int(cell_px * 0.3)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_offset = Vector2(0, cell_px * 0.1)
	draw_style_box(sb, frame)
	var inner := StyleBoxFlat.new()
	inner.bg_color = Color("#5b3519")
	inner.set_corner_radius_all(int(cell_px * 0.28))
	draw_style_box(inner, frame.grow(-cell_px * 0.07))
	for y in b.rows:
		for x in b.cols:
			var c := Vector2i(x, y)
			if b.is_active(c):
				var a: float = 0.34 if (x + y) % 2 == 0 else 0.22
				draw_rect(Rect2(cell_pos(c) + Vector2(2, 2), Vector2(cell_px - 4, cell_px - 4)), Color(1, 0.95, 0.85, a))
	for raw_exit in b.goal_exits:
		var exit_cell := Vector2i(-1, -1)
		if raw_exit is Vector2i:
			exit_cell = raw_exit
		elif typeof(raw_exit) == TYPE_ARRAY and raw_exit.size() >= 2:
			exit_cell = Vector2i(int(raw_exit[0]), int(raw_exit[1]))
		if b.is_active(exit_cell):
			var exit_center: Vector2 = cell_center(exit_cell)
			draw_circle(exit_center, cell_px * 0.19, Color("#f4c542"))
			draw_arc(exit_center, cell_px * 0.27, 0.0, TAU, 28, Color("#fff0a8"), maxf(2.0, cell_px * 0.04), true)
	for link in b.portal_links:
		for endpoint in [link.get("from", []), link.get("to", [])]:
			if endpoint.size() < 2:
				continue
			var portal_cell := Vector2i(int(endpoint[0]), int(endpoint[1]))
			if b.is_active(portal_cell):
				var center: Vector2 = cell_center(portal_cell)
				draw_arc(center, cell_px * 0.34, 0.0, TAU, 32, Color("#bd83ff"), maxf(2.0, cell_px * 0.055), true)
				draw_arc(center, cell_px * 0.23, 0.0, TAU, 32, Color("#f4d7ff"), maxf(1.0, cell_px * 0.025), true)
	_draw_locked_areas(b)
	if _selected.x >= 0:
		draw_rect(Rect2(cell_pos(_selected), Vector2(cell_px, cell_px)), Color("#ffd23f"), false, 6.0)


func _gui_input(event: InputEvent) -> void:
	if engine == null or busy:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_pos = event.position
			_press_cell = cell_at(event.position)
			return
		var c: Vector2i = cell_at(event.position)
		if tap_mode:
			if c.x >= 0:
				cell_tapped.emit(c)
			return
		if _press_cell.x < 0:
			return
		var drag: Vector2 = event.position - _press_pos
		if drag.length() > cell_px * 0.35:
			var dir := Vector2i(0, 1 if drag.y > 0.0 else -1)
			if absf(drag.x) > absf(drag.y):
				dir = Vector2i(1 if drag.x > 0.0 else -1, 0)
			_selected = Vector2i(-1, -1)
			queue_redraw()
			swipe_requested.emit(_press_cell, _press_cell + dir)
		elif _selected.x >= 0 and absi(_selected.x - _press_cell.x) + absi(_selected.y - _press_cell.y) == 1:
			var a: Vector2i = _selected
			_selected = Vector2i(-1, -1)
			queue_redraw()
			swipe_requested.emit(a, _press_cell)
		elif engine.can_activate(_press_cell):
			# tap su un power-up: si attiva da solo (come nei giochi match-3 classici)
			_selected = Vector2i(-1, -1)
			queue_redraw()
			special_tapped.emit(_press_cell)
		else:
			_selected = _press_cell
			queue_redraw()


func clear_selection() -> void:
	_selected = Vector2i(-1, -1)
	queue_redraw()


# ---------------- animazioni ----------------
func play(events: Array) -> void:
	busy = true
	var i: int = 0
	while i < events.size():
		var ev: Dictionary = events[i]
		var t: String = ev["type"]
		if t == "activate":
			# attivazioni consecutive (catena) animate insieme; le celle del clear successivo servono ai raggi
			var run: Array = []
			var j: int = i
			while j < events.size() and events[j]["type"] == "activate":
				run.append(events[j])
				j += 1
			var clear_cells: Array = []
			var k: int = j
			while k < events.size() and events[k]["type"] == "mega_blast":
				k += 1
			if k < events.size() and events[k]["type"] == "clear":
				clear_cells = events[k]["cells"]
			await SpecialFx.play_run(self, run, clear_cells)
			i = j
			continue
		if t == "swap":
			await _anim_swap(ev)
		elif t == "rejected":
			await _anim_reject(ev)
		elif t == "mega_blast":
			await _anim_mega(int(ev["stage"]))
		elif t == "clear":
			await _anim_clear(ev["cells"])
		elif t == "obstacle":
			await _anim_obstacle(ev)
		elif t == "mechanic_hit":
			await _anim_mechanic_hit(ev)
		elif t == "mechanic_move":
			await _anim_mechanic_move(ev)
		elif t == "notes_cycle":
			await _anim_notes_cycle(ev)
		elif t == "special_spawn":
			_anim_special_spawn(ev)
		elif t == "fall":
			await _anim_fall(ev["moves"])
		elif t == "spawn":
			await _anim_spawn(ev["spawns"])
		elif t == "shuffle":
			await _anim_shuffle()
		elif t == "area_unlock":
			await _anim_area_unlock(ev)
		i += 1
	if _resync_pending or _needs_sync():
		sync()
	else:
		_normalize()
	_resync_pending = false
	queue_redraw()
	busy = false


func _finish(tw: Tween, n: int) -> void:
	if n == 0:
		tw.kill()
		return
	await tw.finished


func _anim_swap(ev: Dictionary) -> void:
	var a: Vector2i = ev["a"]
	var b: Vector2i = ev["b"]
	ctx.play("swap")
	var va: TileView = tile_views.get(a)
	var vb: TileView = tile_views.get(b)
	var tw := create_tween().set_parallel(true)
	var n: int = 0
	if ev.get("activation", false):
		for v in [va, vb]:
			if v != null:
				tw.tween_property(v, "scale", Vector2(1.25, 1.25), 0.12)
				n += 1
		await _finish(tw, n)
		for v in [va, vb]:
			if v != null:
				v.scale = Vector2.ONE
		return
	if va != null:
		tw.tween_property(va, "position", cell_pos(b), 0.12)
		n += 1
	if vb != null:
		tw.tween_property(vb, "position", cell_pos(a), 0.12)
		n += 1
	tile_views.erase(a)
	tile_views.erase(b)
	if va != null:
		tile_views[b] = va
	if vb != null:
		tile_views[a] = vb
	await _finish(tw, n)


func _anim_reject(ev: Dictionary) -> void:
	var v: TileView = tile_views.get(ev["a"])
	if v == null:
		return
	ctx.play("click")
	var home: Vector2 = v.position
	var dir: Vector2 = Vector2(ev["b"] - ev["a"]) * cell_px * 0.2
	var tw := create_tween()
	tw.tween_property(v, "position", home + dir, 0.06)
	tw.tween_property(v, "position", home, 0.08)
	await tw.finished


func _anim_mega(stage: int) -> void:
	ctx.play("mega")
	ctx.haptic(80)
	var flash := ColorRect.new()
	flash.color = Color(1, 0.95, 0.6, 0.85)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.add_child(flash)
	var k: int = 0
	for c in tile_views.keys():
		if k % 4 == 0: # un'esplosione ogni 4 tessere: evita decine di emettitori insieme su mobile
			_burst(cell_center(c), Color("#ffd93d") if stage == 1 else Color("#ff6b6b"), 10, 420.0)
		k += 1
	var tw := create_tween()
	tw.tween_property(flash, "modulate:a", 0.0, 0.4)
	var home: Vector2 = position
	for i in 6:
		tw.parallel().tween_property(self, "position", home + Vector2(randf_range(-14, 14), randf_range(-14, 14)), 0.06).set_delay(0.06 * float(i))
	tw.tween_property(self, "position", home, 0.05)
	await tw.finished
	flash.queue_free()


func _anim_clear(cells: Array) -> void:
	ctx.play("match")
	var tw := create_tween().set_parallel(true)
	var gone: Array = []
	var step: int = 3 if cells.size() > 24 else 1
	var k: int = 0
	for c in cells:
		var v: TileView = tile_views.get(c)
		if v == null:
			continue
		tile_views.erase(c)
		gone.append(v)
		tw.tween_property(v, "scale", Vector2.ZERO, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_property(v, "modulate:a", 0.0, 0.18)
		if k % step == 0 and k < 36: # al massimo ~12 piccole esplosioni per volta: meno nodi, caduta piu' fluida
			_burst(cell_center(c), TileView.PALETTE[maxi(0, v.color_idx) % TileView.PALETTE.size()], 6)
		k += 1
	await _finish(tw, gone.size())
	for v in gone:
		v.queue_free()


func _anim_notes_cycle(ev: Dictionary) -> void:
	var tw := create_tween().set_parallel(true)
	var count: int = 0
	for raw_cell in ev.get("cells", []):
		var cell: Vector2i = raw_cell
		var view: TileView = tile_views.get(cell)
		if view != null:
			tw.tween_property(view, "scale", Vector2(1.06, 1.06), 0.08)
			tw.tween_property(view, "scale", Vector2.ONE, 0.08).set_delay(0.08)
			count += 1
	await _finish(tw, count * 2)

func _anim_mechanic_move(ev: Dictionary) -> void:
	var from: Vector2i = ev.get("from", Vector2i(-1, -1))
	var to: Vector2i = ev.get("to", Vector2i(-1, -1))
	var view: TileView = over_views.get(from)
	if view == null or to.x < 0:
		return
	over_views.erase(from)
	over_views[to] = view
	var tw := create_tween()
	tw.tween_property(view, "position", cell_pos(to), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished

func _anim_mechanic_hit(ev: Dictionary) -> void:
	var cell: Vector2i = ev.get("cell", Vector2i(-1, -1))
	var view: TileView = over_views.get(cell)
	if view == null:
		return
	var tw := create_tween()
	tw.tween_property(view, "scale", Vector2(1.12, 1.12), 0.07)
	tw.tween_property(view, "scale", Vector2.ONE, 0.09)
	await tw.finished

func _anim_obstacle(ev: Dictionary) -> void:
	var c: Vector2i = ev["cell"]
	var v: TileView = over_views.get(c)
	var dict: Dictionary = over_views
	if v == null:
		v = under_views.get(c)
		dict = under_views
	if v == null:
		return
	if int(ev["hp"]) <= 0:
		dict.erase(c)
		_burst(cell_center(c), Color("#b9783a"), 12, 300.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(v, "scale", Vector2.ZERO, 0.2)
		tw.tween_property(v, "modulate:a", 0.0, 0.2)
		await tw.finished
		v.queue_free()
	else:
		v.set_obstacle_hp(int(ev["hp"]))
		var tw2 := create_tween()
		tw2.tween_property(v, "scale", Vector2(1.15, 1.15), 0.07)
		tw2.tween_property(v, "scale", Vector2.ONE, 0.07)
		await tw2.finished


## Nascita di un power-up: la tessera diventa un oggetto senza colore con un "pop" e una piccola esplosione.
func _anim_special_spawn(ev: Dictionary) -> void:
	var c: Vector2i = ev["cell"]
	var v: TileView = tile_views.get(c)
	if v == null:
		return
	ctx.play("special")
	v.set_tile(BoardState.ANY, int(ev["special"]))
	_burst(cell_center(c), Color("#fff3b0"), 14, 300.0)
	var tw := create_tween()
	tw.tween_property(v, "scale", Vector2(1.45, 1.45), 0.1)
	tw.tween_property(v, "scale", Vector2.ONE, 0.12)


func _anim_fall(moves: Array) -> void:
	var tw := create_tween().set_parallel(true)
	var n: int = 0
	var moved: Array = []
	for m in moves:
		var v: TileView = tile_views.get(m["from"])
		if v == null:
			continue
		tile_views.erase(m["from"])
		moved.append([m["to"], v])
	for it in moved:
		tile_views[it[0]] = it[1]
		var dist: float = absf(it[1].position.y - cell_pos(it[0]).y) / cell_px
		tw.tween_property(it[1], "position", cell_pos(it[0]), 0.1 + 0.05 * dist).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		n += 1
	await _finish(tw, n)


func _anim_spawn(spawns: Array) -> void:
	var tw := create_tween().set_parallel(true)
	for s in spawns:
		var c: Vector2i = s["cell"]
		var v: TileView = _new_view(_tiles, c)
		v.set_tile(int(s["color"]), 0)
		v.position = cell_pos(Vector2i(c.x, -1))
		v.modulate.a = 0.0
		tile_views[c] = v
		tw.tween_property(v, "position", cell_pos(c), 0.2 + 0.04 * float(c.y)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(v, "modulate:a", 1.0, 0.15)
	await _finish(tw, spawns.size())


func _anim_shuffle() -> void:
	ctx.play("special")
	var tw := create_tween().set_parallel(true)
	for v in tile_views.values():
		tw.tween_property(v, "scale", Vector2(0.1, 0.1), 0.15)
	await _finish(tw, tile_views.size())
	sync()
	var tw2 := create_tween().set_parallel(true)
	for v in tile_views.values():
		v.scale = Vector2(0.1, 0.1)
		tw2.tween_property(v, "scale", Vector2.ONE, 0.15)
	await _finish(tw2, tile_views.size())


func _burst(pos: Vector2, color: Color, amount: int = 10, speed: float = 220.0) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.one_shot = true
	p.amount = amount
	p.lifetime = 0.55
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, 600)
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0
	p.color = color
	_fx.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## Ombra sulle aree ancora da sbloccare: si vede che esistono, che sono chiuse (lucchetto) e dove si apre il
## passaggio (cornice dorata sul punto di sblocco). All'apertura l'ombra svanisce.
func _draw_locked_areas(b: BoardState) -> void:
	var locked: Array = []
	for y in b.rows:
		for x in b.cols:
			var c := Vector2i(x, y)
			if b.is_region_locked(c):
				locked.append(c)
	var shade := Color(0.05, 0.04, 0.14, 0.62)
	for c in locked:
		var r := Rect2(cell_pos(c) + Vector2(2, 2), Vector2(cell_px - 4, cell_px - 4))
		draw_rect(r, shade)
		draw_line(r.position + Vector2(0, r.size.y), r.position + Vector2(r.size.x, 0), Color(1, 1, 1, 0.07), 2.0)
		draw_line(r.position + Vector2(r.size.x * 0.5, r.size.y), r.position + Vector2(r.size.x, r.size.y * 0.5), Color(1, 1, 1, 0.07), 2.0)
	if shadow_alpha > 0.0:
		for key in _shadow_cells.keys():
			var c2: Vector2i = key
			draw_rect(Rect2(cell_pos(c2) + Vector2(2, 2), Vector2(cell_px - 4, cell_px - 4)), Color(shade.r, shade.g, shade.b, shade.a * shadow_alpha))
	if locked.is_empty():
		return
	var center := Vector2.ZERO
	for c in locked:
		center += cell_center(c)
	center /= float(locked.size())
	IconView.draw_icon(self, "lock", center, minf(cell_px * 1.3, cell_px * 0.5 * float(locked.size())))
	for g in gate_cells:
		var gc := Vector2i(int(g[0]), int(g[1]))
		if b.is_active(gc):
			draw_rect(Rect2(cell_pos(gc) + Vector2(3, 3), Vector2(cell_px - 6, cell_px - 6)), Color("#ffd23f"), false, maxf(4.0, cell_px * 0.07))


func _anim_area_unlock(ev: Dictionary) -> void:
	ctx.play("special")
	ctx.haptic(40)
	_shadow_cells.clear()
	for c in ev.get("cells", []):
		_shadow_cells[c] = true
	shadow_alpha = 1.0
	var tw := create_tween()
	tw.tween_property(self, "shadow_alpha", 0.0, 0.7)
	await tw.finished
	_shadow_cells.clear()
