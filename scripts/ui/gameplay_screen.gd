extends ScreenBase
## Partita (layout orizzontale: HUD a sinistra, griglia al centro, gadget a destra).
## Gadget: conferma (funzione + costo) -> scelta del bersaglio (annullabile senza costi) -> uso.

const GADGET_DESCS := {
	"hammer": "Elimina una tessera a tua scelta.",
	"row_cleaner": "Elimina un'intera riga a tua scelta.",
	"col_cleaner": "Elimina un'intera colonna a tua scelta.",
	"shuffle": "Rimescola subito tutte le tessere del tabellone.",
	"move": "Scambia due tessere adiacenti senza usare mosse."}

var engine: GameEngine
var board_view: BoardView
var _moves_label: Label
var _goal_box: Container
var _hint: Label
var _cancel_btn: Button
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
		go("main_menu")
		return
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 24)
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(root)

	# --- colonna sinistra: pausa, livello, mosse, obiettivi, suggerimento, annulla gadget ---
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
	var dcol: Color = DifficultyPreset.color(ctx.gen.config(), ctx.session.def.preset)
	var dn := add_label(DifficultyPreset.display_name(ctx.session.def.preset), 26, true, hv)
	UiKit.outline(dn, 26, dcol, Color("#3b2410"), 6)
	_moves_label = add_label("", 58, true, hv)
	UiKit.outline(_moves_label, 58, Color.WHITE, Color("#3b2410"), 10)
	var goals := GridContainer.new()
	goals.columns = 2
	goals.add_theme_constant_override("h_separation", 20)
	goals.add_theme_constant_override("v_separation", 8)
	hv.add_child(goals)
	_goal_box = goals
	_hint = add_label("", 30, true, left)
	_cancel_btn = add_button("ANNULLA", _cancel_gadget, left, "ButtonRed")
	_cancel_btn.visible = false

	# --- centro: griglia ---
	var arc := AspectRatioContainer.new()
	arc.ratio = (float(engine.board.cols) + 0.5) / (float(engine.board.rows) + 0.5)
	arc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(arc)
	board_view = BoardView.new()
	arc.add_child(board_view)
	board_view.gate_cells = ctx.session.def.special.get("gate_cells", [])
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
		var b: Button = UiKit.icon_button(icons[g], "", func() -> void: _ask_gadget(g), "ButtonBlue", Vector2(170, 130))
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bar.add_child(b)
		_gadget_buttons[g] = b
	_refresh()


## Se c'e' un'area bloccata spiega come si apre (finche' non si sta usando un gadget).
func _update_area_hint() -> void:
	if _gadget != "":
		return
	_hint.text = ""
	var locked: bool = false
	for y in engine.board.rows:
		for x in engine.board.cols:
			if engine.board.is_region_locked(Vector2i(x, y)):
				locked = true
	if not locked:
		return
	var trig: Dictionary = {}
	for area in ctx.session.def.area_unlocks:
		trig = area.get("trigger", {})
		break
	if str(trig.get("type", "")) == "obstacle_goal":
		var kind: String = str(trig.get("kind", "crate"))
		_hint.text = "Area bloccata: elimina %s (%d rimaste) per aprirla" % [UiText.OBSTACLE_NAMES.get(kind, kind).to_lower(), int(engine.goals.get(kind, 0))]
	else:
		_hint.text = "Area bloccata: completa l'obiettivo per aprirla"


func _prices() -> Dictionary:
	return ctx.rewards.config()["gadgets"]["prices"]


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
	_update_area_hint()
	for g in _gadget_buttons:
		var n: int = ctx.gadgets.count(ctx.profile, g)
		# posseduto: "x2"; altrimenti il prezzo in monete
		_gadget_buttons[g].get_meta("label").text = ("x%d" % n) if n > 0 else "%d" % int(_prices().get(g, 0))
		UiKit.set_enabled(_gadget_buttons[g], true)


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


## 1) conferma: funzione e costo. Nulla viene speso finche' il gadget non e' realmente usato.
func _ask_gadget(g: String) -> void:
	if board_view.busy or engine.state != GameEngine.State.PLAYING:
		return
	_cancel_gadget()
	var n: int = ctx.gadgets.count(ctx.profile, g)
	var price: int = int(_prices().get(g, 0))
	var cost_line: String
	var can: bool = true
	if n > 0:
		cost_line = "Lo possiedi (x%d): questo uso e' gratuito." % n
	else:
		cost_line = "Costo: %d monete (ne hai %d)." % [price, ctx.profile.coins]
		can = ctx.profile.coins >= price
	var buttons: Array = []
	if can:
		buttons.append(["CONFERMA", func() -> void: _confirm_gadget(g)])
	else:
		buttons.append(["Monete insufficienti", func() -> void: pass])
	buttons.append(["Annulla", close_overlay])
	var box: VBoxContainer = show_overlay(UiText.GADGET_NAMES[g], "%s\n%s" % [GADGET_DESCS[g], cost_line], buttons)
	if not can:
		UiKit.set_enabled(box.get_child(box.get_child_count() - 2) as Button, false)


## 2) dopo la conferma: scelta del bersaglio (annullabile), oppure uso immediato per il rimescolamento.
func _confirm_gadget(g: String) -> void:
	close_overlay()
	if g == "shuffle":
		await _use_gadget(g, {})
		return
	_gadget = g
	_gadget_first = Vector2i(-1, -1)
	board_view.tap_mode = true
	_cancel_btn.visible = true
	var texts := {"hammer": "Tocca la tessera da eliminare", "row_cleaner": "Tocca una cella: elimina la sua riga",
		"col_cleaner": "Tocca una cella: elimina la sua colonna", "move": "Tocca la tessera da spostare"}
	_hint.text = texts[g]


## Annulla in qualsiasi momento: stato identico a prima, nessun gadget o moneta consumati.
func _cancel_gadget() -> void:
	_gadget = ""
	_gadget_first = Vector2i(-1, -1)
	board_view.tap_mode = false
	board_view.clear_selection()
	_cancel_btn.visible = false
	_update_area_hint()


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
	var g: String = _gadget
	await _use_gadget(g, args2)


## 3) uso reale: prima il gadget posseduto, altrimenti si pagano le monete; se il bersaglio non e' valido non cambia nulla.
func _use_gadget(g: String, args2: Dictionary) -> void:
	var r: Dictionary = ctx.gadgets.use_or_buy(ctx.profile, engine, g, args2, _prices())
	if not r["ok"]:
		if r["reason"] == "not_enough_coins":
			_cancel_gadget()
			_hint.text = "Monete insufficienti"
		else:
			_hint.text = "Bersaglio non valido: riprova o annulla"
			_gadget_first = Vector2i(-1, -1)
		return
	_cancel_gadget()
	ctx.persist()
	ctx.play("coin" if int(r["cost"]) > 0 else "click")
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
	show_overlay("Pausa", "", [["Riprendi", close_overlay], ["Esci dal livello", func() -> void: go("main_menu")]])


func _end(won: bool) -> void:
	board_view.busy = true
	ctx.play("win" if won else "lose")
	await get_tree().create_timer(0.6).timeout
	var res: Dictionary = ctx.finish_level()
	if res.is_empty():
		go("main_menu")
		return
	go("victory" if won else "defeat", res)
