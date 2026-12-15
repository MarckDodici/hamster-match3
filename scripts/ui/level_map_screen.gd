extends ScreenBase

const PAGE := 10
var _page: int = 0


func build() -> void:
	_page = int(args.get("page", (ctx.profile.highest_unlocked - 1) / PAGE))
	add_title("Mappa dei livelli")
	var box: VBoxContainer = add_scroll()
	var first: int = _page * PAGE + 1
	for id in range(first + PAGE - 1, first - 1, -1):
		var row := HBoxContainer.new()
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(float((id % 4) * 110), 0)
		row.add_child(pad)
		var done: bool = ctx.profile.completed.has(id)
		var open: bool = id <= ctx.profile.highest_unlocked
		var txt: String = "Livello %d" % id + ("  OK" if done else "")
		var b: Button = add_button(txt, func() -> void: _open_prelevel(id), row)
		b.custom_minimum_size = Vector2(420, 100)
		b.disabled = not open
		if id == ctx.profile.highest_unlocked:
			b.modulate = Color("#ffe9a0")
		box.add_child(row)
	var nav := HBoxContainer.new()
	content.add_child(nav)
	var prev: Button = add_button("< Precedenti", func() -> void: go("level_map", {"page": _page - 1}), nav)
	prev.disabled = _page <= 0
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var nxt: Button = add_button("Successivi >", func() -> void: go("level_map", {"page": _page + 1}), nav)
	nxt.disabled = (_page + 1) * PAGE + 1 > ctx.profile.highest_unlocked
	nxt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_message()
	add_back()


func _open_prelevel(id: int) -> void:
	if not ctx.economy.can_start_level(ctx.profile, ctx.now()):
		say("Nessuna vita: attendi il recupero o ricaricale nel negozio.")
		return
	var def: LevelDef = ctx.gen.generate(id)
	var lines: Array = ["Mosse: %d" % def.moves]
	for k in def.goals:
		lines.append("%s: %d" % [UiText.goal_name(k), int(def.goals[k])])
	var picked: Dictionary = {"bomb": false, "rocket": false, "special": false}
	show_overlay("Livello %d" % id, "\n".join(lines), [])
	var box: VBoxContainer = _overlay.get_child(1).get_child(0).get_child(0)
	for kind in ["bomb", "rocket", "special"]:
		var have: int = int(ctx.profile.streak_items[kind]) + int(ctx.profile.inventory[kind])
		if have > 0:
			var cb := CheckBox.new()
			cb.text = "%s (%d)" % [UiText.BOOSTER_NAMES[kind], have]
			cb.toggled.connect(func(on: bool) -> void: picked[kind] = on)
			box.add_child(cb)
	if ctx.profile.bonus_moves > 0:
		add_label("Bonus serie: +%d mosse" % ctx.profile.bonus_moves, 32, true, box)
	add_button("Gioca", func() -> void:
		var items: Array = []
		for k in picked:
			if picked[k]:
				items.append(k)
		go("gameplay", {"level_id": id, "items": items}), box)
	add_button("Annulla", close_overlay, box)
