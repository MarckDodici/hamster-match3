extends RefCounted
## Smoke test dell'interfaccia: le schermate si costruiscono senza errori (senza albero di scena attivo).


func run(t: TestHelper) -> void:
	var ctx: GameContext = GameContext.create(MemorySaveBackend.new(), 7)
	t.eq(ctx.profile.lives, 5, "contesto: profilo inizializzato")
	var names := ["main_menu", "level_map", "shop", "inventory", "daily", "story", "customize", "settings", "profile"]
	for n in names:
		var s: Control = load(App.SCREENS[n]).new()
		var fake_app := Node.new()
		s.setup(ctx, fake_app, {})
		t.check(s.get_child_count() > 0, "schermata costruita: " + n)
		s.free()
		fake_app.free()

	var engine: GameEngine = ctx.begin_level(3, [])
	t.check(engine != null, "avvio livello")
	var bv := BoardView.new()
	bv.size = Vector2(900, 900)
	bv.attach(engine, ctx)
	var active: int = 0
	for y in engine.board.rows:
		for x in engine.board.cols:
			if engine.board.is_active(Vector2i(x, y)) and engine.board.get_tile(Vector2i(x, y)) != BoardState.EMPTY:
				active += 1
	t.eq(bv.tile_views.size(), active, "una vista per ogni tessera")
	t.check(bv.cell_at(bv.cell_center(Vector2i(0, 0))) == Vector2i(0, 0) or not engine.board.is_active(Vector2i(0, 0)), "conversione cella/posizione")
	bv.free()

	t.check(not DevTools.check_password(""), "password vuota rifiutata")
	t.check(not DevTools.check_password("password-sbagliata"), "password errata rifiutata")
	t.check(ResourceLoader.exists("res://resources/audio/swap.wav"), "audio presente")
