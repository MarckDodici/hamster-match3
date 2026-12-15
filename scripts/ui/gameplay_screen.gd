extends ScreenBase

var engine: GameEngine
var board_view: BoardView
var _moves_label: Label
var _goal_box: HBoxContainer
var _hint: Label
var _gadget_buttons: Dictionary = {}
var _gadget: String = ""
var _gadget_first := Vector2i(-1, -1)


func show_top_bar() -> bool:
	return false


func build() -> void:
	engine = ctx.begin_level(int(args["level_id"]), args.get("items", []), bool(args.get("dev", false)))
	if engine == null:
		go("level_map")
		return
	var hud := HBoxContainer.new()
	content.add_child(hud)
	add_button("Menu", _pause, hud)
	var title := add_label("Livello %d" % int(args["level_id"]), 44, true, hud)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_moves_label = add_label("", 48, true, hud)
	_goal_box = HBoxContainer.new()
	_goal_box.add_theme_constant_override("separation", 28)
	_goal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(_goal_box)
	board_view = BoardView.new()
	board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board_view.custom_minimum_size = Vector2(0, 800)
	content.add_child(board_view)
	board_view.attach(engine, ctx)
	board_view.swipe_requested.connect(_on_swipe)
	board_view.cell_tapped.connect(_on_cell)
	_hint = add_label("", 32)
	var bar := HBoxContainer.new()
	content.add_child(bar)
	for g in ["hammer", "row_cleaner", "col_cleaner", "shuffle", "move"]:
		var b: Button = add_button("", func() -> void: _on_gadget(g), bar)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 26)
		_gadget_buttons[g] = b
	_refresh()


func _refresh() -> void:
	_moves_label.text = "Mosse: %d" % engine.moves_left
	for ch in _goal_box.get_children():
		ch.queue_free()
	for k in engine.goals:
		var item := HBoxContainer.new()
		if typeof(k) == TYPE_INT:
			var icon := TileView.new()
			icon.custom_minimum_size = Vector2(70, 70)
			icon.set_tile(k, 0)
			item.add_child(icon)
			add_label("%d" % int(engine.goals[k]), 40, true, item)
		else:
			add_label("%s: %d" % [UiText.goal_name(k), int(engine.goals[k])], 34, true, item)
		_goal_box.add_child(item)
	for g in _gadget_buttons:
		var n: int = ctx.gadgets.count(ctx.profile, g)
		_gadget_buttons[g].text = "%s\nx%d" % [UiText.GADGET_NAMES[g], n]
		_gadget_buttons[g].disabled = n <= 0


func _on_swipe(a: Vector2i, b: Vector2i) -> void:
	if board_view.busy or engine.state != GameEngine.State.PLAYING:
		return
	_cancel_gadget()
	var ev: Array = engine.try_swap(a, b)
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
