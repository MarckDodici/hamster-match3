class_name ProgressionManager
extends RefCounted
## Fine livello: aggiorna profilo, statistiche di prestazione, sblocchi e ricompense.

const ALPHA := 0.3

var _cfg: Dictionary
var _window: int


func _init(cfg: Dictionary, window: int = 10) -> void:
	_cfg = cfg
	_window = window


static func from_files() -> ProgressionManager:
	var rw: Dictionary = ConfigLoader.load_dict("res://resources/configuration/rewards.json")
	return ProgressionManager.new(ConfigLoader.load_dict("res://resources/configuration/progression.json"), int(rw.get("recent_window", 10)))


## result: {"won", "moves_left_ratio", "goal_completion", "boosters_used"}
func complete(profile: PlayerProfile, def: LevelDef, result: Dictionary, rewards: RewardManager) -> Dictionary:
	var won: bool = bool(result["won"])
	var first_time: bool = won and not profile.completed.has(def.id)
	_update_stats(profile, result)
	var out: Dictionary = {"won": won, "first_time": first_time, "reward": {}, "unlocks": []}
	if won:
		var e: Dictionary = profile.completed.get(def.id, {"wins": 0, "best_moves_left_ratio": 0.0, "stars": 0})
		var stars: int = stars_for(float(result["moves_left_ratio"]))
		out["stars"] = stars
		e["stars"] = maxi(int(e.get("stars", 0)), stars)
		e["wins"] = int(e["wins"]) + 1
		e["best_moves_left_ratio"] = maxf(float(e["best_moves_left_ratio"]), float(result["moves_left_ratio"]))
		profile.completed[def.id] = e
		profile.highest_unlocked = maxi(profile.highest_unlocked, def.id + 1)
		out["reward"] = rewards.on_win(profile, def.id, def.difficulty, def.seed, first_time)
		out["unlocks"] = _check_unlocks(profile)
	else:
		profile.losses_total += 1
		out["reward"] = rewards.on_loss(profile)
	profile.stats.wins_total = profile.wins_total
	return out


## 1 stella per la vittoria, 2 e 3 in base alle mosse residue (soglie in progression.json).
func stars_for(moves_left_ratio: float) -> int:
	var st: Dictionary = _cfg.get("stars", {"two": 0.2, "three": 0.45})
	if moves_left_ratio >= float(st["three"]):
		return 3
	return 2 if moves_left_ratio >= float(st["two"]) else 1


func _update_stats(profile: PlayerProfile, result: Dictionary) -> void:
	var s: PerformanceStats = profile.stats
	var won: bool = bool(result["won"])
	s.attempts_total += 1
	s.recent.append(1 if won else 0)
	while s.recent.size() > _window:
		s.recent.pop_front()
	if won:
		s.consecutive_wins += 1
		s.consecutive_losses = 0
	else:
		s.consecutive_losses += 1
		s.consecutive_wins = 0
	var total_attempts: int = 0
	for k in profile.attempts:
		total_attempts += int(profile.attempts[k])
	s.avg_attempts_per_level = float(total_attempts) / float(maxi(1, profile.attempts.size()))
	s.recent_moves_left_ratio = ALPHA * float(result["moves_left_ratio"]) + (1.0 - ALPHA) * s.recent_moves_left_ratio
	s.recent_goal_completion = ALPHA * float(result["goal_completion"]) + (1.0 - ALPHA) * s.recent_goal_completion
	s.booster_use_rate = ALPHA * (1.0 if int(result.get("boosters_used", 0)) > 0 else 0.0) + (1.0 - ALPHA) * s.booster_use_rate


func _check_unlocks(profile: PlayerProfile) -> Array:
	var best: int = 0
	for k in profile.completed:
		best = maxi(best, int(k))
	var new_unlocks: Array = []
	for u in _cfg.get("unlocks", []):
		var key: String = "%s:%s" % [u["type"], u["id"]]
		if best >= int(u["at_level"]) and not profile.unlocks.has(key):
			profile.unlocks.append(key)
			new_unlocks.append(key)
	return new_unlocks
