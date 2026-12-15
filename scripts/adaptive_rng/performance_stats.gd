class_name PerformanceStats
extends RefCounted
## Dati di prestazione usati dall'Adaptive RNG. NESSUN dato economico (spesa, acquisti, saldo).

var attempts_total: int = 0
var wins_total: int = 0
var recent: Array = []                 # 1 = vittoria, 0 = sconfitta (l'ultimo e' il piu' recente)
var consecutive_losses: int = 0
var consecutive_wins: int = 0
var avg_attempts_per_level: float = 1.0
var recent_moves_left_ratio: float = 1.0  # mosse residue / mosse totali (0 se sconfitta)
var recent_goal_completion: float = 1.0   # 0..1
var booster_use_rate: float = 0.0         # 0..1


func to_dict() -> Dictionary:
	return {"attempts_total": attempts_total, "wins_total": wins_total, "recent": recent.duplicate(),
		"consecutive_losses": consecutive_losses, "consecutive_wins": consecutive_wins,
		"avg_attempts_per_level": avg_attempts_per_level, "recent_moves_left_ratio": recent_moves_left_ratio,
		"recent_goal_completion": recent_goal_completion, "booster_use_rate": booster_use_rate}


static func from_dict(d: Dictionary) -> PerformanceStats:
	var s := PerformanceStats.new()
	s.attempts_total = int(d.get("attempts_total", 0))
	s.wins_total = int(d.get("wins_total", 0))
	for r in d.get("recent", []):
		s.recent.append(int(r))
	s.consecutive_losses = int(d.get("consecutive_losses", 0))
	s.consecutive_wins = int(d.get("consecutive_wins", 0))
	s.avg_attempts_per_level = float(d.get("avg_attempts_per_level", 1.0))
	s.recent_moves_left_ratio = float(d.get("recent_moves_left_ratio", 1.0))
	s.recent_goal_completion = float(d.get("recent_goal_completion", 1.0))
	s.booster_use_rate = float(d.get("booster_use_rate", 0.0))
	return s
