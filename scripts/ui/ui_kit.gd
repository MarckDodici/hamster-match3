class_name UiKit
extends RefCounted
## Componenti riutilizzabili: titoli a nastro, badge, pulsanti con icona, righe di stelle.


static func outline(l: Label, size: int, color: Color = Color.WHITE, border: Color = Color("#7a4a1e"), osize: int = 10) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", border)
	l.add_theme_constant_override("outline_size", osize)


static func ribbon(text: String, size: int = 54) -> Array:
	var p := PanelContainer.new()
	var sb: StyleBoxFlat = UiTheme.candy(Color("#ff9f43"), 44, 12)
	sb.content_margin_left = 60
	sb.content_margin_right = 60
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	outline(l, size, Color.WHITE, Color("#8a4a12"), 12)
	p.add_child(l)
	return [p, l]


static func badge(kind: String, text: String) -> Array:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.22, 0.12, 0.05, 0.7)
	sb.set_corner_radius_all(44)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.2)
	sb.content_margin_left = 14
	sb.content_margin_right = 22
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	p.add_theme_stylebox_override("panel", sb)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(IconView.new(kind, 54.0))
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 36)
	l.add_theme_color_override("font_color", Color.WHITE)
	h.add_child(l)
	return [p, l]


static func icon_button(kind: String, text: String, cb: Callable, variation: String = "ButtonBlue", min_size: Vector2 = Vector2(240, 190), dot: bool = false) -> Button:
	var b := Button.new()
	b.theme_type_variation = variation
	b.custom_minimum_size = min_size
	b.pressed.connect(cb)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_bottom = -8
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	var icon := IconView.new(kind, min_size.y * 0.5)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(icon)
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline(l, 30, Color.WHITE, Color("#3b2410"), 6)
	v.add_child(l)
	b.add_child(v)
	b.set_meta("label", l)
	if dot:
		var d := IconView.new("dot", 40.0)
		d.anchor_left = 1.0
		d.anchor_right = 1.0
		d.offset_left = -50.0
		d.offset_right = -10.0
		d.offset_top = 8.0
		d.offset_bottom = 48.0
		b.add_child(d)
	return b


static func set_enabled(b: Button, on: bool) -> void:
	b.disabled = not on
	b.modulate = Color(1, 1, 1, 1.0 if on else 0.55)


static func stars_row(count: int, total: int = 3, px: float = 72.0) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 8)
	for i in total:
		h.add_child(IconView.new("star" if i < count else "star_empty", px))
	return h
