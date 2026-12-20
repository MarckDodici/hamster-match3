class_name LevelSession
extends RefCounted
## Collega profilo, generatore, RNG, ricompense e salvataggio per una partita.
## start() -> GameEngine pronto; finish() una sola volta a livello concluso.

var profile: PlayerProfile
var def: LevelDef
var engine: GameEngine
var boosters_used: int = 0
var finished: bool = false
var assist_override: float = -1.0 # solo sviluppo
var seed_offset: int = 0          # solo sviluppo

var _gen: LevelGenerator
var _rewards: RewardManager
var _prog: ProgressionManager
var _rng_cfg: Dictionary
var _save: SaveManager
var _mode: int = RngFactory.Mode.ADAPTIVE


func _init(gen: LevelGenerator, rewards: RewardManager, prog: ProgressionManager, rng_cfg: Dictionary, save: SaveManager = null) -> void:
	_gen = gen
	_rewards = rewards
	_prog = prog
	_rng_cfg = rng_cfg
	_save = save


static func from_files(save: SaveManager = null) -> LevelSession:
	return LevelSession.new(LevelGenerator.from_files(), RewardManager.from_files(), ProgressionManager.from_files(),
		ConfigLoader.load_dict("res://resources/configuration/adaptive_rng.json"), save)


## use_items: elenco di booster da piazzare ("bomb", "rocket", "plane", "special"), ognuno consuma un'unita' dell'inventario.
## Il bonus serie (3 vittorie di fila) aggiunge in automatico mosse, razzo e sfera senza toccare l'inventario.
func start(p_profile: PlayerProfile, p_def: LevelDef, mode: int, use_items: Array = []) -> GameEngine:
	profile = p_profile
	def = p_def
	_mode = mode
	finished = false
	boosters_used = 0
	var attempt: int = int(profile.attempts.get(def.id, 0))
	profile.attempts[def.id] = attempt + 1
	var ps: int = SeedStreams.player_seed(profile.player_id + seed_offset, def.id, attempt)
	var assist: float = 0.0
	if mode == RngFactory.Mode.ADAPTIVE:
		assist = AdaptiveRNG.update_assist(profile.assist, profile.stats, def.difficulty, _rng_cfg)
		profile.assist = assist
		if assist_override >= 0.0:
			assist = assist_override
	var extra_moves: int = _rewards.start_level(profile)
	var board: BoardState = _gen.build_board(def)
	var items: Dictionary = {}
	for kind in use_items:
		if _rewards.use_booster(profile, kind):
			items[kind] = int(items.get(kind, 0)) + 1
			boosters_used += 1
	# bonus serie: power-up gratuiti, non consumano l'inventario
	var free_items: Dictionary = _rewards.start_items(profile)
	for kind in free_items:
		items[kind] = int(items.get(kind, 0)) + int(free_items[kind])
	var golden: bool = _rewards.golden_active(profile)
	StartBoosters.place(board, items, SeedStreams.derive(ps, 0xB00), golden)
	var src: TileSource = RngFactory.create(mode, SeedStreams.adaptive_seed(ps), def.colors, assist, _rng_cfg)
	engine = GameEngine.new()
	engine.setup(board, src, def.moves + extra_moves, def.goals, SeedStreams.shuffle_seed(ps), golden, def.area_unlocks)
	if _save != null:
		_save.save_profile(profile)
	return engine


## Registra l'esito. Ritorna {} se il livello e' ancora in corso o gia' registrato.
func finish() -> Dictionary:
	if finished or engine == null or engine.state == GameEngine.State.PLAYING:
		return {}
	finished = true
	var won: bool = engine.state == GameEngine.State.WON
	var total: float = 0.0
	var done: float = 0.0
	for k in engine.goal_totals:
		var initial_goal: float = float(engine.goal_totals[k])
		total += initial_goal
		done += initial_goal - float(engine.goals.get(k, 0))
	var total_moves: int = def.moves
	var result: Dictionary = {
		"won": won,
		"moves_left_ratio": (float(engine.moves_left) / float(maxi(1, total_moves))) if won else 0.0,
		"goal_completion": done / total if total > 0.0 else 1.0,
		"boosters_used": boosters_used}
	var out: Dictionary = _prog.complete(profile, def, result, _rewards)
	if _save != null:
		_save.save_profile(profile)
	return out
