extends ScreenBase


## Schermi larghi (tablet, telefoni 20:9): usa piu' spazio, i premi del pass restano leggibili.
func max_content_width() -> int:
	return 1500


func build() -> void:
	add_title("Ricompense")
	add_message()
	var p: PlayerProfile = ctx.profile
	var today: int = ctx.today()
	var claimed_today: bool = p.daily_last_day == today
	var shown: int = p.daily_streak if (claimed_today or p.daily_last_day == today - 1) else -1
	var today_idx: int = shown if claimed_today else shown + 1
	# riga unica: giorni a sinistra, pulsante "ritira" a destra (risparmia altezza in orizzontale)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	content.add_child(top)
	var days := HBoxContainer.new()
	days.add_theme_constant_override("separation", 8)
	days.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(days)
	var table: Array = ctx.economy.daily_table()
	for i in table.size():
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.theme_type_variation = "PanelDark" if i != today_idx % table.size() else ""
		var v := VBoxContainer.new()
		cell.add_child(v)
		var l: Label = add_label("G%d" % (i + 1), 26, true, v)
		l.add_theme_color_override("font_color", Color.WHITE if i != today_idx % table.size() else Color("#5a3b1e"))
		var done: bool = i < today_idx or (i == today_idx and claimed_today)
		var ic := IconView.new("check" if done else _reward_kind(table[i]), 54.0)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		days.add_child(cell)
	var claim: Button = add_button("RITIRA OGGI" if not claimed_today else "GIA' RITIRATA", _claim_daily, top, "ButtonGreen")
	claim.custom_minimum_size = Vector2(380, 120)
	UiKit.set_enabled(claim, not claimed_today)
	var box: VBoxContainer = add_scroll()
	var s: Dictionary = ctx.economy.season_cfg()
	var card: VBoxContainer = add_card(box, "Pass stagionale")
	var tier_now: int = ctx.economy.season_tier(p)
	add_row(card, "star", "Livello %d" % tier_now, "XP %d" % p.season_xp)
	var owned: bool = p.owned_products.has(s["product_id"])
	if not owned:
		add_label("Il pass premium e' facoltativo: la traccia gratuita e' sempre disponibile.", 28, true, card)
	for i in s["tiers"].size():
		var tier: int = i + 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var f: Button = add_button("%d: %s" % [tier, UiText.contents(s["tiers"][i]["free"])], func() -> void: _claim_tier(tier, "free"), row, "ButtonGreen")
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_theme_font_size_override("font_size", 26)
		var pr: Button = add_button("Premium: %s" % UiText.contents(s["tiers"][i]["premium"]), func() -> void: _claim_tier(tier, "premium"), row, "ButtonGold")
		pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr.add_theme_font_size_override("font_size", 26)
		UiKit.set_enabled(f, not p.claimed_tiers.has("free:%d" % tier) and tier_now >= tier)
		UiKit.set_enabled(pr, not p.claimed_tiers.has("premium:%d" % tier) and tier_now >= tier and owned)
	add_back()


func _reward_kind(c: Dictionary) -> String:
	if c.has("boosters") and not c.has("coins"):
		return "bomb"
	return "coin"


func _claim_daily() -> void:
	var r: Dictionary = ctx.economy.claim_daily(ctx.profile, ctx.today())
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		app.go("daily")
	else:
		say(UiText.error(str(r["reason"])))


func _claim_tier(tier: int, track: String) -> void:
	var r: Dictionary = ctx.economy.claim_season_tier(ctx.profile, tier, track)
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		app.go("daily")
	else:
		say(UiText.error(str(r["reason"])))
