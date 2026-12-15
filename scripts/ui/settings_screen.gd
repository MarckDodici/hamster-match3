extends ScreenBase

const EXPORT_PATH := "user://save_export.json"


func build() -> void:
	add_title("Impostazioni")
	add_message()
	var card: VBoxContainer = add_card()
	_toggle(card, "Suoni", "sound")
	_toggle(card, "Vibrazione", "vibration")
	add_label("Volume", 34, false, card)
	var sl := HSlider.new()
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = float(ctx.profile.settings.get("volume", 0.8))
	sl.custom_minimum_size = Vector2(0, 50)
	sl.value_changed.connect(func(v: float) -> void:
		ctx.profile.settings["volume"] = v
		ctx.apply_settings())
	sl.drag_ended.connect(func(_changed: bool) -> void:
		ctx.persist()
		ctx.play("click"))
	card.add_child(sl)
	add_label("Lingua: Italiano", 32, false, card)
	var c2: VBoxContainer = add_card(null, "Salvataggio")
	add_button("Esporta salvataggio", _export, c2, "ButtonBlue")
	add_button("Ripristina da esportazione", _import, c2, "ButtonGold")
	var info: String = "Acquisti: modalita' %s%s" % [ctx.purchases.mode(), " (dimostrativa)" if ctx.purchases.is_simulated() else ""]
	add_label(info, 28)
	add_back()


func _toggle(parent: Node, text: String, key: String) -> void:
	var cb := CheckButton.new()
	cb.text = text
	cb.add_theme_font_size_override("font_size", 38)
	cb.button_pressed = bool(ctx.profile.settings[key])
	cb.toggled.connect(func(on: bool) -> void:
		ctx.profile.settings[key] = on
		ctx.apply_settings()
		ctx.persist())
	parent.add_child(cb)


func _export() -> void:
	var f := FileAccess.open(EXPORT_PATH, FileAccess.WRITE)
	if f == null:
		say("Esportazione non riuscita")
		return
	f.store_string(ctx.save.export_json(ctx.profile))
	say("Salvato in: " + ProjectSettings.globalize_path(EXPORT_PATH))


func _import() -> void:
	var f := FileAccess.open(EXPORT_PATH, FileAccess.READ)
	var p: PlayerProfile = ctx.save.import_json(f.get_as_text()) if f != null else null
	if p == null:
		say("Nessun backup valido trovato")
		return
	ctx.profile = p
	ctx.economy.init_profile(p)
	ctx.apply_settings()
	ctx.persist()
	say("Salvataggio ripristinato")
