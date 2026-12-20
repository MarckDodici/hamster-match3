class_name TileView
extends Control
## Tessera disegnata a codice: bolla con ombre e luci (aspetto 3D finto) e muso di criceto.
## I power-up (razzo, bomba, volante, criceto speciale e dorato) NON hanno colore: sono oggetti
## con grafica propria, animati (fiamma, scintille, rotazione) e con le frecce che mostrano cosa colpiscono.
## Grafica PROVVISORIA ma completa: gli asset definitivi potranno sostituire solo questo file.

const PALETTE := [Color("#ff6b6b"), Color("#ffd93d"), Color("#6bcb77"), Color("#4d96ff"), Color("#b983ff"), Color("#ff9ecf")]
static var face_color: Color = Color("#fff1d6")

var color_idx: int = 0
var special: int = 0
var obstacle: int = 0   # != 0: vista di un ostacolo
var hp: int = 0
var obs_color: int = -1
var has_note: bool = false   # nota musicale (meccanica gramophone)
var show_hint: bool = true   # frecce e inclinazione "da tavolo"; spente nelle copie usate dalle animazioni

var _t: float = 0.0
var _acc: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	_t = randf() * 10.0
	set_process(false)


func set_tile(c: int, sp: int = 0) -> void:
	color_idx = c
	special = sp
	obstacle = 0
	has_note = false
	set_process(sp != SpecialType.NONE)
	queue_redraw()


func set_note(value: bool) -> void:
	has_note = value
	queue_redraw()


func set_special(sp: int) -> void:
	special = sp
	set_process(sp != SpecialType.NONE and obstacle == 0)
	queue_redraw()


func set_obstacle(kind: int, p_hp: int, col: int = -1) -> void:
	obstacle = kind
	hp = p_hp
	obs_color = col
	set_process(false)
	queue_redraw()


func set_obstacle_hp(p_hp: int) -> void:
	hp = p_hp
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size / 2.0
	if obstacle != 0:
		_draw_obstacle(s, c)
	elif special != SpecialType.NONE:
		_draw_power(c, s * 0.42)
	else:
		_draw_tile(s, c)
		if has_note:
			draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.62, size.y * 0.27), "♪", HORIZONTAL_ALIGNMENT_CENTER, size.x * 0.25, int(s * 0.27), Color.WHITE)


func _poly(points: Array, col: Color, outline: Color = Color(0.25, 0.15, 0.1, 0.9)) -> void:
	var pts := PackedVector2Array(points)
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, outline, 2.0, true)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = float(i) * TAU / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _star(c: Vector2, outer: float, inner: float, col: Color, rot: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a: float = rot + float(i) * PI / 5.0
		var rr: float = outer if i % 2 == 0 else inner
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)
	pts.append(pts[0])
	draw_polyline(pts, Color(0.3, 0.2, 0.1, 0.8), 2.0, true)


func _draw_tile(s: float, c: Vector2) -> void:
	var r: float = s * 0.42
	var base: Color = PALETTE[maxi(0, color_idx) % PALETTE.size()]
	# ombra a terra (ellisse appiattita) e corpo a strati con luce dall'alto a sinistra
	_ellipse(c + Vector2(0, r * 0.92), r * 0.86, r * 0.2, Color(0, 0, 0, 0.26))
	for i in 10:
		var t: float = float(i) / 9.0
		draw_circle(c + Vector2(-0.045, -0.06) * r * float(i), r * (1.0 - 0.085 * float(i)), base.darkened(0.34).lerp(base.lightened(0.45), t))
	draw_arc(c, r, 0.0, TAU, 44, base.darkened(0.5), 3.5, true)
	draw_arc(c, r * 0.9, PI * 1.05, PI * 1.6, 18, Color(1, 1, 1, 0.38), r * 0.1, true)
	draw_arc(c, r * 0.92, PI * 0.1, PI * 0.5, 12, base.darkened(0.3), r * 0.08, true)
	_ellipse(c + Vector2(-0.38, -0.52) * r, r * 0.22, r * 0.12, Color(1, 1, 1, 0.7))
	_draw_face(c, r, base)


func _draw_face(c: Vector2, r: float, base: Color) -> void:
	var ear: Color = base.lightened(0.15)
	for sx in [-1.0, 1.0]:
		draw_circle(c + Vector2(sx * 0.5, -0.62) * r, r * 0.28, ear.darkened(0.35))
		draw_circle(c + Vector2(sx * 0.5, -0.62) * r, r * 0.21, Color("#ffb3c1"))
	draw_circle(c + Vector2(0, 0.1) * r, r * 0.67, face_color.darkened(0.12))
	draw_circle(c + Vector2(0, 0.07) * r, r * 0.64, face_color)
	for sx in [-1.0, 1.0]:
		draw_circle(c + Vector2(sx * 0.43, 0.3) * r, r * 0.17, Color(1, 0.55, 0.6, 0.6))
		draw_circle(c + Vector2(sx * 0.25, -0.04) * r, r * 0.115, Color("#2b1b12"))
		draw_circle(c + Vector2(sx * 0.25 - 0.04, -0.08) * r, r * 0.045, Color.WHITE)
		draw_circle(c + Vector2(sx * 0.25 + 0.03, 0.0) * r, r * 0.02, Color(1, 1, 1, 0.8))
		draw_line(c + Vector2(sx * 0.4, 0.22) * r, c + Vector2(sx * 0.78, 0.16) * r, Color(0.45, 0.3, 0.2, 0.6), 1.5, true)
		draw_line(c + Vector2(sx * 0.4, 0.3) * r, c + Vector2(sx * 0.78, 0.34) * r, Color(0.45, 0.3, 0.2, 0.6), 1.5, true)
	draw_circle(c + Vector2(0, 0.14) * r, r * 0.075, Color("#d96a7a"))
	draw_arc(c + Vector2(-0.07, 0.2) * r, r * 0.07, 0.2, PI - 0.2, 8, Color("#7a4a3a"), 2.0, true)
	draw_arc(c + Vector2(0.07, 0.2) * r, r * 0.07, 0.2, PI - 0.2, 8, Color("#7a4a3a"), 2.0, true)
	draw_rect(Rect2(c + Vector2(-0.06, 0.26) * r, Vector2(0.12, 0.1) * r), Color.WHITE)


# ---------------- power-up (senza colore) ----------------
func _draw_power(c: Vector2, r: float) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_t * 3.0)
	_ellipse(c + Vector2(0, r * 0.98), r * 0.8, r * 0.17, Color(0, 0, 0, 0.26))
	draw_circle(c, r * (1.08 + 0.06 * pulse), Color(1, 0.95, 0.55, 0.10 + 0.08 * pulse))
	if special == SpecialType.ROCKET_H:
		_draw_rocket(c, r, 0.0)
	elif special == SpecialType.ROCKET_V:
		_draw_rocket(c, r, -PI / 2.0)
	elif special == SpecialType.BOMB:
		_draw_bomb(c, r)
	elif special == SpecialType.FLYING:
		_draw_plane(c, r)
	else:
		_draw_ball(c, r, special == SpecialType.GOLDEN)


## Razzo che punta verso +x (ruotato di ang). Le frecce doppie mostrano la linea che colpisce.
func _draw_rocket(c: Vector2, r: float, ang: float) -> void:
	draw_set_transform(c, ang, Vector2.ONE)
	if show_hint:
		var hint := Color(1, 1, 1, 0.55)
		draw_line(Vector2(-1.05, 0) * r, Vector2(1.05, 0) * r, hint, r * 0.07, true)
		for sx in [-1.0, 1.0]:
			_poly([Vector2(sx * 1.2, 0) * r, Vector2(sx * 0.96, -0.2) * r, Vector2(sx * 0.96, 0.2) * r], hint, Color(0, 0, 0, 0))
	var wob: float = 0.08 * sin(_t * 22.0)
	_poly([Vector2(-0.6, -0.2) * r, Vector2(-1.02 - wob, 0) * r, Vector2(-0.6, 0.2) * r], Color("#ff9f1c"), Color(0.5, 0.2, 0, 0.8))
	_poly([Vector2(-0.6, -0.1) * r, Vector2(-0.85 - wob, 0) * r, Vector2(-0.6, 0.1) * r], Color("#ffe066"), Color(0, 0, 0, 0))
	for sy in [-1.0, 1.0]:
		_poly([Vector2(-0.5, sy * 0.26) * r, Vector2(-0.82, sy * 0.66) * r, Vector2(-0.22, sy * 0.26) * r], Color("#e8473f"))
	_poly([Vector2(-0.64, -0.28) * r, Vector2(0.36, -0.28) * r, Vector2(0.36, 0.28) * r, Vector2(-0.64, 0.28) * r], Color("#e4eaf3"))
	_poly([Vector2(-0.6, -0.24) * r, Vector2(0.34, -0.24) * r, Vector2(0.34, -0.1) * r, Vector2(-0.6, -0.1) * r], Color(1, 1, 1, 0.85), Color(0, 0, 0, 0))
	draw_rect(Rect2(Vector2(-0.4, -0.28) * r, Vector2(0.14, 0.56) * r), Color("#e8473f"))
	_poly([Vector2(0.36, -0.28) * r, Vector2(0.9, 0) * r, Vector2(0.36, 0.28) * r], Color("#e8473f"))
	draw_circle(Vector2(0.06, 0) * r, r * 0.15, Color("#35506b"))
	draw_circle(Vector2(0.06, 0) * r, r * 0.115, Color("#7fd0ff"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Bomba nera lucida con miccia e scintilla che sfarfalla.
func _draw_bomb(c: Vector2, r: float) -> void:
	var bc: Vector2 = c + Vector2(0, 0.14) * r
	for i in 7:
		var t: float = float(i) / 6.0
		draw_circle(bc + Vector2(-0.05, -0.06) * r * float(i) * 0.8, r * 0.66 * (1.0 - 0.09 * float(i)), Color("#1a1d26").lerp(Color("#59627a"), t))
	draw_arc(bc, r * 0.66, 0.0, TAU, 40, Color("#0e1016"), 3.0, true)
	_ellipse(bc + Vector2(-0.26, -0.28) * r, r * 0.2, r * 0.11, Color(1, 1, 1, 0.55))
	_poly([c + Vector2(-0.2, -0.6) * r, c + Vector2(0.2, -0.6) * r, c + Vector2(0.17, -0.4) * r, c + Vector2(-0.17, -0.4) * r], Color("#7d8696"))
	var fuse := PackedVector2Array([c + Vector2(0.0, -0.6) * r, c + Vector2(0.1, -0.78) * r, c + Vector2(0.3, -0.84) * r, c + Vector2(0.42, -0.98) * r])
	draw_polyline(fuse, Color("#c8a165"), 3.0, true)
	var flick: float = 0.85 + 0.3 * sin(_t * 18.0)
	_star(c + Vector2(0.44, -1.0) * r, r * 0.26 * flick, r * 0.1, Color("#ffd93d"), _t * 4.0)
	draw_circle(c + Vector2(0.44, -1.0) * r, r * 0.07, Color("#ff7b1c"))


## Criceto volante: aeroplano di carta con un piccolo pilota.
func _draw_plane(c: Vector2, r: float) -> void:
	var bob: float = sin(_t * 3.0) * 0.05 * r
	draw_set_transform(c + Vector2(0, bob), -0.5 if show_hint else 0.0, Vector2.ONE)
	if show_hint:
		for i in 3:
			draw_circle(Vector2(-1.0 - 0.2 * float(i), 0.1 * float(i)) * r, r * (0.1 - 0.025 * float(i)), Color(1, 1, 1, 0.6 - 0.18 * float(i)))
	_poly([Vector2(-0.88, -0.55) * r, Vector2(0.98, 0) * r, Vector2(-0.36, -0.02) * r], Color("#ffffff"))
	_poly([Vector2(-0.88, 0.55) * r, Vector2(0.98, 0) * r, Vector2(-0.36, 0.02) * r], Color("#c3d0e4"))
	_poly([Vector2(-0.88, -0.55) * r, Vector2(-0.36, -0.02) * r, Vector2(-0.52, 0.0) * r, Vector2(-0.88, 0.02) * r], Color("#aab8cf"))
	draw_line(Vector2(-0.5, 0) * r, Vector2(0.98, 0) * r, Color("#8393ad"), 2.0, true)
	for sx in [-0.22, 0.0]:
		draw_circle(Vector2(sx - 0.1, -0.42) * r, r * 0.09, Color("#ffb3c1"))
	draw_circle(Vector2(-0.12, -0.24) * r, r * 0.23, face_color.darkened(0.2))
	draw_circle(Vector2(-0.12, -0.24) * r, r * 0.2, face_color)
	draw_circle(Vector2(-0.05, -0.28) * r, r * 0.04, Color("#2b1b12"))
	draw_circle(Vector2(-0.19, -0.28) * r, r * 0.04, Color("#2b1b12"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Palla arcobaleno (criceto speciale) o palla dorata: scintille che girano attorno.
func _draw_ball(c: Vector2, r: float, golden: bool) -> void:
	var rad: float = r * 0.82
	var rot: float = _t * 0.7
	if golden:
		for i in 8:
			var tt: float = float(i) / 7.0
			draw_circle(c + Vector2(-0.03, -0.04) * rad * float(i), rad * (1.0 - 0.09 * float(i)), Color("#a8741a").lerp(Color("#ffe27a"), tt))
	else:
		for i in 6:
			var a0: float = rot + float(i) * TAU / 6.0
			var a1: float = a0 + TAU / 6.0
			var pts := PackedVector2Array([c])
			for k in 7:
				var a: float = lerpf(a0, a1, float(k) / 6.0)
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, PALETTE[i])
	draw_arc(c, rad, 0.0, TAU, 44, Color(0.25, 0.15, 0.1, 0.9), 3.0, true)
	draw_arc(c, rad * 0.88, PI * 1.05, PI * 1.6, 16, Color(1, 1, 1, 0.55), rad * 0.1, true)
	_ellipse(c + Vector2(-0.38, -0.5) * rad, rad * 0.2, rad * 0.11, Color(1, 1, 1, 0.7))
	_star(c, rad * 0.5, rad * 0.22, Color("#fff4b0") if golden else Color.WHITE, -PI / 2.0 + rot * 0.3)
	for i in 4:
		var a: float = _t * 1.6 + float(i) * TAU / 4.0
		var sz: float = r * 0.1 * (0.6 + 0.4 * sin(_t * 6.0 + float(i)))
		_star(c + Vector2(cos(a), sin(a)) * r * 1.0, sz * 1.6, sz * 0.5, Color(1, 1, 0.8, 0.95), a)


func _draw_obstacle(s: float, c: Vector2) -> void:
	var rect := Rect2(Vector2(s * 0.06, s * 0.06), Vector2(s * 0.88, s * 0.88))
	if obstacle == ObstacleType.CARPET:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.72, 0.5, 0.95, 0.55)
		sb.set_corner_radius_all(int(s * 0.18))
		sb.set_border_width_all(4 if hp <= 1 else 9)
		sb.border_color = Color("#8a4fd6")
		draw_style_box(sb, rect)
	elif obstacle == ObstacleType.CAGE:
		draw_rect(rect, Color("#5b5b66"), false, 6.0)
		for i in range(1, 5):
			var x: float = rect.position.x + rect.size.x * float(i) / 5.0
			draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), Color("#7a7a88"), 5.0)
		draw_rect(Rect2(c + Vector2(-s * 0.1, -s * 0.04), Vector2(s * 0.2, s * 0.16)), Color("#ffd93d"))
		if hp > 1:
			draw_arc(c + Vector2(0, -s * 0.04), s * 0.07, PI, TAU, 10, Color("#ffd93d"), 4.0)
	elif obstacle >= 1000:
		var points := PackedVector2Array([c + Vector2(0, -s * 0.43), c + Vector2(s * 0.38, -s * 0.18), c + Vector2(s * 0.32, s * 0.32), c + Vector2(-s * 0.32, s * 0.32), c + Vector2(-s * 0.38, -s * 0.18)])
		draw_colored_polygon(points, Color("#39a9b8"))
		points.append(points[0])
		draw_polyline(points, Color("#145b69"), 5.0, true)
		var mechanic_label: String = ObstacleType.name_of(obstacle).replace("_", " ").to_upper()
		if mechanic_label.length() > 5:
			mechanic_label = mechanic_label.substr(0, 5)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 5, rect.position.y + s * 0.22), mechanic_label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - 10, int(s * 0.19), Color.WHITE)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.end.y - 6), str(hp), HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 10, int(s * 0.28), Color.WHITE)
	else:
		var sb2 := StyleBoxFlat.new()
		sb2.bg_color = Color("#b9783a")
		sb2.set_corner_radius_all(int(s * 0.1))
		sb2.set_border_width_all(6)
		sb2.border_color = Color("#6b3f1b")
		draw_style_box(sb2, rect)
		for i in range(1, 3):
			var y: float = rect.position.y + rect.size.y * float(i) / 3.0
			draw_line(Vector2(rect.position.x + 6, y), Vector2(rect.end.x - 6, y), Color("#6b3f1b"), 4.0)
		if obstacle == ObstacleType.COLOR_CRATE and obs_color >= 0:
			var tint: Color = PALETTE[obs_color % PALETTE.size()]
			draw_circle(c, s * 0.2, tint)
			draw_arc(c, s * 0.2, 0.0, TAU, 20, Color("#4a2a10"), 3.0)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x, rect.end.y - 6), str(hp), HORIZONTAL_ALIGNMENT_RIGHT, rect.size.x - 10, int(s * 0.28), Color("#fff3d6"))
