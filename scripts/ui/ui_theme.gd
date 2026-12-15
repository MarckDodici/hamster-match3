class_name UiTheme
extends RefCounted
## Tema grafico: pulsanti "caramella" con bordo 3D, pannelli, font di sistema in grassetto.


static func candy(color: Color, radius: int = 34, lip: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.border_width_bottom = lip
	sb.border_color = color.darkened(0.4)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	sb.shadow_size = 8
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_offset = Vector2(0, 6)
	return sb


static func _pressed(color: Color, radius: int) -> StyleBoxFlat:
	var sb: StyleBoxFlat = candy(color.darkened(0.08), radius, 3)
	sb.content_margin_top = 21
	sb.shadow_size = 3
	return sb


static func _button(t: Theme, type: String, color: Color) -> void:
	t.set_stylebox("normal", type, candy(color))
	t.set_stylebox("hover", type, candy(color.lightened(0.12)))
	t.set_stylebox("pressed", type, _pressed(color, 34))
	t.set_stylebox("disabled", type, candy(Color("#b8ae9e")))
	t.set_stylebox("focus", type, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(c, type, Color.WHITE)
	t.set_color("font_disabled_color", type, Color("#efe8da"))
	t.set_color("font_outline_color", type, color.darkened(0.55))
	t.set_constant("outline_size", type, 7)
	t.set_font_size("font_size", type, 42)


static func build() -> Theme:
	var t := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Roboto", "sans-serif"])
	f.font_weight = 700
	t.default_font = f
	t.default_font_size = 38
	_button(t, "Button", Color("#ff9f43"))
	var variations := {"ButtonGreen": "#4cc760", "ButtonBlue": "#4d96ff", "ButtonRed": "#ff5c5c", "ButtonGold": "#f2b01e", "ButtonGhost": "#a8957c"}
	for v in variations:
		t.set_type_variation(v, "Button")
		_button(t, v, Color(variations[v]))
	t.set_color("font_color", "Label", Color("#5a3b1e"))
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("#fff7e6")
	panel.set_corner_radius_all(36)
	panel.set_border_width_all(6)
	panel.border_color = Color("#e6c48f")
	panel.content_margin_left = 28
	panel.content_margin_right = 28
	panel.content_margin_top = 22
	panel.content_margin_bottom = 22
	panel.shadow_size = 14
	panel.shadow_color = Color(0, 0, 0, 0.3)
	panel.shadow_offset = Vector2(0, 8)
	t.set_stylebox("panel", "PanelContainer", panel)
	var dark := panel.duplicate() as StyleBoxFlat
	dark.bg_color = Color(0.2, 0.11, 0.05, 0.72)
	dark.border_color = Color(1, 1, 1, 0.16)
	dark.set_border_width_all(3)
	dark.set_corner_radius_all(30)
	t.set_type_variation("PanelDark", "PanelContainer")
	t.set_stylebox("panel", "PanelDark", dark)
	t.set_color("font_color", "CheckButton", Color("#5a3b1e"))
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.25)
	bg.set_corner_radius_all(16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#4cc760")
	fill.set_corner_radius_all(16)
	t.set_stylebox("background", "ProgressBar", bg)
	t.set_stylebox("fill", "ProgressBar", fill)
	return t
