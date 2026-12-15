class_name UiTheme
extends RefCounted
## Tema grafico (palette calda a tema criceti).


static func _box(color: Color, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 16
	sb.content_margin_bottom = 16
	sb.shadow_size = 6
	sb.shadow_color = Color(0, 0, 0, 0.25)
	sb.shadow_offset = Vector2(0, 4)
	return sb


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 38
	t.set_stylebox("normal", "Button", _box(Color("#ff9f43"), 30))
	t.set_stylebox("hover", "Button", _box(Color("#ffb066"), 30))
	t.set_stylebox("pressed", "Button", _box(Color("#e8852a"), 30))
	t.set_stylebox("disabled", "Button", _box(Color("#cfc6b8"), 30))
	t.set_color("font_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color("#8a8070"))
	t.set_font_size("font_size", "Button", 42)
	t.set_color("font_color", "Label", Color("#5a3b1e"))
	var panel := _box(Color("#fff8e8"), 36)
	panel.shadow_size = 12
	t.set_stylebox("panel", "PanelContainer", panel)
	return t
