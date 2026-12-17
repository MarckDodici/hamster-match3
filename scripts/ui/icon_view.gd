class_name IconView
extends Control
## Icone vettoriali disegnate a codice (monete, cuori, stelle, gadget, menu...).

var kind: String = "coin"


func _init(p_kind: String = "coin", px: float = 56.0) -> void:
	kind = p_kind
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_kind(k: String) -> void:
	kind = k
	queue_redraw()


func _draw() -> void:
	IconView.draw_icon(self, kind, size / 2.0, minf(size.x, size.y))


static func _pts(c: Vector2, u: float, arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(c + Vector2(p[0], p[1]) * u)
	return out


static func _poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, outline: Color) -> void:
	ci.draw_colored_polygon(pts, fill)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, outline, 3.0, true)


static func draw_star(ci: CanvasItem, c: Vector2, r: float, fill: Color, outline: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a: float = -PI / 2.0 + float(i) * PI / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.46))
	ci.draw_colored_polygon(pts, fill)
	var closed: PackedVector2Array = pts.duplicate()
	closed.append(pts[0])
	ci.draw_polyline(closed, outline, maxf(2.0, r * 0.1), true)


static func _arrow(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, w: float) -> void:
	ci.draw_line(a, b, col, w, true)
	var d: Vector2 = (b - a).normalized()
	var n := Vector2(-d.y, d.x)
	ci.draw_colored_polygon(PackedVector2Array([b + d * w * 1.2, b - d * w * 0.8 + n * w * 1.3, b - d * w * 0.8 - n * w * 1.3]), col)


static func draw_icon(ci: CanvasItem, kind: String, c: Vector2, s: float) -> void:
	var u: float = s * 0.45
	var ink: Color = Color("#3b2410")
	if kind == "coin":
		ci.draw_circle(c + Vector2(0, u * 0.1), u, Color(0, 0, 0, 0.25))
		ci.draw_circle(c, u, Color("#d9a000"))
		ci.draw_circle(c, u * 0.86, Color("#ffd23f"))
		ci.draw_arc(c, u * 0.58, 0.0, TAU, 24, Color("#d9a000"), u * 0.12, true)
		ci.draw_circle(c + Vector2(-0.3, -0.35) * u, u * 0.16, Color(1, 1, 1, 0.65))
	elif kind == "coins_1":
		draw_icon(ci, "coin", c, s * 0.85)
	elif kind == "coins_2":
		for p in [Vector2(-0.5, 0.35), Vector2(0.5, 0.35), Vector2(0, -0.3)]:
			draw_icon(ci, "coin", c + p * u, s * 0.56)
	elif kind == "coins_3":
		for p in [Vector2(-0.6, 0.5), Vector2(0, 0.5), Vector2(0.6, 0.5), Vector2(-0.3, 0.0), Vector2(0.3, 0.0), Vector2(0, -0.5)]:
			draw_icon(ci, "coin", c + p * u, s * 0.46)
	elif kind == "heart":
		var col: Color = Color("#ff4d6d")
		ci.draw_circle(c + Vector2(-0.3, -0.2) * u, u * 0.5, col)
		ci.draw_circle(c + Vector2(0.3, -0.2) * u, u * 0.5, col)
		ci.draw_colored_polygon(_pts(c, u, [[-0.78, -0.02], [0.78, -0.02], [0, 0.95]]), col)
		ci.draw_circle(c + Vector2(-0.42, -0.35) * u, u * 0.14, Color(1, 1, 1, 0.6))
	elif kind == "star":
		draw_star(ci, c, u * 1.1, Color("#ffd23f"), Color("#c98a00"))
	elif kind == "star_empty":
		draw_star(ci, c, u * 1.1, Color("#8f8372"), Color("#5f554a"))
	elif kind == "gift":
		ci.draw_rect(Rect2(c + Vector2(-0.8, -0.1) * u, Vector2(1.6, 1.0) * u), Color("#ff6b6b"))
		ci.draw_rect(Rect2(c + Vector2(-0.9, -0.45) * u, Vector2(1.8, 0.4) * u), Color("#ff8787"))
		ci.draw_rect(Rect2(c + Vector2(-0.13, -0.45) * u, Vector2(0.26, 1.35) * u), Color("#ffd93d"))
		ci.draw_circle(c + Vector2(-0.3, -0.6) * u, u * 0.26, Color("#ffd93d"))
		ci.draw_circle(c + Vector2(0.3, -0.6) * u, u * 0.26, Color("#ffd93d"))
	elif kind == "bag":
		ci.draw_arc(c + Vector2(0, -0.2) * u, u * 0.45, PI, TAU, 16, Color("#2f6fd0"), u * 0.14, true)
		_poly(ci, _pts(c, u, [[-0.75, -0.25], [0.75, -0.25], [0.9, 0.85], [-0.9, 0.85]]), Color("#4d96ff"), Color("#2f6fd0"))
		draw_star(ci, c + Vector2(0, 0.28) * u, u * 0.3, Color("#ffd23f"), Color("#c98a00"))
	elif kind == "book":
		ci.draw_rect(Rect2(c + Vector2(-0.9, -0.7) * u, Vector2(1.8, 1.5) * u), Color("#8a5a2b"))
		ci.draw_rect(Rect2(c + Vector2(-0.8, -0.6) * u, Vector2(0.78, 1.3) * u), Color("#fff6dc"))
		ci.draw_rect(Rect2(c + Vector2(0.02, -0.6) * u, Vector2(0.78, 1.3) * u), Color("#fff0c8"))
		for i in 3:
			ci.draw_line(c + Vector2(-0.65, -0.3 + 0.3 * float(i)) * u, c + Vector2(-0.15, -0.3 + 0.3 * float(i)) * u, Color("#c9b48a"), 3.0)
	elif kind == "palette":
		ci.draw_circle(c, u, Color("#e8c48a"))
		ci.draw_arc(c, u, 0.0, TAU, 24, Color("#a8793a"), 4.0, true)
		var cols: Array = ["#ff6b6b", "#ffd93d", "#6bcb77", "#4d96ff"]
		for i in 4:
			var a: float = -PI * 0.9 + float(i) * 0.75
			ci.draw_circle(c + Vector2(cos(a), sin(a)) * u * 0.58, u * 0.2, Color(cols[i]))
		ci.draw_circle(c + Vector2(0.4, 0.45) * u, u * 0.2, Color("#8a5a2b"))
	elif kind == "user":
		ci.draw_circle(c + Vector2(0, -0.4) * u, u * 0.42, Color("#ffd9a0"))
		var arc := PackedVector2Array()
		for i in 13:
			var a2: float = PI + float(i) * PI / 12.0
			arc.append(c + Vector2(cos(a2) * 0.85, 0.95 + sin(a2) * 0.85) * u)
		ci.draw_colored_polygon(arc, Color("#4d96ff"))
	elif kind == "gear":
		var pts := PackedVector2Array()
		for i in 16:
			var a3: float = float(i) * TAU / 16.0
			pts.append(c + Vector2(cos(a3), sin(a3)) * u * (1.0 if i % 2 == 0 else 0.74))
		_poly(ci, pts, Color("#9fb2c8"), Color("#5f7389"))
		ci.draw_circle(c, u * 0.34, Color("#5f7389"))
	elif kind == "play":
		_poly(ci, _pts(c, u, [[-0.45, -0.75], [-0.45, 0.75], [0.8, 0]]), Color.WHITE, Color("#2a7a3a"))
	elif kind == "pause":
		ci.draw_rect(Rect2(c + Vector2(-0.55, -0.7) * u, Vector2(0.38, 1.4) * u), Color.WHITE)
		ci.draw_rect(Rect2(c + Vector2(0.17, -0.7) * u, Vector2(0.38, 1.4) * u), Color.WHITE)
	elif kind == "check":
		ci.draw_polyline(_pts(c, u, [[-0.6, 0.0], [-0.15, 0.5], [0.7, -0.5]]), Color.WHITE, u * 0.28, true)
	elif kind == "lock":
		ci.draw_arc(c + Vector2(0, -0.2) * u, u * 0.4, PI, TAU, 12, Color("#cfc6b8"), u * 0.16, true)
		ci.draw_rect(Rect2(c + Vector2(-0.6, -0.2) * u, Vector2(1.2, 1.0) * u), Color("#cfc6b8"))
		ci.draw_circle(c + Vector2(0, 0.3) * u, u * 0.14, Color("#7a7060"))
	elif kind == "hammer":
		ci.draw_line(c + Vector2(0.3, 0.0) * u, c + Vector2(-0.7, 0.9) * u, Color("#a8793a"), u * 0.3, true)
		_poly(ci, _pts(c, u, [[0.0, -0.85], [0.85, -0.15], [0.5, 0.25], [-0.35, -0.45]]), Color("#9aa7b5"), ink)
	elif kind == "bomb":
		ci.draw_circle(c + Vector2(0, 0.15) * u, u * 0.75, Color("#2b2b2b"))
		ci.draw_circle(c + Vector2(-0.25, -0.05) * u, u * 0.18, Color(1, 1, 1, 0.45))
		ci.draw_line(c + Vector2(0.4, -0.45) * u, c + Vector2(0.7, -0.85) * u, Color("#a8793a"), u * 0.14, true)
		ci.draw_circle(c + Vector2(0.75, -0.9) * u, u * 0.2, Color("#ffd93d"))
	elif kind == "rocket":
		ci.draw_colored_polygon(_pts(c, u, [[-0.4, 0.3], [-0.85, 0.85], [-0.3, 0.6]]), Color("#ff6b6b"))
		ci.draw_colored_polygon(_pts(c, u, [[0.4, 0.3], [0.85, 0.85], [0.3, 0.6]]), Color("#ff6b6b"))
		_poly(ci, _pts(c, u, [[0.0, -0.95], [0.4, -0.3], [0.4, 0.6], [-0.4, 0.6], [-0.4, -0.3]]), Color("#f4f4f4"), ink)
		ci.draw_colored_polygon(_pts(c, u, [[0.0, -0.95], [0.4, -0.3], [-0.4, -0.3]]), Color("#ff6b6b"))
		ci.draw_colored_polygon(_pts(c, u, [[-0.25, 0.65], [0.25, 0.65], [0.0, 1.05]]), Color("#ffb347"))
	elif kind == "plane":
		ci.draw_set_transform(c, -0.45, Vector2.ONE)
		_poly(ci, _pts(Vector2.ZERO, u, [[-0.95, -0.55], [1.0, 0.0], [-0.35, -0.02]]), Color.WHITE, Color("#5f7389"))
		_poly(ci, _pts(Vector2.ZERO, u, [[-0.95, 0.55], [1.0, 0.0], [-0.35, 0.02]]), Color("#c3d0e4"), Color("#5f7389"))
		ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif kind == "special":
		var pal: Array = [Color("#ff6b6b"), Color("#ffd93d"), Color("#6bcb77"), Color("#4d96ff"), Color("#b983ff"), Color("#ff9ecf")]
		for i in 6:
			var a0: float = float(i) * TAU / 6.0
			var wp := PackedVector2Array([c])
			for k in 7:
				var ak: float = lerpf(a0, a0 + TAU / 6.0, float(k) / 6.0)
				wp.append(c + Vector2(cos(ak), sin(ak)) * u * 0.95)
			ci.draw_colored_polygon(wp, pal[i])
		ci.draw_arc(c, u * 0.95, 0.0, TAU, 32, Color("#5a3a20"), 3.0, true)
		draw_star(ci, c, u * 0.5, Color.WHITE, Color("#c98a00"))
	elif kind == "crown":
		_poly(ci, _pts(c, u, [[-0.9, 0.6], [-0.9, -0.45], [-0.42, 0.0], [0.0, -0.8], [0.42, 0.0], [0.9, -0.45], [0.9, 0.6]]), Color("#ffd23f"), Color("#c98a00"))
		ci.draw_rect(Rect2(c + Vector2(-0.9, 0.35) * u, Vector2(1.8, 0.28) * u), Color("#e0a800"))
		for p in [Vector2(-0.45, 0.15), Vector2(0, 0.05), Vector2(0.45, 0.15)]:
			ci.draw_circle(c + p * u, u * 0.1, Color("#ff4d6d"))
	elif kind == "toolbox":
		ci.draw_arc(c + Vector2(0, -0.25) * u, u * 0.4, PI, TAU, 14, Color("#5f7389"), u * 0.14, true)
		_poly(ci, _pts(c, u, [[-0.9, -0.3], [0.9, -0.3], [0.9, 0.8], [-0.9, 0.8]]), Color("#e8473f"), Color("#7a1f1a"))
		ci.draw_rect(Rect2(c + Vector2(-0.9, 0.0) * u, Vector2(1.8, 0.12) * u), Color("#7a1f1a"))
		ci.draw_rect(Rect2(c + Vector2(-0.14, -0.1) * u, Vector2(0.28, 0.34) * u), Color("#ffd23f"))
	elif kind == "shuffle":
		_arrow(ci, c + Vector2(-0.8, -0.4) * u, c + Vector2(0.7, -0.4) * u, Color.WHITE, u * 0.16)
		_arrow(ci, c + Vector2(0.8, 0.4) * u, c + Vector2(-0.7, 0.4) * u, Color.WHITE, u * 0.16)
	elif kind == "arrows_h":
		_arrow(ci, c, c + Vector2(0.85, 0) * u, Color.WHITE, u * 0.16)
		_arrow(ci, c, c + Vector2(-0.85, 0) * u, Color.WHITE, u * 0.16)
	elif kind == "row":
		ci.draw_rect(Rect2(c + Vector2(-0.9, -0.2) * u, Vector2(1.8, 0.4) * u), Color.WHITE)
		_arrow(ci, c + Vector2(0.4, 0) * u, c + Vector2(0.95, 0) * u, Color("#ff6b6b"), u * 0.14)
		_arrow(ci, c + Vector2(-0.4, 0) * u, c + Vector2(-0.95, 0) * u, Color("#ff6b6b"), u * 0.14)
	elif kind == "col":
		ci.draw_rect(Rect2(c + Vector2(-0.2, -0.9) * u, Vector2(0.4, 1.8) * u), Color.WHITE)
		_arrow(ci, c + Vector2(0, 0.4) * u, c + Vector2(0, 0.95) * u, Color("#ff6b6b"), u * 0.14)
		_arrow(ci, c + Vector2(0, -0.4) * u, c + Vector2(0, -0.95) * u, Color("#ff6b6b"), u * 0.14)
	elif kind == "dot":
		ci.draw_circle(c, u, Color.WHITE)
		ci.draw_circle(c, u * 0.78, Color("#ff3b3b"))
	elif kind == "box":
		_poly(ci, _pts(c, u, [[-0.85, -0.3], [0.0, -0.75], [0.85, -0.3], [0.85, 0.6], [0.0, 1.0], [-0.85, 0.6]]), Color("#c68a4a"), Color("#6b3f1b"))
		ci.draw_line(c + Vector2(0, -0.1) * u, c + Vector2(0, 1.0) * u, Color("#6b3f1b"), 3.0)
	else:
		ci.draw_circle(c, u, Color("#999999"))
