class_name TileView
extends Control
## Tessera disegnata a codice: bolla con ombre e luci (aspetto 3D finto) e muso di criceto.
## Grafica PROVVISORIA ma completa: gli asset definitivi potranno sostituire solo questo file.

const PALETTE := [Color("#ff6b6b"), Color("#ffd93d"), Color("#6bcb77"), Color("#4d96ff"), Color("#b983ff"), Color("#ff9ecf")]
static var face_color: Color = Color("#fff1d6")

var color_idx: int = 0
var special: int = 0
var obstacle: int = 0   # != 0: vista di un ostacolo
var hp: int = 0
var obs_color: int = -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func set_tile(c: int, sp: int = 0) -> void:
	color_idx = c
	special = sp
	obstacle = 0
	queue_redraw()


func set_special(sp: int) -> void:
	special = sp
	queue_redraw()


func set_obstacle(kind: int, p_hp: int, col: int = -1) -> void:
	obstacle = kind
	hp = p_hp
	obs_color = col
	queue_redraw()


func set_obstacle_hp(p_hp: int) -> void:
	hp = p_hp
	queue_redraw()


func _draw() -> void:
	var s: float = minf(size.x, size.y)
	var c: Vector2 = size / 2.0
	if obstacle != 0:
		_draw_obstacle(s, c)
	else:
		_draw_tile(s, c)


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


func _draw_tile(s: float, c: Vector2) -> void:
	var r: float = s * 0.42
	var any: bool = color_idx < 0
	var base: Color = Color("#f4f0ff") if any else PALETTE[color_idx % PALETTE.size()]
	if special == SpecialType.GOLDEN:
		base = Color("#ffcc33")
	# ombra a terra (ellisse appiattita) e corpo a strati con luce dall'alto a sinistra
	_ellipse(c + Vector2(0, r * 0.92), r * 0.86, r * 0.2, Color(0, 0, 0, 0.26))
	for i in 10:
		var t: float = float(i) / 9.0
		draw_circle(c + Vector2(-0.045, -0.06) * r * float(i), r * (1.0 - 0.085 * float(i)), base.darkened(0.34).lerp(base.lightened(0.45), t))
	draw_arc(c, r, 0.0, TAU, 44, base.darkened(0.5), 3.5, true)
	draw_arc(c, r * 0.9, PI * 1.05, PI * 1.6, 18, Color(1, 1, 1, 0.38), r * 0.1, true)
	draw_arc(c, r * 0.92, PI * 0.1, PI * 0.5, 12, base.darkened(0.3), r * 0.08, true)
	_ellipse(c + Vector2(-0.38, -0.52) * r, r * 0.22, r * 0.12, Color(1, 1, 1, 0.7))
	if any:
		for i in 6:
			draw_arc(c, r * 0.92, float(i) * TAU / 6.0, float(i + 1) * TAU / 6.0, 8, PALETTE[i], 7.0, true)
	_draw_face(c, r, base)
	_draw_special(c, r)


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


func _draw_special(c: Vector2, r: float) -> void:
	if special == SpecialType.FLYING:
		for sx in [-1.0, 1.0]:
			_poly([c + Vector2(sx * 0.75, -0.05) * r, c + Vector2(sx * 1.25, -0.6) * r, c + Vector2(sx * 1.2, 0.1) * r, c + Vector2(sx * 0.8, 0.3) * r], Color(1, 1, 1, 0.92))
	elif special == SpecialType.ROCKET_H:
		for sx in [-1.0, 1.0]:
			_poly([c + Vector2(sx * 1.12, 0) * r, c + Vector2(sx * 0.78, -0.3) * r, c + Vector2(sx * 0.78, 0.3) * r], Color("#fff6d6"))
	elif special == SpecialType.ROCKET_V:
		for sy in [-1.0, 1.0]:
			_poly([c + Vector2(0, sy * 1.12) * r, c + Vector2(-0.3, sy * 0.78) * r, c + Vector2(0.3, sy * 0.78) * r], Color("#fff6d6"))
	elif special == SpecialType.BOMB:
		draw_circle(c + Vector2(0.6, 0.62) * r, r * 0.34, Color("#2b2b2b"))
		draw_circle(c + Vector2(0.5, 0.5) * r, r * 0.1, Color(1, 1, 1, 0.5))
		draw_line(c + Vector2(0.72, 0.4) * r, c + Vector2(0.9, 0.2) * r, Color("#8a5a2b"), 3.0)
		draw_circle(c + Vector2(0.92, 0.18) * r, r * 0.1, Color("#ffd93d"))
	elif special == SpecialType.COLOR_BOMB:
		for i in 5:
			var a: float = -PI / 2.0 + float(i) * TAU / 5.0
			draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.92, r * 0.1, Color("#ffd93d"))
	elif special == SpecialType.GOLDEN:
		_poly([c + Vector2(-0.45, -0.75) * r, c + Vector2(-0.3, -1.1) * r, c + Vector2(-0.12, -0.8) * r, c + Vector2(0, -1.15) * r,
			c + Vector2(0.12, -0.8) * r, c + Vector2(0.3, -1.1) * r, c + Vector2(0.45, -0.75) * r], Color("#ffe066"))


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
