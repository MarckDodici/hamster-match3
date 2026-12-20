class_name SpecialFx
extends RefCounted
## Animazioni dei power-up: mostrano COSA fanno e QUALI tessere colpiscono, PRIMA che vengano eliminate.
## - Razzo: due razzi partono nelle due direzioni e illuminano ogni tessera lungo la riga/colonna.
## - Bomba: onda d'urto che si allarga e illumina l'area colpita.
## - Volante: vola ad arco verso il bersaglio (con mirino) e colpisce anche le tessere vicine.
## - Criceto speciale/dorato: raggi colorati verso tutte le tessere che elimina.
## Combinazioni (campo "combo" dell'evento): 3 volanti, croce di razzi, bomba grande, croce spessa,
## volante che porta un razzo/bomba, sfere doppie, sfera + power-up (le tessere si trasformano e si attivano).

const T_ROCKET := 0.38
const T_BOMB := 0.42
const T_PLANE := 0.55
const T_COLOR := 0.5
const T_MORPH := 0.4


## Cerchio che si espande/restringe (onda d'urto, mirino).
class Ring extends Node2D:
	var radius: float = 0.0:
		set(v):
			radius = v
			queue_redraw()
	var life: float = 1.0:
		set(v):
			life = v
			queue_redraw()
	var col: Color = Color.WHITE

	func _draw() -> void:
		draw_circle(Vector2.ZERO, radius, Color(col.r, col.g, col.b, 0.16 * life))
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 56, Color(col.r, col.g, col.b, 0.9 * life), 9.0 * life + 2.0, true)


## Anima un gruppo di attivazioni consecutive (catena) e attende la fine.
## clear_cells: celle eliminate subito dopo (servono ai raggi del criceto speciale).
static func play_run(view: BoardView, run: Array, clear_cells: Array) -> void:
	# sfera + power-up: prima le tessere del colore si trasformano nel power-up, poi si attivano
	var converts: Array = []
	for ev in run:
		if ev.get("convert", false):
			converts.append(ev)
	if not converts.is_empty():
		_morph(view, converts)
		await view.get_tree().create_timer(T_MORPH).timeout
	var total: float = 0.0
	var k: int = 0
	for ev in run:
		var delay: float = minf(float(k) * 0.14, 0.7)
		total = maxf(total, _duration(ev) + delay)
		if delay <= 0.0:
			_launch(view, ev, clear_cells)
		else:
			view.get_tree().create_timer(delay).timeout.connect(func() -> void: _launch(view, ev, clear_cells))
		k += 1
	await view.get_tree().create_timer(total).timeout


static func _morph(view: BoardView, converts: Array) -> void:
	for ev in converts:
		var c: Vector2i = ev["cell"]
		var v: Variant = view.tile_views.get(c)
		if v != null and is_instance_valid(v):
			v.set_tile(BoardState.ANY, int(ev["special"]))
			v.scale = Vector2(1.3, 1.3)
		_flash(view, c, 0.0, Color(1, 0.95, 0.6, 0.9))


static func _duration(ev: Dictionary) -> float:
	var combo: String = str(ev.get("combo", ""))
	if combo == "planes":
		return T_PLANE + 0.45
	if combo == "plane_carry":
		return T_PLANE + 0.55
	if combo == "bomb_big":
		return T_BOMB + 0.25
	if combo != "":
		return T_COLOR + 0.2
	var sp: int = int(ev["special"])
	if sp == SpecialType.ROCKET_H or sp == SpecialType.ROCKET_V:
		return T_ROCKET + 0.1
	if sp == SpecialType.BOMB:
		return T_BOMB + 0.08
	if sp == SpecialType.FLYING:
		return T_PLANE + 0.15
	return T_COLOR + 0.1


static func _launch(view: BoardView, ev: Dictionary, clear_cells: Array) -> void:
	if not is_instance_valid(view) or view.engine == null:
		return
	view.ctx.play("special")
	view.ctx.haptic(30)
	_hide_origin(view, ev["cell"])
	var combo: String = str(ev.get("combo", ""))
	if combo == "":
		_effect(view, ev, clear_cells)
	elif combo == "planes":
		var k: int = 0
		for t in ev.get("targets", []):
			_flash(view, t, 0.0, Color(1, 1, 1, 0.8))
		for f in ev.get("flyers", []):
			_fly(view, ev["cell"], f, 0.14 * float(k), {})
			k += 1
	elif combo == "plane_carry":
		for t in ev.get("targets", []):
			_flash(view, t, 0.0, Color(1, 1, 1, 0.8))
		var target: Vector2i = ev.get("target", Vector2i(-1, -1))
		if target.x >= 0:
			_fly(view, ev["cell"], target, 0.0, {"cell": target, "special": int(ev["carry"]), "targets": ev.get("carry_targets", [])})
	elif combo == "cross":
		var c: Vector2i = ev["cell"]
		_rocket(view, c, SpecialType.ROCKET_H, ev.get("targets", []), true)
		_rocket(view, c, SpecialType.ROCKET_V, [], false)
	elif combo == "cross3":
		var c3: Vector2i = ev["cell"]
		for d in [-1, 0, 1]:
			var ch := Vector2i(c3.x, c3.y + d)
			var cv := Vector2i(c3.x + d, c3.y)
			if view.engine.board.is_active(ch):
				_rocket(view, ch, SpecialType.ROCKET_H, ev.get("targets", []) if d == 0 else [], d == 0)
			if view.engine.board.is_active(cv):
				_rocket(view, cv, SpecialType.ROCKET_V, [], false)
	elif combo == "bomb_big":
		_bomb(view, ev)
		_shake(view, 12.0)
	elif combo == "transform":
		# la sfera lancia raggi verso le tessere che si trasformano
		var conv_cells: Array = []
		for cvd in ev.get("converted", []):
			conv_cells.append(cvd["cell"])
		_color_ball(view, ev, conv_cells)
	else: # sfere doppie (color2, golden2)
		_color_ball(view, ev, clear_cells)


## Effetto di un singolo power-up (usato anche dal volante che lo porta a destinazione).
static func _effect(view: BoardView, ev: Dictionary, clear_cells: Array) -> void:
	var sp: int = int(ev["special"])
	if sp == SpecialType.ROCKET_H or sp == SpecialType.ROCKET_V:
		_rocket(view, ev["cell"], sp, ev.get("targets", []), true)
	elif sp == SpecialType.BOMB:
		_bomb(view, ev)
	elif sp == SpecialType.FLYING:
		var target: Vector2i = ev.get("target", Vector2i(-1, -1))
		for t in ev.get("targets", []):
			var tc: Vector2i = t
			if tc != target:
				_flash(view, tc, 0.0, Color(1, 1, 1, 0.8))
		if target.x >= 0:
			_fly(view, ev["cell"], target, 0.0, {})
	else:
		_color_ball(view, ev, clear_cells)


## Nasconde la tessera del power-up: al suo posto volano le copie animate.
static func _hide_origin(view: BoardView, c: Vector2i) -> void:
	var v: Variant = view.tile_views.get(c)
	if v != null and is_instance_valid(v):
		v.modulate.a = 0.0


static func _flash(view: BoardView, c: Vector2i, delay: float, col: Color = Color(1, 1, 0.75, 0.85)) -> void:
	if not view.engine.board.is_active(c):
		return
	var px: float = view.cell_px
	var r := ColorRect.new()
	r.color = col
	r.size = Vector2(px, px) * 0.92
	r.position = view.cell_pos(c) + Vector2(px, px) * 0.04
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	view._fx.add_child(r)
	var v: Variant = view.tile_views.get(c)
	var tw: Tween = view.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(r, "modulate:a", 1.0, 0.06)
	if v != null:
		tw.tween_callback(func() -> void: _pop(v))
	tw.tween_property(r, "modulate:a", 0.0, 0.22)
	tw.tween_callback(r.queue_free)


static func _pop(v: Variant) -> void:
	if v != null and is_instance_valid(v):
		v.scale = Vector2(1.15, 1.15)


static func _shake(view: BoardView, amp: float) -> void:
	var home: Vector2 = view.position
	var tw: Tween = view.create_tween()
	for i in 4:
		tw.tween_property(view, "position", home + Vector2(randf_range(-amp, amp), randf_range(-amp, amp)), 0.04)
	tw.tween_property(view, "position", home, 0.04)


static func _sprite(view: BoardView, special: int, at: Vector2) -> TileView:
	var spr := TileView.new()
	spr.show_hint = false
	spr.size = Vector2(view.cell_px, view.cell_px)
	spr.pivot_offset = spr.size / 2.0
	spr.set_tile(BoardState.ANY, special)
	spr.position = at - spr.size / 2.0
	view._fx.add_child(spr)
	return spr


# ---------------- razzo ----------------
## Due razzi partono dalla cella c (special = ROCKET_H o ROCKET_V). flash: illumina le celle in targets.
static func _rocket(view: BoardView, c: Vector2i, special: int, targets: Array, flash: bool) -> void:
	var horizontal: bool = special == SpecialType.ROCKET_H
	var b: BoardState = view.engine.board
	var origin: Vector2 = view.cell_center(c)
	var px: float = view.cell_px
	var dirs: Array = [Vector2(1, 0), Vector2(-1, 0)] if horizontal else [Vector2(0, -1), Vector2(0, 1)]
	for d in dirs:
		var steps: int
		if horizontal:
			steps = (b.cols - 1 - c.x) if d.x > 0.0 else c.x
		else:
			steps = c.y if d.y < 0.0 else (b.rows - 1 - c.y)
		var dist: float = (float(steps) + 0.9) * px
		var spr: TileView = _sprite(view, special, origin)
		if (horizontal and d.x < 0.0) or ((not horizontal) and d.y > 0.0):
			spr.rotation = PI
		var flame := CPUParticles2D.new()
		flame.position = Vector2(px * 0.5, px * 0.5)
		flame.local_coords = false
		flame.amount = 22
		flame.lifetime = 0.3
		flame.direction = Vector2(-1, 0) if horizontal else Vector2(0, 1)
		flame.spread = 18.0
		flame.initial_velocity_min = 30.0
		flame.initial_velocity_max = 90.0
		flame.gravity = Vector2.ZERO
		flame.scale_amount_min = 3.0
		flame.scale_amount_max = 6.0
		flame.color = Color("#ffb347")
		flame.emitting = true
		spr.add_child(flame)
		var tw: Tween = view.create_tween()
		tw.tween_property(spr, "position", spr.position + d * dist, T_ROCKET).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(spr.queue_free)
	if not flash:
		return
	# ogni tessera lungo la linea si illumina quando il razzo passa
	var span: float = float(maxi(1, (b.cols if horizontal else b.rows) / 2))
	for t in targets:
		var tc: Vector2i = t
		var dd: int = absi(tc.x - c.x) + absi(tc.y - c.y)
		_flash(view, tc, T_ROCKET * minf(1.0, float(dd) / span))


# ---------------- bomba ----------------
static func _bomb(view: BoardView, ev: Dictionary) -> void:
	var c: Vector2i = ev["cell"]
	var origin: Vector2 = view.cell_center(c)
	var reach: int = 1
	var targets: Array = ev.get("targets", [])
	for t in targets:
		var tc: Vector2i = t
		reach = maxi(reach, maxi(absi(tc.x - c.x), absi(tc.y - c.y)))
	var ring := Ring.new()
	ring.position = origin
	ring.col = Color("#ff9f43")
	view._fx.add_child(ring)
	var tw: Tween = view.create_tween().set_parallel(true)
	tw.tween_property(ring, "radius", (float(reach) + 0.6) * view.cell_px, T_BOMB).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "life", 0.0, T_BOMB)
	tw.chain().tween_callback(ring.queue_free)
	for t in targets:
		var tc2: Vector2i = t
		var d: int = maxi(absi(tc2.x - c.x), absi(tc2.y - c.y))
		_flash(view, tc2, 0.05 * float(d), Color(1, 0.7, 0.3, 0.8))
	view._burst(origin, Color("#ff9f43"), 26, 460.0)
	_shake(view, 7.0)


# ---------------- volante ----------------
## Un volante parte da from_cell verso target (dopo delay); all'arrivo puo' scatenare l'effetto carry (ev di un altro power-up).
static func _fly(view: BoardView, from_cell: Vector2i, target: Vector2i, delay: float, carry: Dictionary) -> void:
	if delay <= 0.0:
		_fly_now(view, from_cell, target, carry)
	else:
		view.get_tree().create_timer(delay).timeout.connect(func() -> void: _fly_now(view, from_cell, target, carry))


static func _fly_now(view: BoardView, from_cell: Vector2i, target: Vector2i, carry: Dictionary) -> void:
	if not is_instance_valid(view) or view.engine == null:
		return
	var px: float = view.cell_px
	var origin: Vector2 = view.cell_center(from_cell)
	var to: Vector2 = view.cell_center(target)
	var spr: TileView = _sprite(view, SpecialType.FLYING, origin)
	# linea guida e mirino sul bersaglio
	var ln := Line2D.new()
	ln.points = PackedVector2Array([origin, to])
	ln.width = 5.0
	ln.default_color = Color(1, 1, 1, 0.5)
	view._fx.add_child(ln)
	var lt: Tween = view.create_tween()
	lt.tween_property(ln, "modulate:a", 0.0, T_PLANE)
	lt.tween_callback(ln.queue_free)
	var aim := Ring.new()
	aim.position = to
	aim.col = Color("#ff6b6b")
	aim.radius = px * 0.9
	view._fx.add_child(aim)
	var at: Tween = view.create_tween().set_parallel(true)
	at.tween_property(aim, "radius", px * 0.42, T_PLANE)
	at.chain().tween_callback(aim.queue_free)
	# arco: ogni volante curva un po' diversamente in base alla direzione
	var side: float = -1.0 if to.x >= origin.x else 1.0
	var ctrl: Vector2 = (origin + to) / 2.0 + Vector2(side * px * 0.6, -px * 1.6)
	var tw: Tween = view.create_tween()
	tw.tween_method(func(f: float) -> void: _plane_step(f, spr, origin, ctrl, to), 0.0, 1.0, T_PLANE).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void: _plane_land(view, spr, target, to, carry))


static func _plane_step(f: float, spr: TileView, origin: Vector2, ctrl: Vector2, to: Vector2) -> void:
	if not is_instance_valid(spr):
		return
	var p: Vector2 = origin.lerp(ctrl, f).lerp(ctrl.lerp(to, f), f)
	var f2: float = minf(f + 0.03, 1.0)
	var p2: Vector2 = origin.lerp(ctrl, f2).lerp(ctrl.lerp(to, f2), f2)
	spr.position = p - spr.size / 2.0
	if p2 != p:
		spr.rotation = (p2 - p).angle()
	spr.scale = Vector2.ONE * (1.0 + 0.3 * sin(f * PI))


static func _plane_land(view: BoardView, spr: TileView, target: Vector2i, to: Vector2, carry: Dictionary) -> void:
	if is_instance_valid(spr):
		spr.queue_free()
	if not is_instance_valid(view):
		return
	_flash(view, target, 0.0, Color(1, 0.5, 0.4, 0.9))
	view._burst(to, Color("#ffd93d"), 20, 380.0)
	if not carry.is_empty():
		_effect(view, carry, [])


# ---------------- criceto speciale / dorato (e sfere doppie) ----------------
static func _color_ball(view: BoardView, ev: Dictionary, clear_cells: Array) -> void:
	var c: Vector2i = ev["cell"]
	var origin: Vector2 = view.cell_center(c)
	var ring := Ring.new()
	ring.position = origin
	ring.col = Color("#ffd93d")
	view._fx.add_child(ring)
	var rt: Tween = view.create_tween().set_parallel(true)
	rt.tween_property(ring, "radius", view.cell_px * 1.3, T_COLOR).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	rt.tween_property(ring, "life", 0.0, T_COLOR)
	rt.chain().tween_callback(ring.queue_free)
	var cells: Array = []
	for t in clear_cells:
		if t != c:
			cells.append(t)
	var step: int = maxi(1, int(ceil(float(cells.size()) / 30.0)))
	var i: int = 0
	for t in cells:
		var tc: Vector2i = t
		var tv: Variant = view.tile_views.get(tc)
		var col: Color = Color(1, 1, 0.8)
		if tv != null and is_instance_valid(tv) and tv.color_idx >= 0:
			col = TileView.PALETTE[tv.color_idx % TileView.PALETTE.size()]
		if i % step == 0:
			var ln := Line2D.new()
			ln.points = PackedVector2Array([origin, view.cell_center(tc)])
			ln.width = 8.0
			ln.default_color = col.lightened(0.3)
			view._fx.add_child(ln)
			var lt: Tween = view.create_tween().set_parallel(true)
			lt.tween_property(ln, "width", 1.0, T_COLOR)
			lt.tween_property(ln, "modulate:a", 0.0, T_COLOR)
			lt.chain().tween_callback(ln.queue_free)
		if i < 70:
			_flash(view, tc, 0.03 + 0.01 * float(i), col.lightened(0.5))
		i += 1
	view._burst(origin, Color("#ffd93d"), 24, 420.0)
