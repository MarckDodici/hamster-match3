extends ScreenBase
## Pass stagionale: traccia gratuita e premium (separato dalle ricompense giornaliere).
## Il ritiro aggiorna solo i pulsanti interessati, senza ricaricare la schermata.

var _head: HBoxContainer
var _free: Dictionary = {}
var _prem: Dictionary = {}


func max_content_width() -> int:
	return 1500


func build() -> void:
	add_title("Pass stagionale")
	add_message()
	var s: Dictionary = ctx.economy.season_cfg()
	var p: PlayerProfile = ctx.profile
	var box: VBoxContainer = add_scroll()
	var card: VBoxContainer = add_card(box, "")
	_head = add_row(card, "star", " ", " ") # testi riempiti da _refresh()
	if not p.owned_products.has(s["product_id"]):
		add_label("Il pass premium e' facoltativo: la traccia gratuita e' sempre disponibile.", 28, true, card)
	for i in s["tiers"].size():
		var tier: int = i + 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)
		var f: Button = add_button("", func() -> void: _claim_tier(tier, "free"), row, "ButtonGreen")
		f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f.add_theme_font_size_override("font_size", 26)
		var pr: Button = add_button("", func() -> void: _claim_tier(tier, "premium"), row, "ButtonGold")
		pr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pr.add_theme_font_size_override("font_size", 26)
		_free[tier] = f
		_prem[tier] = pr
	add_back()
	_refresh()


## Aggiorna testo e stato di intestazione e pulsanti.
func _refresh() -> void:
	var s: Dictionary = ctx.economy.season_cfg()
	var p: PlayerProfile = ctx.profile
	var tier_now: int = ctx.economy.season_tier(p)
	var owned: bool = p.owned_products.has(s["product_id"])
	_head.get_child(1).text = "Livello %d" % tier_now
	_head.get_child(2).text = "XP %d" % p.season_xp
	for tier in _free:
		var i: int = int(tier) - 1
		var got_f: bool = p.claimed_tiers.has("free:%d" % tier)
		var got_p: bool = p.claimed_tiers.has("premium:%d" % tier)
		_free[tier].text = ("%d: ritirato" % tier) if got_f else "%d: %s" % [tier, UiText.contents(s["tiers"][i]["free"])]
		_prem[tier].text = "Premium: ritirato" if got_p else "Premium: %s" % UiText.contents(s["tiers"][i]["premium"])
		UiKit.set_enabled(_free[tier], not got_f and tier_now >= tier)
		UiKit.set_enabled(_prem[tier], not got_p and tier_now >= tier and owned)


func _claim_tier(tier: int, track: String) -> void:
	var r: Dictionary = ctx.economy.claim_season_tier(ctx.profile, tier, track)
	ctx.persist()
	if r["ok"]:
		ctx.play("coin")
		say("Ottenuto: %s" % UiText.contents(r["reward"]))
		_refresh()
		_refresh_bar()
	else:
		say(UiText.error(str(r["reason"])))
