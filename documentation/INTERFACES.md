# Interfacce tra moduli (bozza FASE 0)
- BoardManager: `new(layout, colors)`, `is_active(c)`, `get_tile(c)`, `set_tile(c,t)`, `swap(a,b)`, `clone()`
- MatchDetector: `find_matches(board)->Array[MatchGroup]` (gruppo: celle, forma LINE3/LINE4/LINE5/L/T/SQUARE2x2)
- GravitySystem: `apply(board)->Array[Fall]` (rispetta maschera e corridoi)
- RefillSystem: `refill(board, tile_source)->Array[Spawn]`; `tile_source` e' un `TileSource` (Standard/Intelligent/Adaptive)
- AdaptiveRNG: `next_tile(ctx)->int` ; `ctx` = stato board + profilo prestazioni (mai dati economici)
- ShuffleManager: `ensure_playable(board, shuffle_rng)->ShuffleResult`
- GameEngine: `try_swap(a,b)->Array[Event]`, `use_gadget(type,args)`, `state()`; emette solo eventi
- LevelGenerator: `generate(level_id)->LevelDef` deterministico da config
- LevelValidator / SimulationEngine: `simulate(level, profile, rng_mode, n)->Report`
- PowerUpManager: `resolve(match_group)->PowerUpSpawn`; `activate(cell, board)->Effect`
- SaveManager: `SaveBackend` + migrazioni; PurchaseManager: `PurchaseProvider`
Tipi condivisi in `scripts/engine/types/`.

## FASE 3
- BoardState: `specials[]`, `get_special/set_special`, tile `ANY(-2)` = senza colore (criceto speciale/dorato)
- MatchDetector: `find_matches` include blocchi 2x2; `find_groups` unisce match sovrapposti
- SwapRules: `is_valid`, `is_activation` (usato da engine e shuffle)
- PowerUpManager: `classify`, `spawn_plan`, `effect_cells`, `swap_effect`, `expand_chain`; config `powerups.json`
- Regole: razzo H/V da 4 in linea orizzontale/verticale; priorita' 5 > T/L > 4 > 2x2; combo in `_combo`; dorato se `golden_active`

## FASE 4
- SeedStreams: `level_seed(world,id)`, `player_seed(player,id,attempt)`, `adaptive_seed(ps)`, `shuffle_seed(ps)`, `derive`
- LevelGenerator: `from_files()`, `generate(id)->LevelDef`, `build_board(def)->BoardState`
- DifficultyManager: `tier(id)`, `difficulty(id)`, `is_relief(id)`

## FASE 5 + ostacoli
- ObstacleType, BoardState: `get/set_obstacle`, `is_blocked`, `is_locked`, `is_open`; BoardLayout.apply_obstacles
- TileSource.bind(board, goals); AdaptiveTileSource(seed, colors, assist, cfg); RngFactory.create(mode, ...)
- AdaptiveRNG.update_assist(prev, PerformanceStats, level_difficulty, cfg); PerformanceStats senza dati economici
- GameEngine: goals con chiavi int/String, `action_log`, evento `obstacle`

## FASE 6
- SimulationEngine: `from_files()`, `simulate_level(def, profilo, mode, n)`, `compare_modes(def, profilo, n)`, `play_game`
- LevelValidator: `validate_structure(def)`, `validate(def, {"expert","average"})` -> {ok, issues}
- Batch: `godot --headless -s scripts/simulation/batch_runner.gd -- --games 10000 --levels 20 --mode adaptive`
- Config: resources/configuration/simulation.json (profili bot, soglie, assistenza simulata)

## FASE 7
- PlayerProfile (to/from_dict), RewardManager (`on_win/on_loss/start_level/use_booster/grant_gadget/golden_active`), ProgressionManager.complete
- GadgetManager.use(profile, engine, tipo, args); GameEngine.gadget_clear/gadget_move/gadget_shuffle (senza consumare mosse)
- StartBoosters.place; LevelSession.start/finish (orchestrazione unica per la UI)
- SaveManager + SaveBackend (Memory, Json provvisorio; SQLite da implementare); versione schema 1
- Config: rewards.json, progression.json (game_rules.json ora senza duplicati)

## FASE 8
- EconomyManager: vite (`refresh_lives`, `can_start_level`, `consume_life`), `on_level_end`, `buy_with_coins`, `buy_extra_moves`, `claim_daily`, `claim_season_tier`, `next_offer`, `validate_contents/deliver_contents`
- GameEngine.add_moves(n) (anche per continuare dopo una sconfitta, prima di LevelSession.finish)
- ProductCatalog, PurchaseProvider (Mock, GooglePlay segnaposto), PurchaseManager(catalog, provider, validate, deliver): `purchase`, `restore`, `recover_pending`
- Chiamare `PurchaseManager.recover_pending` all'avvio e salvare il profilo dopo ogni acquisto.

## FASE 9
- GameContext.create(backend), begin_level(id, items, dev_skip), finish_level(); App.go(nome, args); ScreenBase.setup(ctx, app, args)
- BoardView.attach(engine, ctx), play(events) (async), segnali swipe_requested / cell_tapped
- Dev: DevTools.available()/check_password; overrides in ctx.dev (rng_mode, assist, difficolta', offset seed)
