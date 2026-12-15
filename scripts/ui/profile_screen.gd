extends ScreenBase


func build() -> void:
	var p: PlayerProfile = ctx.profile
	add_title("Profilo")
	var total: int = p.wins_total + p.losses_total
	var rate: String = "%d%%" % roundi(100.0 * float(p.wins_total) / float(total)) if total > 0 else "-"
	for line in ["Livello raggiunto: %d" % p.highest_unlocked, "Vittorie: %d   Sconfitte: %d" % [p.wins_total, p.losses_total],
			"Percentuale di vittorie: %s" % rate, "Serie attuale: %d" % p.win_streak,
			"Livelli completati: %d" % p.completed.size(), "Sblocchi: %d" % p.unlocks.size(), "ID giocatore: %d" % p.player_id]:
		add_label(line, 38)
	add_back()
