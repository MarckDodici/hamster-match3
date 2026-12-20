class_name RewardManager
extends RefCounted
## Serie di vittorie consecutive, Criceto Dorato, drop di gadget. Nessun accesso a grafica o a economia.
##
## Regole (sempre derivate da profile.win_streak, nessun inventario):
##  - da 3 vittorie consecutive: BONUS SERIE attivo (+3 mosse, un razzo e una sfera piazzati all'inizio di OGNI partita);
##  - da 10 vittorie consecutive: la sfera diventa DORATA (cambio di stato della sfera, non un power-up a parte);
##  - alla PRIMA sconfitta tutto si perde e la serie riparte da zero. Da 4 a 9 vittorie nessun premio nuovo.

var _cfg: Dictionary


func _init(cfg: Dictionary) -> void:
	_cfg = cfg


static func from_files() -> RewardManager:
	return RewardManager.new(ConfigLoader.load_dict("res://resources/configuration/rewards.json"))


func config() -> Dictionary:
	return _cfg


func boost_wins() -> int:
	return int(_cfg["streak"]["wins_required"])


func golden_wins() -> int:
	return int(_cfg["golden"]["consecutive_wins_required"])


func boost_active(profile: PlayerProfile) -> bool:
	return profile.win_streak >= boost_wins()


func golden_active(profile: PlayerProfile) -> bool:
	return profile.win_streak >= golden_wins()


## Prossimo traguardo della serie: {"target", "have", "name"}; target 0 = tutti raggiunti.
func next_milestone(profile: PlayerProfile) -> Dictionary:
	if profile.win_streak < boost_wins():
		return {"target": boost_wins(), "have": profile.win_streak, "name": "Bonus serie"}
	if profile.win_streak < golden_wins():
		return {"target": golden_wins(), "have": profile.win_streak, "name": "Criceto Dorato"}
	return {"target": 0, "have": profile.win_streak, "name": ""}


func on_win(profile: PlayerProfile, level_id: int, difficulty: float, level_seed: int, first_time: bool) -> Dictionary:
	var out: Dictionary = {"streak_bonus": false, "boost_unlocked": false, "golden_unlocked": false, "gadget": "", "streak": 0}
	profile.wins_total += 1
	profile.win_streak += 1
	profile.wins_since_loss += 1
	out["streak"] = profile.win_streak
	out["boost_unlocked"] = profile.win_streak == boost_wins()
	out["streak_bonus"] = out["boost_unlocked"]
	out["golden_unlocked"] = profile.win_streak == golden_wins()
	var gc: Dictionary = _cfg["gadgets"]
	if first_time and difficulty >= float(gc["hard_level_difficulty"]):
		if SeedStreams.derive(level_seed, 0x6AD) % int(gc["drop_one_in"]) == 0:
			var types: Array = gc["types"]
			var t: String = types[SeedStreams.derive(level_seed, 0x7E) % types.size()]
			if grant_gadget(profile, t, 1) > 0:
				out["gadget"] = t
	return out


## Alla prima sconfitta si perde tutto: serie, bonus serie e sfera dorata.
func on_loss(profile: PlayerProfile) -> Dictionary:
	var was_boost: bool = boost_active(profile)
	var was_golden: bool = golden_active(profile)
	var before: int = profile.win_streak
	var out: Dictionary = {"streak_lost": before > 0, "streak_before": before, "boost_lost": was_boost, "golden_lost": was_golden,
		"items_removed": start_items(profile), "bonus_moves_removed": boost_moves(profile)}
	profile.win_streak = 0
	profile.wins_since_loss = 0
	profile.golden_lost = false
	profile.bonus_moves = 0
	for k in profile.streak_items.keys():
		profile.streak_items[k] = 0
	return out


## Mosse bonus del bonus serie (valgono a ogni partita finche' la serie e' viva; non si consumano).
func boost_moves(profile: PlayerProfile) -> int:
	return int(_cfg["streak"]["bonus_moves"]) if boost_active(profile) else 0


func start_level(profile: PlayerProfile) -> int:
	return boost_moves(profile)


## Power-up del bonus serie piazzati in automatico all'inizio della partita (non toccano l'inventario).
func start_items(profile: PlayerProfile) -> Dictionary:
	if not boost_active(profile):
		return {}
	return _cfg["streak"]["items"].duplicate()


## Consuma un booster scelto prima della partita (prima quelli della serie rimasti nei vecchi salvataggi, poi l'inventario).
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
