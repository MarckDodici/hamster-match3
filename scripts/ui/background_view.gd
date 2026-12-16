class_name BackgroundView
extends Control
## Sfondo "stanza accogliente": parete a righe, finestra col sole, battiscopa, pavimento in legno
## e pulviscolo luminoso. I colori dell'ambiente (top/bottom) tingono la parete.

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
	if _acc >= 0.066:
		_acc = 0.0
		queue_redraw()


func _quad(x: float, y: float, w: float, h: float, c_top: Color, c_bottom: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]),
		PackedColorArray([c_top, c_top, c_bottom, c_bottom]))


func _window(x: float, y: float, w: float, h: float) -> void:
	var frame: Color = Color("#fff6e6")
	draw_rect(Rect2(x - 16, y - 16, w + 32, h + 32), frame)
	draw_rect(Rect2(x - 16, y + h + 8, w + 32, 18), frame.darkened(0.06)) # davanzale
	_quad(x, y, w, h, Color("#8fd3ff"), Color("#dff4ff"))
	draw_circle(Vector2(x + w * 0.72, y + h * 0.3), w * 0.16, Color(1, 0.96, 0.7, 0.95))
	draw_circle(Vector2(x + w * 0.72, y + h * 0.3), w * 0.24, Color(1, 0.96, 0.7, 0.25))
	draw_circle(Vector2(x + w * 0.25, y + h * 0.62), w * 0.11, Color(1, 1, 1, 0.9))
	draw_circle(Vector2(x + w * 0.34, y + h * 0.66), w * 0.14, Color(1, 1, 1, 0.9))
	draw_rect(Rect2(x + w / 2.0 - 6, y, 12, h), frame)
	draw_rect(Rect2(x, y + h / 2.0 - 6, w, 12), frame)
	# raggio di luce sul pavimento
	var beam := PackedVector2Array([Vector2(x, y + h), Vector2(x + w, y + h), Vector2(x + w + 260.0, size.y * 0.97), Vector2(x - 120.0, size.y * 0.97)])
	draw_colored_polygon(beam, Color(1, 0.97, 0.8, 0.07))


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	var floor_y: float = h * 0.8
	var wall_b: Color = top.lerp(bottom, 0.55)
	# parete con righe verticali
	_quad(0, 0, w, floor_y, top, wall_b)
	var sx: float = 0.0
	while sx < w:
		draw_rect(Rect2(sx, 0, 56, floor_y), Color(1, 1, 1, 0.07))
		sx += 112.0
	# finestra e luce
	_window(w * 0.07, h * 0.09, minf(300.0, w * 0.18), minf(340.0, h * 0.3))
	# battiscopa
	draw_rect(Rect2(0, floor_y - 20, w, 20), Color("#fff6e6"))
	draw_rect(Rect2(0, floor_y - 20, w, 3), Color(1, 1, 1, 0.7))
	draw_rect(Rect2(0, floor_y - 2, w, 3), Color(0, 0, 0, 0.14))
	# pavimento a doghe
	var wood: Color = Color("#d9a066").lerp(bottom, 0.25)
	_quad(0, floor_y, w, h - floor_y, wood.lightened(0.05), wood.darkened(0.12))
	var px: float = 0.0
	var k: int = 0
	while px < w:
		draw_rect(Rect2(px, floor_y, 3, h - floor_y), Color(0, 0, 0, 0.12))
		if k % 2 == 0:
			draw_rect(Rect2(px + 3, floor_y, 150, h - floor_y), Color(1, 1, 1, 0.04))
		px += 150.0
		k += 1
	# pulviscolo luminoso in movimento lento
	for i in 8:
		var ph: float = float(i) * 1.7
		var x: float = w * fposmod(0.1 + 0.12 * float(i) + 0.02 * sin(_t * 0.5 + ph), 1.0)
		var y: float = h * fposmod(0.9 - 0.012 * _t * (0.4 + 0.15 * float(i % 3)) - 0.11 * float(i), 1.0)
		draw_circle(Vector2(x, y), 10.0 + 5.0 * float(i % 4), Color(1, 1, 0.9, 0.16))
