extends ScreenBase
## Ricompense giornaliere (il pass stagionale e' in una schermata separata).
## Il riscatto aggiorna solo gli elementi interessati: la schermata non viene ricaricata.

var _cells: Array = []
var _claim: Button
var _reward_label: Label


func max_content_width() -> int:
	return 1300


func build() -> void:
	add_title("Ricompense giornaliere")
	add_message()
	var table: Array = ctx.economy.daily_table()
	var days := HBoxContainer.new()
	days.add_theme_constant_override("separation", 10)
	content.add_child(days)
	for i in table.size():
		var cell := PanelContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := VBoxContainer.new()
		cell.add_child(v)
		var l: Label = add_label("G%d" % (i + 1), 28, true, v)
		var ic := IconView.new(_reward_kind(table[i]), 64.0)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(ic)
		add_label(UiText.contents(table[i]), 22, true, v)
		days.add_child(cell)
		_cells.append({"panel": cell, "label": l, "icon": ic})
	_reward_label = add_label("", 38, true)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(spacer)
	_claim = add_button("RITIRA OGGI", _claim_daily, null, "ButtonGreen")
	_claim.custom_minimum_size = Vector2(0, 130)
	add_back()
	_refresh()


## Aggiorna solo stato dei giorni e pulsante.
func _refresh() -> void:
	var p: PlayerProfile = ctx.profile
	var today: int = ctx.today()
	var table: Array = ctx.economy.daily_table()
	var claimed: bool = p.daily_last_day == today
	var shown: int = p.daily_streak if (claimed or p.daily_last_day == today - 1) else -1
	var today_idx: int = shown if claimed else shown + 1
	for i in _cells.size():
		var current: bool = i == today_idx % table.size()
		var done: bool = i < today_idx or (i == today_idx and claimed)
		_cells[i]["panel"].theme_type_variation = "" if current else "PanelDark"
		_cells[i]["label"].add_theme_color_override("font_color", Color("#5a3b1e") if current else Color.WHITE)
		_cells[i]["icon"].set_kind("check" if done else _reward_kind(table[i]))
	_claim.text = "GIA' RITIRATA" if claimed else "RITIRA OGGI"
	UiKit.set_enabled(_claim, not claimed)


func _reward_kind(c: Dictionary) -> String:
	if c.has("boosters") and not c.has("coins"):
		return "bomb"
	return "coin"


func _claim_daily() -> void:
	var r: Dictionary = ctx.economy.claim_daily(ctx.profile, ctx.today())
	ctx.persist()
	if not r["ok"]:
		say(UiText.error(str(r["reason"])))
		return
	ctx.play("coin")
	_refresh()
	_refresh_bar()
	_reward_label.text = "Ottenuto: %s" % UiText.contents(r["reward"])
	UiKit.outline(_reward_label, 38, Color("#ffe27a"), Color("#3b2410"), 8)
	_reward_label.pivot_offset = _reward_label.size / 2.0
	_reward_label.scale = Vector2(0.6, 0.6)
	create_tween().tween_property(_reward_label, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
