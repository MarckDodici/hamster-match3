class_name ScreenBase
extends Control
## Base delle schermate: sfondo ambiente, barra superiore (monete/vite), helper per widget.

var ctx: GameContext
var app: Node
var args: Dictionary = {}
var content: VBoxContainer
var message: Label
var _coins_label: Label
var _lives_label: Label
var _overlay: Control = null


func setup(p_ctx: GameContext, p_app: Node, p_args: Dictionary = {}) -> void:
	ctx = p_ctx
	app = p_app
	args = p_args
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 22)
	margin.add_child(content)
	if show_top_bar():
		_build_top_bar()
	build()


func show_top_bar() -> bool:
	return true


func build() -> void:
	pass


func _draw() -> void:
	if ctx == null:
		return
	var cols: Array = ctx.environment_colors()
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
		PackedColorArray([cols[0], cols[0], cols[1], cols[1]]))


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	_coins_label = Label.new()
	_lives_label = Label.new()
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_coins_label)
	bar.add_child(spacer)
	bar.add_child(_lives_label)
	content.add_child(bar)
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_refresh_bar)
	add_child(timer)
	_refresh_bar()


func _refresh_bar() -> void:
	var now: float = ctx.now()
	var lives: int = ctx.economy.refresh_lives(ctx.profile, now)
	_coins_label.text = "Monete: %d" % ctx.profile.coins
	var txt: String = "Vite: %d" % lives
	var secs: int = ctx.economy.seconds_to_next_life(ctx.profile, now)
	if secs > 0:
		txt += " (%d:%02d)" % [secs / 60, secs % 60]
	_lives_label.text = txt


func go(screen: String, a: Dictionary = {}) -> void:
	ctx.play("click")
	app.go(screen, a)


func add_title(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 64)
	content.add_child(l)
	return l


func add_label(text: String, font_size: int = 36, center: bool = true, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(parent if parent != null else content).add_child(l)
	return l


func add_button(text: String, cb: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 100)
	b.pressed.connect(cb)
	(parent if parent != null else content).add_child(b)
	return b


func add_back(target: String = "main_menu") -> Button:
	return add_button("Indietro", func() -> void: go(target))


func add_scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 18)
	sc.add_child(box)
	return box


func add_message() -> Label:
	message = add_label("", 32)
	return message


func say(text: String) -> void:
	if message != null:
		message.text = text


## Finestra modale semplice: titolo, testo e bottoni [[etichetta, Callable], ...].
func show_overlay(title: String, text: String, buttons: Array) -> void:
	close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 54)
	box.add_child(t)
	if text != "":
		add_label(text, 34, true, box)
	for b in buttons:
		add_button(b[0], b[1], box)
	add_child(_overlay)


func close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
