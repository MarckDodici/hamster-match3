extends ScreenBase

var engine: GameEngine
var board_view: BoardView
var _moves_label: Label
var _goal_box: Container
var _hint: Label
var _gadget_buttons: Dictionary = {}
var _gadget: String = ""
var _gadget_first := Vector2i(-1, -1)


func show_top_bar() -> bool:
	return false


## Il gioco usa tutta la larghezza: niente colonna centrale limitata.
func max_content_width() -> int:
	return 0


## Layout orizzontale: HUD a sinistra, griglia al centro, gadget a destra.
func build() -> void:
	engine = ctx.begin_level(int(args["level_id"]), args.get("items", []), bool(args.get("dev", false)))
	if engine == null:
		go("level_map")
		return
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 24)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(root)

	# --- colonna sinistra: pausa, livello, mosse, obiettivi, suggerimento ---
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(380, 0)
	left.add_theme_constant_override("separation", 16)
	root.add_child(left)
	var hud := PanelContainer.new()
	hud.theme_type_variation = "PanelDark"
	left.add_child(hud)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	hud.add_child(hv)
	var pause: Button = UiKit.icon_button("pause", "", _pause, "ButtonBlue", Vector2(110, 110))
	hv.add_child(pause)
	var lv := add_label("Livello %d" % int(args["level_id"]), 34, true, hv)
	UiKit.outline(lv, 34, Color("#ffe9b8"), Color("#3b2410"), 6)
	_moves_label = add_label("", 58, true, hv)
	UiKit.outline(_moves_label, 58, Color.WHITE, Color("#3b2410"), 10)
	var goals := GridContainer.new()
	goals.columns = 2
	goals.add_theme_constant_override("h_separation", 20)
	goals.add_theme_constant_override("v_separation", 8)
	hv.add_child(goals)
	_goal_box = goals
	_hint = add_label("", 30, true, left)

	# --- centro: griglia ---
	var arc := AspectRatioContainer.new()
	arc.ratio = (float(engine.board.cols) + 0.5) / (float(engine.board.rows) + 0.5)
	arc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(arc)
	board_view = BoardView.new()
	arc.add_child(board_view)
	board_view.attach(engine, ctx)
	board_view.swipe_requested.connect(_on_swipe)
	board_view.cell_tapped.connect(_on_cell)
	board_view.special_tapped.connect(_on_special_tap)

	# --- colonna destra: gadget ---
	var bar := VBoxContainer.new()
	bar.custom_minimum_size = Vector2(190, 0)
	bar.add_theme_constant_override("separation", 12)
	root.add_child(bar)
	var icons := {"hammer": "hammer", "row_cleaner": "row", "col_cleaner": "col", "shuffle": "shuffle", "move": "arrows_h"}
	for g in icons:
		var b: Button = UiKit.icon_button(icons[g], "", func() -> void: _on_gadget(g), "ButtonBlue", Vector2(170, 130))
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
		_gadget_buttons[g] = b
	_refresh()


func _refresh() -> void:
	_moves_label.text = "%d" % engine.moves_left
	for ch in _goal_box.get_children():
		ch.queue_free()
	for k in engine.goals:
		var item := VBoxContainer.new()
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		var icon := TileView.new()
		icon.custom_minimum_size = Vector2(76, 76)
		if typeof(k) == TYPE_INT:
			icon.set_tile(k, 0)
		else:
			icon.set_obstacle(ObstacleType.from_name(k), 1, 0)
		item.add_child(icon)
		var done: bool = int(engine.goals[k]) <= 0
		var l: Label = add_label("OK" if done else "%d" % int(engine.goals[k]), 34, true, item)
		UiKit.outline(l, 34, Color("#8cf59a") if done else Color.WHITE, Color("#3b2410"), 6)
		_goal_box.add_child(item)
	for g in _gadget_buttons:
		var n: int = ctx.gadgets.count(ctx.profile, g)
		_gadget_buttons[g].get_meta("label").text = "x%d" % n
		UiKit.set_enabled(_gadget_buttons[g], n > 0)


func _on_swipe(a: Vector2i, b: Vector2i) -> void:
	if board_view.busy or engine.state != GameEngine.State.PLAYING:
		return
	_cancel_gadget()
	var ev: Array = engine.try_swap(a, b)
	await _after(ev)


## Tap su un power-up: si attiva da solo (consuma una mossa).
func _on_special_tap(c: Vector2i) -> void:
	if board_view.busy or engine.state != GameEngine.State.PLAYING:
		return
	_cancel_gadget()
	var ev: Array = engine.try_activate(c)
	if ev.is_empty():
		return
	await _after(ev)


func _after(ev: Array) -> void:
	await board_view.play(ev)
	_refresh()
	if engine.state == GameEngine.State.WON:
		await _end(true)
	elif engine.state == GameEngine.State.LOST:
		_offer_continue()


func _on_gadget(g: String) -> void:
	if board_view.busy or engine.state != GameEngine.State.PLAYING:
		return
	_cancel_gadget()
	if g == "shuffle":
		var r: Dictionary = ctx.gadgets.use(ctx.profile, engine, g)
		if r["ok"]:
			ctx.persist()
			await _after(r["events"])
		else:
			_hint.text = "Impossibile usare il rimescolamento"
		return
	_gadget = g
	board_view.tap_mode = true
	var texts := {"hammer": "Tocca una tessera da eliminare", "row_cleaner": "Tocca una cella: elimina la sua riga",
		"col_cleaner": "Tocca una cella: elimina la sua colonna", "move": "Tocca la tessera da spostare"}
	_hint.text = texts[g]


func _cancel_gadget() -> void:
	_gadget = ""
	_gadget_first = Vector2i(-1, -1)
	board_view.tap_mode = false
	board_view.clear_selection()
	_hint.text = ""


func _on_cell(c: Vector2i) -> void:
	if _gadget == "":
		return
	var args2: Dictionary = {}
	if _gadget == "hammer":
		args2 = {"cell": c}
	elif _gadget == "row_cleaner":
		args2 = {"row": c.y}
	elif _gadget == "col_cleaner":
		args2 = {"col": c.x}
	else:
		if _gadget_first.x < 0:
			_gadget_first = c
			_hint.text = "Ora tocca la cella adiacente"
			return
		args2 = {"a": _gadget_first, "b": c}
	var r: Dictionary = ctx.gadgets.use(ctx.profile, engine, _gadget, args2)
	if not r["ok"]:
		_hint.text = "Uso non valido, riprova"
		_gadget_first = Vector2i(-1, -1)
		return
	_cancel_gadget()
	ctx.persist()
	await _after(r["events"])


func _offer_continue() -> void:
	var cfg: Dictionary = ctx.economy.extra_moves_cfg()
	show_overlay("Mosse finite", "Continuare con +%d mosse per %d monete?" % [int(cfg["moves"]), int(cfg["price"])], [
		["Continua", _buy_moves],
		["Arrenditi", func() -> void:
			close_overlay()
			_end(false)]])


func _buy_moves() -> void:
	var r: Dictionary = ctx.economy.buy_extra_moves(ctx.profile, engine)
	if not r["ok"]:
		show_overlay("Monete insufficienti", UiText.error(str(r["error"])), [["Arrenditi", func() -> void:
			close_overlay()
			_end(false)]])
		return
	close_overlay()
	ctx.persist()
	ctx.play("coin")
	await _after(r["events"])
	_refresh()


func _pause() -> void:
	if board_view.busy:
		return
	show_overlay("Pausa", "", [["Riprendi", close_overlay], ["Esci dal livello", func() -> void: go("level_map")]])


func _end(won: bool) -> void:
	board_view.busy = true
	ctx.play("win" if won else "lose")
	await get_tree().create_timer(0.6).timeout
	var res: Dictionary = ctx.finish_level()
	if res.is_empty():
		go("level_map")
		return
	go("victory" if won else "defeat", res)
