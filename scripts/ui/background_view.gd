class_name BackgroundView
extends Control
## Sfondo con gradiente, sole, bolle in movimento lento e colline in primo piano.

var top: Color = Color("#ffe9b8")
var bottom: Color = Color("#ffc27a")
var animated: bool = true
var _t: float = 0.0
var _acc: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func setup(colors: Array, p_animated: bool) -> void:
	top = colors[0]
	bottom = colors[1]
	animated = p_animated
	queue_redraw()


func _process(delta: float) -> void:
	if not animated:
		return
	_t += delta
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _hills(w: float, h: float, base: float, amp: float, freq: float, phase: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		var x: float = w * float(i) / 24.0
		pts.append(Vector2(x, h * base + sin(x * freq + phase) * amp))
	pts.append(Vector2(w, h))
	pts.append(Vector2(0, h))
	draw_colored_polygon(pts, col)


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, h), Vector2(0, h)]), PackedColorArray([top, top, bottom, bottom]))
	for i in 6:
		draw_circle(Vector2(w * 0.84, h * 0.1), 170.0 - float(i) * 24.0, Color(1, 0.97, 0.75, 0.08 + 0.04 * float(i)))
	for i in 10:
		var ph: float = float(i) * 1.7
		var x: float = w * fposmod(0.08 + 0.1 * float(i) + 0.02 * sin(_t * 0.5 + ph), 1.0)
		var y: float = h * fposmod(0.95 - 0.012 * _t * (0.4 + 0.15 * float(i % 3)) - 0.1 * float(i), 1.0)
		draw_circle(Vector2(x, y), 16.0 + 7.0 * float(i % 4), Color(1, 1, 1, 0.14))
	_hills(w, h, 0.9, 22.0, 0.006, 0.5, bottom.darkened(0.1))
	_hills(w, h, 0.95, 16.0, 0.009, 2.0, bottom.darkened(0.22))
