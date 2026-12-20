class_name EconomyManager
extends RefCounted
## Economia free-to-play: monete, vite, ricompense giornaliere, pass stagionale, eventi, offerte facoltative.
## Regole: nessuna dipendenza da spesa/acquisti per difficolta' o esito; tutti i livelli giocabili senza acquisti.
## Le consegne (deliver_contents) sono usate anche dal PurchaseManager tramite Callable.
## Monete alla vittoria e XP del livello giocatore dipendono dalla difficolta' del livello (preset).

var _cfg: Dictionary
var _rewards: RewardManager
var _lvl: Dictionary
var _gen_cfg: Dictionary


func _init(cfg: Dictionary, rewards: RewardManager, lvl_cfg: Dictionary = {}, gen_cfg: Dictionary = {}) -> void:
	_cfg = cfg
	_rewards = rewards
	_lvl = lvl_cfg if not lvl_cfg.is_empty() else ConfigLoader.load_dict("res://resources/configuration/player_level.json")
	_gen_cfg = gen_cfg if not gen_cfg.is_empty() else ConfigLoader.load_dict("res://resources/configuration/level_gen.json")


static func from_files() -> EconomyManager:
	return EconomyManager.new(ConfigLoader.load_dict("res://resources/configuration/economy.json"), RewardManager.from_files())


func coin_shop() -> Dictionary:
	return _cfg["coin_shop"]


func season_cfg() -> Dictionary:
	return _cfg["season"]


func daily_table() -> Array:
	return _cfg["daily"]


func extra_moves_cfg() -> Dictionary:
	return _cfg["extra_moves"]


func init_profile(p: PlayerProfile) -> void:
	if p.lives < 0:
		p.lives = int(_cfg["lives"]["max"])
		p.coins = int(_cfg["starting_coins"])


# ---- livello giocatore (barra XP) ----
## XP necessaria per passare dal livello `level` al successivo.
func xp_needed(level: int) -> int:
	return int(_lvl["base"]) + int(_lvl["step"]) * (level - 1)


## {"level", "xp" (nel livello), "needed" (per il prossimo)}
func xp_info(p: PlayerProfile) -> Dictionary:
	var level: int = 1
	var xp: int = p.xp
	while xp >= xp_needed(level):
		xp -= xp_needed(level)
		level += 1
	return {"level": level, "xp": xp, "needed": xp_needed(level)}


# ---- vite ----
func refresh_lives(p: PlayerProfile, now: float) -> int:
	var mx: int = int(_cfg["lives"]["max"])
	var regen: float = float(_cfg["lives"]["regen_seconds"])
	if p.lives >= mx:
		p.lives = mx
		p.lives_ts = now
		return p.lives
	if now < p.lives_ts:
		return p.lives # orologio indietro: nessun guadagno
	var gained: int = int(floor((now - p.lives_ts) / regen))
	if gained > 0:
		p.lives = mini(mx, p.lives + gained)
		p.lives_ts += float(gained) * regen
		if p.lives >= mx:
			p.lives_ts = now
	return p.lives


func seconds_to_next_life(p: PlayerProfile, now: float) -> int:
	if refresh_lives(p, now) >= int(_cfg["lives"]["max"]):
		return 0
	return maxi(0, ceili(float(_cfg["lives"]["regen_seconds"]) - (now - p.lives_ts)))


func can_start_level(p: PlayerProfile, now: float) -> bool:
	return refresh_lives(p, now) > 0


func consume_life(p: PlayerProfile, now: float) -> void:
	if refresh_lives(p, now) >= int(_cfg["lives"]["max"]):
		p.lives_ts = now
	p.lives = maxi(0, p.lives - 1)


# ---- monete ----
func spend_coins(p: PlayerProfile, amount: int) -> bool:
	if amount < 0 or p.coins < amount:
		return false
	p.coins -= amount
	return true


func coin_multiplier(now: float) -> float:
	var m: float = 1.0
	for ev in _cfg.get("events", []):
		if ev["type"] == "coin_multiplier" and now >= float(ev["start"]) and now <= float(ev["end"]):
			m = maxf(m, float(ev["multiplier"]))
	return m


## outcome: risultato di LevelSession.finish().
func on_level_end(p: PlayerProfile, outcome: Dictionary, def: LevelDef, now: float) -> Dictionary:
	if outcome.is_empty():
		return {}
	if outcome["won"]:
		var rc: Dictionary = _cfg["rewards"]
		# monete in base alla difficolta' preimpostata del livello
		var preset_cfg: Dictionary = _gen_cfg.get("presets", {}).get(def.preset, {})
		var coins: int
		if preset_cfg.has("coins"):
			coins = int(preset_cfg["coins"])
		else:
			coins = int(rc["win_base"]) + roundi(def.difficulty * float(rc["difficulty_bonus"]))
		if outcome["first_time"]:
			coins += int(rc["first_win_bonus"])
		coins = roundi(float(coins) * coin_multiplier(now))
		p.coins += coins
		var season_gain: int = int(_cfg["season"]["xp_per_win"])
		p.season_xp += season_gain
		# esperienza del livello giocatore
		var before: Dictionary = xp_info(p)
		var gain: int = int(_lvl["xp_by_preset"].get(def.preset, 10))
		p.xp += gain
		var after: Dictionary = xp_info(p)
		var level_coins: int = (int(after["level"]) - int(before["level"])) * int(_lvl["level_coins"])
		p.coins += level_coins
		return {"coins": coins, "xp": gain, "season_xp": season_gain, "level_before": before["level"], "level_after": after["level"],
			"xp_before": before["xp"], "xp_after": after["xp"], "xp_needed_before": before["needed"], "xp_needed_after": after["needed"],
			"level_coins": level_coins}
	consume_life(p, now)
	return {"life_lost": true}


# ---- contenuti (usati da negozio a monete, giornaliere, pass, acquisti) ----
func validate_contents(p: PlayerProfile, contents: Dictionary) -> String:
	var cap: int = int(_rewards._cfg["gadgets"]["inventory_cap_per_type"])
	for k in contents.get("gadgets", {}):
		if not p.gadgets.has(k):
			return "unknown_gadget"
		if int(p.gadgets[k]) + int(contents["gadgets"][k]) > cap:
			return "gadget_cap"
	for k in contents.get("boosters", {}):
		if not p.inventory.has(k):
			return "unknown_booster"
	return ""


func deliver_contents(p: PlayerProfile, contents: Dictionary) -> bool:
	if validate_contents(p, contents) != "":
		return false
	p.coins += int(contents.get("coins", 0))
	for k in contents.get("boosters", {}):
		p.inventory[k] += int(contents["boosters"][k])
	for k in contents.get("gadgets", {}):
		p.gadgets[k] += int(contents["gadgets"][k])
	if contents.get("lives", "") == "refill":
		p.lives = int(_cfg["lives"]["max"])
	for f in contents.get("flags", []):
		if not p.owned_products.has(f):
			p.owned_products.append(f)
	return true


func buy_with_coins(p: PlayerProfile, item_id: String) -> Dictionary:
	var shop: Dictionary = _cfg["coin_shop"]
	if not shop.has(item_id):
		return {"ok": false, "error": "unknown_item"}
	var item: Dictionary = shop[item_id]
	if p.coins < int(item["price"]):
		return {"ok": false, "error": "not_enough_coins"}
	var err: String = validate_contents(p, item["contents"])
	if err != "":
		return {"ok": false, "error": err}
	spend_coins(p, int(item["price"]))
	deliver_contents(p, item["contents"])
	return {"ok": true}


## Mosse extra (anche per continuare dopo una sconfitta, prima di registrare l'esito con LevelSession.finish).
func buy_extra_moves(p: PlayerProfile, engine: GameEngine) -> Dictionary:
	var cfg: Dictionary = _cfg["extra_moves"]
	if p.coins < int(cfg["price"]):
		return {"ok": false, "error": "not_enough_coins", "events": []}
	var r: Dictionary = engine.add_moves(int(cfg["moves"]))
	if not r["ok"]:
		return {"ok": false, "error": "not_allowed", "events": []}
	spend_coins(p, int(cfg["price"]))
	return {"ok": true, "error": "", "events": r["events"]}


# ---- ricompensa giornaliera (day = giorni dall'epoca, forniti dal chiamante) ----
func claim_daily(p: PlayerProfile, day: int) -> Dictionary:
	if day == p.daily_last_day:
		return {"ok": false, "reason": "already_claimed"}
	if day < p.daily_last_day:
		return {"ok": false, "reason": "clock_back"}
	var streak: int = p.daily_streak + 1 if day == p.daily_last_day + 1 else 0
	var table: Array = _cfg["daily"]
	var reward: Dictionary = table[streak % table.size()]
	if not deliver_contents(p, reward):
		return {"ok": false, "reason": "delivery_failed"}
	p.daily_last_day = day
	p.daily_streak = streak
	return {"ok": true, "reason": "", "reward": reward, "streak": streak}


# ---- pass stagionale ----
func season_tier(p: PlayerProfile) -> int:
	return p.season_xp / int(_cfg["season"]["xp_per_tier"])


func claim_season_tier(p: PlayerProfile, tier: int, track: String) -> Dictionary:
	var s: Dictionary = _cfg["season"]
	if tier < 1 or tier > s["tiers"].size() or (track != "free" and track != "premium"):
		return {"ok": false, "reason": "invalid_tier"}
	if season_tier(p) < tier:
		return {"ok": false, "reason": "tier_not_reached"}
	if track == "premium" and not p.owned_products.has(s["product_id"]):
		return {"ok": false, "reason": "pass_not_owned"}
	var key: String = "%s:%d" % [track, tier]
	if p.claimed_tiers.has(key):
		return {"ok": false, "reason": "already_claimed"}
	var contents: Dictionary = s["tiers"][tier - 1][track]
	if not deliver_contents(p, contents):
		return {"ok": false, "reason": "delivery_failed"}
	p.claimed_tiers.append(key)
	return {"ok": true, "reason": "", "reward": contents}


# ---- offerte facoltative: max una, con cooldown; non dipendono da spesa, difficolta' o sconfitte ----
func next_offer(p: PlayerProfile, now: float) -> String:
	var o: Dictionary = _cfg["offers"]
	if not o["enabled"] or p.highest_unlocked < int(o["min_level"]):
		return ""
	if p.offer_last_shown >= 0.0 and now - p.offer_last_shown < float(o["cooldown_seconds"]):
		return ""
	return o["ids"][0] if not o["ids"].is_empty() else ""


func mark_offer_shown(p: PlayerProfile, now: float) -> void:
	p.offer_last_shown = now
