extends ScreenBase


func build() -> void:
	add_title("Storia")
	var best: int = 0
	for k in ctx.profile.completed:
		best = maxi(best, int(k))
	var box: VBoxContainer = add_scroll()
	for ch in ctx.story.get("chapters", []):
		var at: int = int(ch["at_level"])
		if best >= at or at == 1:
			add_label(str(ch["title"]), 42, true, box)
			add_label(str(ch["text"]), 32, false, box)
		else:
			add_label("??? (si sblocca al livello %d)" % at, 32, true, box)
	add_label("Collezione sbloccata", 42, true, box)
	if ctx.profile.unlocks.is_empty():
		add_label("Nulla ancora: completa i livelli!", 32, true, box)
	for u in ctx.profile.unlocks:
		add_label(str(u).replace(":", " - "), 32, true, box)
	add_back()
