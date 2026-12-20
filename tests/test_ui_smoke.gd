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
	var b: BoardState = engine.board
	var right: float = bv.size.x - bv.origin.x - float(b.cols) * bv.cell_px
	var bottom: float = bv.size.y - bv.origin.y - float(b.rows) * bv.cell_px
	t.check(absf(bv.origin.x - right) <= 1.0 and absf(bv.origin.y - bottom) <= 1.0, "griglia centrata nella vista")
	bv.size = Vector2(600, 1200)
	bv.sync()
	right = bv.size.x - bv.origin.x - float(b.cols) * bv.cell_px
	bottom = bv.size.y - bv.origin.y - float(b.rows) * bv.cell_px
	t.check(absf(bv.origin.x - right) <= 1.0 and absf(bv.origin.y - bottom) <= 1.0, "griglia centrata anche in vista stretta")
	bv.free()
	t.eq(ctx.progression.stars_for(0.0), 1, "1 stella per la vittoria")
	t.eq(ctx.progression.stars_for(0.3), 1, "una sola stella")
	t.eq(ctx.progression.stars_for(0.6), 1, "una sola stella (sempre)")
	var map := MapView.new()
	map.setup(ctx.profile)
	t.check(map.node_pos(1).y > map.node_pos(2).y, "mappa: livelli crescenti verso l'alto")
	map.free()

	t.check(not DevTools.check_password(""), "password vuota rifiutata")
	t.check(not DevTools.check_password("password-sbagliata"), "password errata rifiutata")
	t.check(ResourceLoader.exists("res://resources/audio/swap.wav"), "audio presente")
