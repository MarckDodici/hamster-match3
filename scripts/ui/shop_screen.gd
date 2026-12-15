extends ScreenBase


func build() -> void:
	add_title("Negozio")
	if ctx.purchases.is_simulated():
		var banner: Label = add_label("MODALITA' DIMOSTRATIVA: gli acquisti non addebitano denaro reale.", 32)
		banner.add_theme_color_override("font_color", Color("#c0392b"))
	add_message()
	var box: VBoxContainer = add_scroll()
	add_label("Acquisti facoltativi", 42, true, box)
	for id in ctx.catalog.ids():
		var p: Dictionary = ctx.catalog.get_product(id)
		var demo: String = " [DEMO]" if ctx.purchases.is_simulated() else ""
		var txt: String = "%s: %s%s" % [p["title"], UiText.contents(p["contents"]), demo]
		var b: Button = add_button(txt, func() -> void: _buy(id), box)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = p["type"] == "permanent" and ctx.profile.owned_products.has(id)
	add_label("Con le monete", 42, true, box)
	var shop: Dictionary = ctx.economy.coin_shop()
	for id in shop:
		var item: Dictionary = shop[id]
		add_button("%s (%d monete)" % [UiText.contents(item["contents"]), int(item["price"])], func() -> void: _buy_coins(id), box)
	add_back()


func _buy(id: String) -> void:
	var r: Dictionary = ctx.purchases.purchase(ctx.profile, id, ctx.now())
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		say("%s Acquisto registrato." % r["notice"])
	else:
		say(UiText.error(str(r["error"])))
	app.go("shop")


func _buy_coins(id: String) -> void:
	var r: Dictionary = ctx.economy.buy_with_coins(ctx.profile, id)
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		app.go("shop")
	else:
		say(UiText.error(str(r["error"])))
