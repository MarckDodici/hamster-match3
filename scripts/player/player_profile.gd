class_name PlayerProfile
extends RefCounted
## Stato persistente del giocatore (nessun dato economico entra nell'Adaptive RNG).

var player_id: int = 1
var wins_total: int = 0
var losses_total: int = 0
var win_streak: int = 0           # vittorie consecutive: da qui derivano bonus serie (3) e sfera dorata (10)
var wins_since_loss: int = 0
var golden_lost: bool = false     # (vecchio sistema, non piu' usato)
var highest_unlocked: int = 1
var completed: Dictionary = {}   # level_id -> {"wins", "best_moves_left_ratio", "stars" (0 o 1)}
var attempts: Dictionary = {}    # level_id -> tentativi
var inventory: Dictionary = {"bomb": 0, "rocket": 0, "special": 0, "plane": 0}   # permanenti
var gadgets: Dictionary = {"hammer": 0, "row_cleaner": 0, "col_cleaner": 0, "shuffle": 0, "move": 0}
var streak_items: Dictionary = {"bomb": 0, "rocket": 0, "special": 0, "plane": 0} # (vecchio sistema, non piu' assegnato)
var bonus_moves: int = 0                # (vecchio sistema, non piu' assegnato)
var unlocks: Array = []
var assist: float = 0.0
var stats := PerformanceStats.new()
# economia
var coins: int = 0
var lives: int = -1              # -1 = profilo nuovo, da inizializzare con EconomyManager.init_profile
var lives_ts: float = 0.0
var daily_last_day: int = -1
var daily_streak: int = 0
var season_xp: int = 0           # punti del pass stagionale
var xp: int = 0                  # esperienza del livello giocatore
var claimed_tiers: Array = []    # "free:3", "premium:3"
var owned_products: Array = []   # prodotti permanenti / flag
var transactions: Array = []     # registro acquisti
var purchase_seq: int = 0
var offer_last_shown: float = -1.0
var settings: Dictionary = {"sound": true, "vibration": true, "environment": "burrow", "character": "hamster_default", "volume": 0.8}


func to_dict() -> Dictionary:
	return {"player_id": player_id, "wins_total": wins_total, "losses_total": losses_total,
		"win_streak": win_streak, "wins_since_loss": wins_since_loss, "golden_lost": golden_lost,
		"highest_unlocked": highest_unlocked, "completed": completed.duplicate(true), "attempts": attempts.duplicate(),
		"inventory": inventory.duplicate(), "gadgets": gadgets.duplicate(), "streak_items": streak_items.duplicate(),
		"bonus_moves": bonus_moves, "unlocks": unlocks.duplicate(), "assist": assist, "stats": stats.to_dict(),
		"coins": coins, "lives": lives, "lives_ts": lives_ts, "daily_last_day": daily_last_day,
		"daily_streak": daily_streak, "season_xp": season_xp, "xp": xp, "claimed_tiers": claimed_tiers.duplicate(),
		"owned_products": owned_products.duplicate(), "transactions": transactions.duplicate(true),
		"purchase_seq": purchase_seq, "offer_last_shown": offer_last_shown, "settings": settings.duplicate()}


static func from_dict(d: Dictionary) -> PlayerProfile:
	var p := PlayerProfile.new()
	p.player_id = int(d.get("player_id", 1))
	p.wins_total = int(d.get("wins_total", 0))
	p.losses_total = int(d.get("losses_total", 0))
	p.win_streak = int(d.get("win_streak", 0))
	p.wins_since_loss = int(d.get("wins_since_loss", 0))
	p.golden_lost = bool(d.get("golden_lost", false))
	p.highest_unlocked = int(d.get("highest_unlocked", 1))
	var comp: Dictionary = d.get("completed", {})
	for k in comp:
		# una sola stella per livello: i salvataggi con 2 o 3 stelle vengono ridotti a 1
		p.completed[int(k)] = {"wins": int(comp[k]["wins"]), "best_moves_left_ratio": float(comp[k]["best_moves_left_ratio"]), "stars": mini(1, int(comp[k].get("stars", 0)))}
	var att: Dictionary = d.get("attempts", {})
	for k in att:
		p.attempts[int(k)] = int(att[k])
	for key in ["inventory", "gadgets", "streak_items"]:
		var src: Dictionary = d.get(key, {})
		var dst: Dictionary = p.get(key)
		for k in dst.keys():
			dst[k] = int(src.get(k, dst[k]))
	p.bonus_moves = int(d.get("bonus_moves", 0))
	for u in d.get("unlocks", []):
		p.unlocks.append(str(u))
	p.assist = float(d.get("assist", 0.0))
	p.stats = PerformanceStats.from_dict(d.get("stats", {}))
	p.coins = int(d.get("coins", 0))
	p.lives = int(d.get("lives", -1))
	p.lives_ts = float(d.get("lives_ts", 0.0))
	p.daily_last_day = int(d.get("daily_last_day", -1))
	p.daily_streak = int(d.get("daily_streak", 0))
	p.season_xp = int(d.get("season_xp", 0))
	p.xp = int(d.get("xp", 0))
	for c in d.get("claimed_tiers", []):
		p.claimed_tiers.append(str(c))
	for o in d.get("owned_products", []):
		p.owned_products.append(str(o))
	for tx in d.get("transactions", []):
		p.transactions.append({"request_id": str(tx.get("request_id", "")), "transaction_id": str(tx.get("transaction_id", "")),
			"product_id": str(tx.get("product_id", "")), "state": str(tx.get("state", "")),
			"simulated": bool(tx.get("simulated", true)), "time": float(tx.get("time", 0.0)), "restored": bool(tx.get("restored", false))})
	p.purchase_seq = int(d.get("purchase_seq", 0))
	p.offer_last_shown = float(d.get("offer_last_shown", -1.0))
	var st: Dictionary = d.get("settings", {})
	for k in p.settings.keys():
		if st.has(k):
			p.settings[k] = st[k]
	return p
