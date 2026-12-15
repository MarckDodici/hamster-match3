class_name RewardManager
extends RefCounted
## Serie di vittorie, Criceto Dorato, drop di gadget. Nessun accesso a grafica o a economia.
## Regole: bonus serie ai multipli di `repeat_every` dopo `wins_required` vittorie consecutive; alla sconfitta
## serie, mosse bonus e power-up bonus inutilizzati vengono azzerati (inventario permanente intatto).
## Dorato: idoneo dopo `total_wins_required` vittorie; dopo una sconfitta si perde e torna dopo `regain_wins_after_loss` vittorie.

var _cfg: Dictionary


func _init(cfg: Dictionary) -> void:
	_cfg = cfg


static func from_files() -> RewardManager:
	return RewardManager.new(ConfigLoader.load_dict("res://resources/configuration/rewards.json"))


func config() -> Dictionary:
	return _cfg


func golden_active(profile: PlayerProfile) -> bool:
	return profile.wins_total >= int(_cfg["golden"]["total_wins_required"]) and not profile.golden_lost


func on_win(profile: PlayerProfile, level_id: int, difficulty: float, level_seed: int, first_time: bool) -> Dictionary:
	var out: Dictionary = {"streak_bonus": false, "gadget": "", "golden_unlocked": false}
	var golden_before: bool = golden_active(profile)
	profile.wins_total += 1
	profile.win_streak += 1
	profile.wins_since_loss += 1
	if profile.golden_lost and profile.wins_since_loss >= int(_cfg["golden"]["regain_wins_after_loss"]):
		profile.golden_lost = false
	out["golden_unlocked"] = not golden_before and golden_active(profile)
	var sc: Dictionary = _cfg["streak"]
	var over: int = profile.win_streak - int(sc["wins_required"])
	if over >= 0 and over % int(sc["repeat_every"]) == 0:
		profile.bonus_moves += int(sc["bonus_moves"])
		for k in sc["items"]:
			profile.streak_items[k] = int(profile.streak_items.get(k, 0)) + int(sc["items"][k])
		out["streak_bonus"] = true
	var gc: Dictionary = _cfg["gadgets"]
	if first_time and difficulty >= float(gc["hard_level_difficulty"]):
		if SeedStreams.derive(level_seed, 0x6AD) % int(gc["drop_one_in"]) == 0:
			var types: Array = gc["types"]
			var t: String = types[SeedStreams.derive(level_seed, 0x7E) % types.size()]
			if grant_gadget(profile, t, 1) > 0:
				out["gadget"] = t
	return out


func on_loss(profile: PlayerProfile) -> Dictionary:
	var out: Dictionary = {"streak_lost": profile.win_streak > 0, "items_removed": profile.streak_items.duplicate(),
		"bonus_moves_removed": profile.bonus_moves, "golden_lost": false}
	profile.win_streak = 0
	profile.wins_since_loss = 0
	for k in profile.streak_items.keys():
		profile.streak_items[k] = 0
	profile.bonus_moves = 0
	if profile.wins_total >= int(_cfg["golden"]["total_wins_required"]):
		out["golden_lost"] = not profile.golden_lost
		profile.golden_lost = true
	return out


## Mosse bonus da applicare all'inizio del prossimo livello (consumate una sola volta).
func start_level(profile: PlayerProfile) -> int:
	var n: int = profile.bonus_moves
	profile.bonus_moves = 0
	return n


## Consuma un booster (prima quelli della serie, poi l'inventario permanente).
func use_booster(profile: PlayerProfile, kind: String) -> bool:
	if not profile.streak_items.has(kind):
		return false
	if profile.streak_items[kind] > 0:
		profile.streak_items[kind] -= 1
		return true
	if profile.inventory[kind] > 0:
		profile.inventory[kind] -= 1
		return true
	return false


## Aggiunge gadget fino al limite di inventario; ritorna quanti ne ha aggiunti.
func grant_gadget(profile: PlayerProfile, type: String, n: int = 1) -> int:
	if not profile.gadgets.has(type):
		return 0
	var cap: int = int(_cfg["gadgets"]["inventory_cap_per_type"])
	var added: int = maxi(0, mini(n, cap - int(profile.gadgets[type])))
	profile.gadgets[type] += added
	return added
