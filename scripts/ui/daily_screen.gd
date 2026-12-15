extends ScreenBase


func build() -> void:
	add_title("Ricompense")
	add_message()
	add_button("Ritira la ricompensa di oggi", _claim_daily)
	var box: VBoxContainer = add_scroll()
	var s: Dictionary = ctx.economy.season_cfg()
	add_label("Pass stagionale: livello %d (XP %d)" % [ctx.economy.season_tier(ctx.profile), ctx.profile.season_xp], 40, true, box)
	var owned: bool = ctx.profile.owned_products.has(s["product_id"])
	if not owned:
		add_label("Il pass premium e' facoltativo: la traccia gratuita e' sempre disponibile.", 30, true, box)
	for i in s["tiers"].size():
		var tier: int = i + 1
		var row := HBoxContainer.new()
		box.add_child(row)
		var f: Button = add_button("%d Gratis: %s" % [tier, UiText.contents(s["tiers"][i]["free"])], func() -> void: _claim_tier(tier, "free"), row)
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_theme_font_size_override("font_size", 26)
		var pr: Button = add_button("Premium: %s" % UiText.contents(s["tiers"][i]["premium"]), func() -> void: _claim_tier(tier, "premium"), row)
		pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr.add_theme_font_size_override("font_size", 26)
		f.disabled = ctx.profile.claimed_tiers.has("free:%d" % tier) or ctx.economy.season_tier(ctx.profile) < tier
		pr.disabled = ctx.profile.claimed_tiers.has("premium:%d" % tier) or ctx.economy.season_tier(ctx.profile) < tier or not owned
	add_back()


func _claim_daily() -> void:
	var r: Dictionary = ctx.economy.claim_daily(ctx.profile, ctx.today())
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		say("Ricevuto: %s (giorno %d della serie)" % [UiText.contents(r["reward"]), int(r["streak"]) + 1])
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
