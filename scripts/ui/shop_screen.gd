extends ScreenBase

## Icona di ogni prodotto del catalogo (una per prodotto: niente ripetizioni).
const PRODUCT_ICONS := {"coins_small": "coins_1", "coins_medium": "coins_2", "coins_large": "coins_3", "starter_pack": "gift",
	"plane_pack": "plane", "gadget_hammer_pack": "hammer", "gadget_set": "toolbox", "lives_refill": "heart", "season_pass_s1": "crown"}
## Icona di ogni oggetto (booster e gadget).
const ITEM_ICONS := {"bomb": "bomb", "rocket": "rocket", "special": "special", "plane": "plane",
	"hammer": "hammer", "row_cleaner": "row", "col_cleaner": "col", "shuffle": "shuffle", "move": "arrows_h"}


## Schermi larghi: piu' colonne di prodotti.
func max_content_width() -> int:
	return 1500


func build() -> void:
	add_title("Negozio")
	if ctx.purchases.is_simulated():
		var banner: Label = add_label("MODALITA' DIMOSTRATIVA: nessun pagamento reale", 30)
		UiKit.outline(banner, 30, Color("#fff3c4"), Color("#a02020"), 8)
	add_message()
	say(str(args.get("msg", "")))
	var box: VBoxContainer = add_scroll()
	_section(box, "Acquisti facoltativi")
	var grid := _grid(box)
	for id in ctx.catalog.ids():
		var p: Dictionary = ctx.catalog.get_product(id)
		var owned: bool = p["type"] == "permanent" and ctx.profile.owned_products.has(id)
		var price: String = "$%.2f (demo)" % float(p["price"]["amount"]) if ctx.purchases.is_simulated() else "$%.2f" % float(p["price"]["amount"])
		_card(grid, PRODUCT_ICONS.get(id, _kind(p["contents"])), str(p["title"]), UiText.contents(p["contents"]), "Acquistato" if owned else price, func() -> void: _buy(id), "ButtonGreen", not owned)
	_section(box, "Con le monete")
	var grid2 := _grid(box)
	var shop: Dictionary = ctx.economy.coin_shop()
	for id in shop:
		var item: Dictionary = shop[id]
		_card(grid2, _kind(item["contents"]), UiText.contents(item["contents"]), "", "%d monete" % int(item["price"]), func() -> void: _buy_coins(id), "ButtonGold", true)
	add_back()


func _section(parent: Node, text: String) -> void:
	var r: Array = UiKit.ribbon(text, 44)
	var c := CenterContainer.new()
	c.add_child(r[0])
	parent.add_child(c)


func _grid(parent: Node) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 20)
	g.add_theme_constant_override("v_separation", 20)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(g)
	return g


## Icona in base al contenuto: primo booster o gadget, poi vite, poi monete.
func _kind(c: Dictionary) -> String:
	for group in ["boosters", "gadgets"]:
		for k in c.get(group, {}):
			if ITEM_ICONS.has(k):
				return ITEM_ICONS[k]
	if c.has("flags"):
		return "crown"
	if c.get("lives", "") == "refill":
		return "heart"
	return "coins_2"


func _card(parent: Node, kind: String, title: String, sub: String, button: String, cb: Callable, style: String, enabled: bool) -> void:
	var v: VBoxContainer = add_card(parent)
	var ic := IconView.new(kind, 110.0)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	add_label(title, 34, true, v)
	if sub != "":
		var s: Label = add_label(sub, 26, true, v)
		s.modulate = Color(1, 1, 1, 0.85)
	var b: Button = add_button(button, cb, v, style)
	b.add_theme_font_size_override("font_size", 34)
	UiKit.set_enabled(b, enabled)


func _buy(id: String) -> void:
	var r: Dictionary = ctx.purchases.purchase(ctx.profile, id, ctx.now())
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
	app.go("shop", {"msg": ("%s Acquisto registrato." % r["notice"]) if r["ok"] else UiText.error(str(r["error"]))})


func _buy_coins(id: String) -> void:
	var r: Dictionary = ctx.economy.buy_with_coins(ctx.profile, id)
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		app.go("shop", {"msg": "Acquisto completato."})
	else:
		say(UiText.error(str(r["error"])))
