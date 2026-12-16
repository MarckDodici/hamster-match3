class_name ScreenBase
extends Control
## Base delle schermate: sfondo animato, barra superiore (monete, stelle, vite), helper per widget.

var ctx: GameContext
var app: Node
var args: Dictionary = {}
var content: VBoxContainer
var message: Label
var _coins_label: Label
var _stars_label: Label
var _lives_label: Label
var _overlay: Control = null


func setup(p_ctx: GameContext, p_app: Node, p_args: Dictionary = {}) -> void:
	ctx = p_ctx
	app = p_app
	args = p_args
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := BackgroundView.new()
	add_child(bg)
	bg.setup(ctx.environment_colors(), animated_background())
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	# schermo orizzontale: il contenuto resta in una colonna centrale di larghezza limitata
	var fit_width := func() -> void:
		var cap: int = max_content_width()
		var extra: int = 0
		if cap > 0:
			extra = maxi(0, floori((size.x - float(cap)) / 2.0) - 32)
		margin.add_theme_constant_override("margin_left", 32 + extra)
		margin.add_theme_constant_override("margin_right", 32 + extra)
	resized.connect(fit_width)
	fit_width.call()
	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 22)
	margin.add_child(content)
	if show_top_bar():
		_build_top_bar()
	build()
	if is_inside_tree():
		modulate.a = 0.0
		create_tween().tween_property(self, "modulate:a", 1.0, 0.22)


func show_top_bar() -> bool:
	return true


func animated_background() -> bool:
	return true


## Larghezza massima (px) della colonna di contenuto; 0 = tutta la larghezza.
func max_content_width() -> int:
	return 1100


func build() -> void:
	pass


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 14)
	var coins: Array = UiKit.badge("coin", "0")
	var stars: Array = UiKit.badge("star", "0")
	var lives: Array = UiKit.badge("heart", "0")
	_coins_label = coins[1]
	_stars_label = stars[1]
	_lives_label = lives[1]
	bar.add_child(coins[0])
	var plus := Button.new()
	plus.theme_type_variation = "ButtonGreen"
	plus.text = "+"
	plus.custom_minimum_size = Vector2(80, 80)
	plus.pressed.connect(func() -> void: go("shop"))
	bar.add_child(plus)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(spacer)
	bar.add_child(stars[0])
	bar.add_child(lives[0])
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
	_coins_label.text = str(ctx.profile.coins)
	_stars_label.text = str(ctx.total_stars())
	var txt: String = "%d" % lives
	var secs: int = ctx.economy.seconds_to_next_life(ctx.profile, now)
	if secs > 0:
		txt += "  %d:%02d" % [secs / 60, secs % 60]
	_lives_label.text = txt


func go(screen: String, a: Dictionary = {}) -> void:
	ctx.play("click")
	app.go(screen, a)


func add_title(text: String) -> Label:
	var r: Array = UiKit.ribbon(text)
	var center := CenterContainer.new()
	center.add_child(r[0])
	content.add_child(center)
	return r[1]


func add_label(text: String, font_size: int = 36, center: bool = true, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	if center:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(parent if parent != null else content).add_child(l)
	return l


func add_button(text: String, cb: Callable, parent: Node = null, style: String = "") -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 100)
	if style != "":
		b.theme_type_variation = style
	b.pressed.connect(cb)
	(parent if parent != null else content).add_child(b)
	return b


func add_back(target: String = "main_menu") -> Button:
	return add_button("Indietro", func() -> void: go(target), null, "ButtonBlue")


func add_scroll() -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.add_child(sc)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 20)
	sc.add_child(box)
	return box


## Pannello con titolo opzionale; ritorna il contenitore interno.
func add_card(parent: Node = null, title: String = "", dark: bool = false) -> VBoxContainer:
	var p := PanelContainer.new()
	if dark:
		p.theme_type_variation = "PanelDark"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(parent if parent != null else content).add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	if title != "":
		var l := add_label(title, 44, true, v)
		UiKit.outline(l, 44, Color.WHITE if dark else Color("#8a4a12"), Color("#3b2410") if dark else Color("#ffe9b8"), 0 if not dark else 6)
	return v


## Riga: icona + testo (+ testo a destra).
func add_row(parent: Node, kind: String, text: String, right: String = "") -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.add_child(IconView.new(kind, 60.0))
	var l := add_label(text, 36, false, h)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if right != "":
		add_label(right, 36, false, h)
	parent.add_child(h)
	return h


func add_message() -> Label:
	message = add_label("", 32)
	return message


func say(text: String) -> void:
	if message != null:
		message.text = text


## Finestra modale: titolo, testo e bottoni [[etichetta, Callable], ...]. Ritorna il contenitore per aggiungere altro.
func show_overlay(title: String, text: String, buttons: Array) -> VBoxContainer:
	close_overlay()
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(900, 0)
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	var t := Label.new()
	t.text = title
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.outline(t, 56, Color.WHITE, Color("#8a4a12"), 12)
	box.add_child(t)
	if text != "":
		add_label(text, 34, true, box)
	for b in buttons:
		add_button(b[0], b[1], box)
	add_child(_overlay)
	if is_inside_tree():
		panel.pivot_offset = Vector2(450, 200)
		panel.scale = Vector2(0.8, 0.8)
		create_tween().tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return box


func close_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
