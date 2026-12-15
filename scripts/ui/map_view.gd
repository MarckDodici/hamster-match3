class_name MapView
extends Control
## Mappa dei livelli: sentiero tortuoso con nodi (completati con stelle, corrente animato, bloccati).

signal level_pressed(id: int)

const STEP := 200.0

var profile: PlayerProfile
var first_id: int = 1
var last_id: int = 12
var cur: int = 1
var _t: float = 0.0
var _acc: float = 0.0
var _press := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS


func setup(p: PlayerProfile) -> void:
	profile = p
	cur = p.highest_unlocked
	first_id = maxi(1, cur - 30)
	last_id = cur + 8
	custom_minimum_size = Vector2(0, total_height())


func total_height() -> float:
	return float(last_id - first_id + 1) * STEP + 260.0


func node_pos(id: int) -> Vector2:
	var w: float = maxf(size.x, 900.0)
	return Vector2(w * 0.5 + sin(float(id) * 0.85) * w * 0.26, total_height() - 200.0 - float(id - first_id) * STEP)


func _process(delta: float) -> void:
	_t += delta
	_acc += delta
	if _acc >= 0.05:
		_acc = 0.0
		queue_redraw()


func _draw() -> void:
	if profile == null:
		return
	var w: float = maxf(size.x, 900.0)
	for id in range(first_id, last_id + 1):
		var p: Vector2 = node_pos(id)
		var side: float = -1.0 if id % 2 == 0 else 1.0
		var tp := Vector2(w * 0.5 + side * w * 0.43, p.y + 40.0)
		draw_rect(Rect2(tp + Vector2(-9, 0), Vector2(18, 56)), Color("#6b3f1b"))
		draw_circle(tp + Vector2(0, -8), 46.0, Color("#3f9a4a"))
		draw_circle(tp + Vector2(-16, -28), 30.0, Color("#56b863"))
	for id in range(first_id, last_id):
		var a: Vector2 = node_pos(id)
		var b: Vector2 = node_pos(id + 1)
		draw_line(a, b, Color("#a8793a"), 46.0, true)
		draw_line(a, b, Color("#e8c48a"), 34.0, true)
	var font: Font = ThemeDB.fallback_font
	for id in range(first_id, last_id + 1):
		var p2: Vector2 = node_pos(id)
		var done: bool = profile.completed.has(id)
		var open: bool = id <= cur
		var col: Color = Color("#4cc760") if done else (Color("#ff9f43") if id == cur else Color("#a8a090"))
		draw_circle(p2 + Vector2(0, 8), 66.0, Color(0, 0, 0, 0.25))
		draw_circle(p2, 66.0, col.darkened(0.38))
		draw_circle(p2 + Vector2(0, -4), 60.0, col)
		draw_circle(p2 + Vector2(-18, -28), 14.0, Color(1, 1, 1, 0.4))
		if id == cur:
			draw_arc(p2, 80.0 + 6.0 * sin(_t * 4.0), 0.0, TAU, 36, Color(1, 1, 1, 0.85), 6.0, true)
		if open:
			draw_string_outline(font, p2 + Vector2(-60, 18), str(id), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 54, 10, Color("#3b2410"))
			draw_string(font, p2 + Vector2(-60, 18), str(id), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 54, Color.WHITE)
		else:
			IconView.draw_icon(self, "lock", p2, 70.0)
		if done:
			var st: int = int(profile.completed[id].get("stars", 0))
			for i in 3:
				IconView.draw_icon(self, "star" if i < st else "star_empty", p2 + Vector2(float(i - 1) * 46.0, 92.0), 44.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press = event.position
		elif event.position.distance_to(_press) < 24.0:
			for id in range(first_id, last_id + 1):
				if event.position.distance_to(node_pos(id)) < 74.0:
					if id <= cur:
						level_pressed.emit(id)
					return
