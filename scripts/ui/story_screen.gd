extends ScreenBase


func build() -> void:
	add_title("Storia")
	var best: int = 0
	for k in ctx.profile.completed:
		best = maxi(best, int(k))
	var box: VBoxContainer = add_scroll()
	for ch in ctx.story.get("chapters", []):
		var at: int = int(ch["at_level"])
		var open: bool = best >= at or at == 1
		var card: VBoxContainer = add_card(box)
		add_row(card, "book" if open else "lock", str(ch["title"]) if open else "Capitolo bloccato")
		add_label(str(ch["text"]) if open else "Si sblocca al livello %d" % at, 30, false, card)
	var col: VBoxContainer = add_card(box, "Collezione")
	if ctx.profile.unlocks.is_empty():
		add_label("Nulla ancora: completa i livelli!", 30, true, col)
	for u in ctx.profile.unlocks:
		add_row(col, "palette", str(u).split(":")[1].replace("_", " "))
	add_back()
