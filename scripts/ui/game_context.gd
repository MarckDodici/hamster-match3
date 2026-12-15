class_name GameContext
extends RefCounted
## Servizi condivisi dalle schermate (nessuna logica di gioco qui: solo collegamenti).

var save: SaveManager
var profile: PlayerProfile
var gen: LevelGenerator
var rewards: RewardManager
var progression: ProgressionManager
var economy: EconomyManager
var gadgets: GadgetManager
var session: LevelSession
var catalog: ProductCatalog
var purchases: PurchaseManager
var ui_cfg: Dictionary = {}
var story: Dictionary = {}
var audio: Node = null
var dev: Dictionary = {"rng_mode": RngFactory.Mode.ADAPTIVE, "assist_override": -1.0, "difficulty_override": -1.0, "seed_offset": 0}


static func create(backend: SaveBackend, new_player_id: int = -1) -> GameContext:
	var c := GameContext.new()
	c.save = SaveManager.new(backend)
	var pid: int = new_player_id if new_player_id > 0 else (randi() % 2147483646) + 1
	c.profile = c.save.load_profile(pid)
	c.gen = LevelGenerator.from_files()
	c.rewards = RewardManager.from_files()
	c.progression = ProgressionManager.from_files()
	c.economy = EconomyManager.from_files()
	c.gadgets = GadgetManager.new()
	c.economy.init_profile(c.profile)
	c.session = LevelSession.new(c.gen, c.rewards, c.progression, ConfigLoader.load_dict("res://resources/configuration/adaptive_rng.json"), c.save)
	c.catalog = ProductCatalog.from_files()
	var prov: PurchaseProvider = PurchaseManager.create_provider(c.catalog.mode, c.catalog.allow_mock_in_release)
	if prov == null:
		prov = PurchaseProvider.new()
	c.purchases = PurchaseManager.new(c.catalog, prov, c.economy.validate_contents, c.economy.deliver_contents)
	c.purchases.recover_pending(c.profile)
	c.ui_cfg = ConfigLoader.load_dict("res://resources/configuration/ui.json")
	c.story = ConfigLoader.load_dict("res://resources/configuration/story.json")
	c.apply_settings()
	return c


func total_stars() -> int:
	var n: int = 0
	for k in profile.completed:
		n += int(profile.completed[k].get("stars", 0))
	return n


func now() -> float:
	return Time.get_unix_time_from_system()


func today() -> int:
	return int(now() / 86400.0)


func persist() -> void:
	save.save_profile(profile)


func apply_settings() -> void:
	var ch: Dictionary = ui_cfg.get("characters", {})
	var id: String = str(profile.settings.get("character", "hamster_default"))
	if ch.has(id):
		TileView.face_color = Color(str(ch[id]["face"]))
	if audio != null:
		audio.enabled = bool(profile.settings.get("sound", true))
		audio.volume = float(profile.settings.get("volume", 0.8))


func environment_colors() -> Array:
	var envs: Dictionary = ui_cfg.get("environments", {})
	var e: Dictionary = envs.get(str(profile.settings.get("environment", "burrow")), {"top": "#ffe9b8", "bottom": "#ffc27a"})
	return [Color(str(e["top"])), Color(str(e["bottom"]))]


func play(sound: String) -> void:
	if audio != null:
		audio.play(sound)


func haptic(ms: int = 25) -> void:
	if bool(profile.settings.get("vibration", true)):
		Input.vibrate_handheld(ms)


## Avvia un livello. null se mancano le vite (a meno di dev_skip).
func begin_level(level_id: int, items: Array, dev_skip: bool = false) -> GameEngine:
	if not dev_skip and not economy.can_start_level(profile, now()):
		return null
	gen.difficulty_override = float(dev["difficulty_override"])
	session.assist_override = float(dev["assist_override"])
	session.seed_offset = int(dev["seed_offset"])
	return session.start(profile, gen.generate(level_id), int(dev["rng_mode"]), items)


## Registra l'esito (una sola volta) e applica monete/vite. {} se il livello e' ancora in corso.
func finish_level() -> Dictionary:
	var out: Dictionary = session.finish()
	if out.is_empty():
		return {}
	var econ: Dictionary = economy.on_level_end(profile, out, session.def, now())
	persist()
	return {"outcome": out, "econ": econ, "def": session.def}
