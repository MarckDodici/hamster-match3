extends ScreenBase


func build() -> void:
	var p: PlayerProfile = ctx.profile
	add_title("Profilo")
	var mc := CenterContainer.new()
	content.add_child(mc)
	var mascot := TileView.new()
	mascot.custom_minimum_size = Vector2(170, 170)
	mascot.set_tile(1, 0)
	mc.add_child(mascot)
	var total: int = p.wins_total + p.losses_total
	var rate: String = "%d%%" % roundi(100.0 * float(p.wins_total) / float(total)) if total > 0 else "-"
	var card: VBoxContainer = add_card()
	add_row(card, "play", "Livello raggiunto", str(p.highest_unlocked))
	add_row(card, "star", "Stelle totali", str(ctx.total_stars()))
	add_row(card, "check", "Vittorie / Sconfitte", "%d / %d" % [p.wins_total, p.losses_total])
	add_row(card, "gift", "Percentuale vittorie", rate)
	add_row(card, "heart", "Serie attuale", str(p.win_streak))
	add_row(card, "palette", "Sblocchi", str(p.unlocks.size()))
	if ctx.rewards.golden_active(p):
		add_row(card, "crown", "Criceto Dorato", "ATTIVO")
	add_label("ID giocatore: %d" % p.player_id, 26)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	add_back()
