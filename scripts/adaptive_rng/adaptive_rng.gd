class_name AdaptiveRNG
extends RefCounted
## Calcolo del livello di assistenza (0..assist_max). Funzioni pure, configurate da adaptive_rng.json.


static func skill(stats: PerformanceStats, cfg: Dictionary) -> float:
	var prior: float = float(cfg.get("prior_attempts", 10))
	var hist: float = (float(stats.wins_total) + prior * 0.5) / (float(stats.attempts_total) + prior)
	if stats.recent.is_empty():
		return hist
	var a: float = float(cfg.get("recent_alpha", 0.3))
	var v: float = hist
	for r in stats.recent:
		v = a * float(r) + (1.0 - a) * v
	var w: Dictionary = cfg.get("weights", {})
	return float(w.get("recent", 0.6)) * v + float(w.get("historical", 0.4)) * hist


## Bisogno di assistenza 0..1 (combina piu' segnali, non solo le sconfitte consecutive).
static func raw_need(stats: PerformanceStats, level_difficulty: float, cfg: Dictionary) -> float:
	var tw: Array = cfg["target_win_rate"]
	var target: float = lerpf(float(tw[0]), float(tw[1]), level_difficulty)
	var s: float = skill(stats, cfg)
	var cp: Dictionary = cfg["components"]
	var deficit: float = clampf((target - s) / 0.5, 0.0, 1.0)
	var streak: float = clampf(float(stats.consecutive_losses) / 5.0, 0.0, 1.0)
	var attempts: float = clampf((stats.avg_attempts_per_level - 1.0) / 4.0, 0.0, 1.0)
	var moves: float = 1.0 - clampf(stats.recent_moves_left_ratio, 0.0, 1.0)
	var completion: float = 1.0 - clampf(stats.recent_goal_completion, 0.0, 1.0)
	var boosters: float = clampf(stats.booster_use_rate, 0.0, 1.0)
	var raw: float = deficit * float(cp["deficit"]) + streak * float(cp["streak"]) + attempts * float(cp["attempts"]) \
		+ moves * float(cp["moves"]) + completion * float(cp["completion"]) + boosters * float(cp["boosters"])
	if s >= target:
		raw *= float(cfg.get("expert_factor", 0.25))
	return clampf(raw, 0.0, 1.0)


## Nuova assistenza: variazione graduale verso il bersaglio, azzerata dopo vittorie ripetute.
static func update_assist(prev: float, stats: PerformanceStats, level_difficulty: float, cfg: Dictionary) -> float:
	var cap: float = float(cfg["assist_max"])
	var target: float = raw_need(stats, level_difficulty, cfg) * cap
	if stats.consecutive_wins >= int(cfg.get("win_streak_reset", 2)):
		target = 0.0
	var out: float
	if target > prev:
		out = minf(prev + float(cfg["assist_step_up"]), target)
	else:
		out = maxf(prev - float(cfg["assist_step_down"]), target)
	return clampf(out, 0.0, cap)
