extends ScreenBase
## Strumenti di sviluppo (password). Caricata solo da App.go se DevTools.available(); esclusa dalle build di rilascio.

var _unlocked: bool = false
var _out: Label
var _level: SpinBox
var _sims: SpinBox
var _assist: SpinBox
var _diff: SpinBox
var _seed: SpinBox
var _mode: OptionButton
var _profile: OptionButton
var _product: OptionButton


func build() -> void:
	add_title("Sviluppo")
	if not _unlocked:
		var pw := LineEdit.new()
		pw.secret = true
		pw.placeholder_text = "Password"
		content.add_child(pw)
		add_message()
		add_button("Entra", func() -> void:
			if DevTools.check_password(pw.text):
				_unlocked = true
				_rebuild()
			else:
				say("Password errata"))
		add_back()
		return
	var box: VBoxContainer = add_scroll()
	_level = _spin(box, "Livello", 1, 100000, 1, 1)
	add_button("Avvia livello (senza vite)", func() -> void: go("gameplay", {"level_id": int(_level.value), "items": [], "dev": true}), box)
	_mode = OptionButton.new()
	for n in ["Standard RNG", "Intelligent RNG", "Adaptive RNG"]:
		_mode.add_item(n)
	_mode.select(int(ctx.dev["rng_mode"]))
	_mode.item_selected.connect(func(i: int) -> void: ctx.dev["rng_mode"] = i)
	box.add_child(_mode)
	_assist = _spin(box, "Assistenza (-1 = automatica)", -1, 0.25, 0.01, float(ctx.dev["assist_override"]))
	_assist.value_changed.connect(func(v: float) -> void: ctx.dev["assist_override"] = v)
	_diff = _spin(box, "Difficolta' (-1 = da curva)", -1, 1, 0.05, float(ctx.dev["difficulty_override"]))
	_diff.value_changed.connect(func(v: float) -> void: ctx.dev["difficulty_override"] = v)
	_seed = _spin(box, "Offset seed giocatore", 0, 1000000, 1, float(ctx.dev["seed_offset"]))
	_seed.value_changed.connect(func(v: float) -> void: ctx.dev["seed_offset"] = int(v))
	add_button("Mostra probabilita' tessere", _show_probabilities, box)
	add_button("Analisi mosse del livello", _analyze_moves, box)
	_sims = _spin(box, "Partite per simulazione (max 200 qui)", 5, 200, 5, 20)
	_profile = OptionButton.new()
	for n in ["novice", "average", "expert"]:
		_profile.add_item(n)
	_profile.select(1)
	box.add_child(_profile)
	add_button("Simula livello", _simulate, box)
	add_button("Confronta le 3 modalita' RNG", _compare, box)
	_product = OptionButton.new()
	for id in ctx.catalog.ids():
		_product.add_item(id)
	box.add_child(_product)
	add_button("Prova acquisto", _test_purchase, box)
	add_button("+1000 monete", func() -> void: _edit(func() -> void: ctx.profile.coins += 1000), box)
	add_button("+2 di ogni gadget e booster", func() -> void: _edit(_give_items), box)
	add_button("Ricarica vite", func() -> void: _edit(func() -> void: ctx.profile.lives = 5), box)
	add_button("Azzera serie vittorie", func() -> void: _edit(func() -> void: ctx.rewards.on_loss(ctx.profile)), box)
	add_button("RESET COMPLETO PARTITA", _ask_reset, box, "ButtonRed")
	_out = add_label("", 26, false, box)
	add_back()


func _rebuild() -> void:
	ctx.dev["debug_unlocked"] = true
	app.go("debug")


func setup(p_ctx: GameContext, p_app: Node, p_args: Dictionary = {}) -> void:
	_unlocked = bool(p_ctx.dev.get("debug_unlocked", false))
	super.setup(p_ctx, p_app, p_args)


## Reset completo: chiede conferma, poi riporta tutto allo stato del primo avvio.
func _ask_reset() -> void:
	show_overlay("Reset completo", "Azzera TUTTO: progressi, monete, stelle, XP, inventario, ricompense, pass, serie di vittorie, impostazioni e dati di gioco. Non si puo' annullare.", [
		["SI, AZZERA TUTTO", func() -> void:
			close_overlay()
			_reset_all()],
		["Annulla", close_overlay]])


func _reset_all() -> void:
	var fresh := PlayerProfile.new()
	fresh.player_id = (randi() % 2147483646) + 1
	ctx.economy.init_profile(fresh)
	ctx.profile = fresh
	# due scritture: la seconda sostituisce anche la copia di sicurezza, cosi' non resta nulla dei vecchi dati
	ctx.save.save_profile(fresh)
	ctx.save.save_profile(fresh)
	ctx.dev = {"rng_mode": RngFactory.Mode.ADAPTIVE, "assist_override": -1.0, "difficulty_override": -1.0, "seed_offset": 0, "debug_unlocked": true}
	ctx.apply_settings()
	app.go("main_menu")


func _spin(parent: Node, label: String, mn: float, mx: float, step: float, val: float) -> SpinBox:
	add_label(label, 28, false, parent)
	var s := SpinBox.new()
	s.min_value = mn
	s.max_value = mx
	s.step = step
	s.value = val
	parent.add_child(s)
	return s


func _edit(f: Callable) -> void:
	f.call()
	ctx.persist()
	_out.text = "Fatto (monete %d, vite %d)" % [ctx.profile.coins, ctx.profile.lives]


func _give_items() -> void:
	for k in ctx.profile.gadgets.keys():
		ctx.profile.gadgets[k] = mini(3, int(ctx.profile.gadgets[k]) + 2)
	for k in ctx.profile.inventory.keys():
		ctx.profile.inventory[k] += 2


func _def() -> LevelDef:
	ctx.gen.difficulty_override = float(ctx.dev["difficulty_override"])
	return ctx.gen.generate(int(_level.value))


func _show_probabilities() -> void:
	var def: LevelDef = _def()
	var board: BoardState = ctx.gen.build_board(def)
	var assist: float = maxf(0.0, float(ctx.dev["assist_override"]))
	var src := AdaptiveTileSource.new(1, def.colors, assist, ConfigLoader.load_dict("res://resources/configuration/adaptive_rng.json"))
	src.bind(board, def.goals.duplicate())
	var cell := Vector2i(board.cols / 2, board.rows / 2)
	var lines: Array = ["Livello %d, cella %s, assistenza %.2f" % [def.id, str(cell), assist]]
	var probs: Array = src.probabilities(cell, true)
	for i in probs.size():
		lines.append("%s: %.1f%%" % [UiText.COLOR_NAMES[i], 100.0 * probs[i]])
	_out.text = "\n".join(lines)


func _analyze_moves() -> void:
	var def: LevelDef = _def()
	var board: BoardState = ctx.gen.build_board(def)
	var moves: Array = ShuffleManager.new().find_valid_moves(board)
	_out.text = "Livello %d: %d mosse valide iniziali, %d mosse totali, difficolta' %.2f (%s), fascia %s, ostacoli %d" % [def.id, moves.size(), def.moves, def.difficulty, def.preset, def.tier, def.obstacles.size()]


func _simulate() -> void:
	var sim: SimulationEngine = SimulationEngine.from_files()
	var r: Dictionary = sim.simulate_level(_def(), _profile.get_item_text(_profile.selected), int(ctx.dev["rng_mode"]), int(_sims.value))
	_out.text = JSON.stringify(r, "  ")
	var f := FileAccess.open("user://debug_report.json", FileAccess.WRITE)
	if f != null:
		f.store_string(_out.text)


func _compare() -> void:
	var sim: SimulationEngine = SimulationEngine.from_files()
	var names := ["Standard", "Intelligent", "Adaptive"]
	var res: Dictionary = sim.compare_modes(_def(), _profile.get_item_text(_profile.selected), int(_sims.value))
	var lines: Array = []
	for m in res:
		lines.append("%s: vittorie %.0f%%, mosse residue %.2f, shuffle %.2f" % [names[m], 100.0 * res[m]["win_rate"], res[m]["avg_moves_left_ratio"], res[m]["avg_shuffles"]])
	_out.text = "\n".join(lines)


func _test_purchase() -> void:
	var id: String = _product.get_item_text(_product.selected)
	_out.text = JSON.stringify(ctx.purchases.purchase(ctx.profile, id, ctx.now()), "  ")
	ctx.persist()
