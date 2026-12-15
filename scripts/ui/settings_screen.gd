extends ScreenBase

const EXPORT_PATH := "user://save_export.json"


func build() -> void:
	add_title("Impostazioni")
	add_message()
	_toggle("Suoni", "sound")
	_toggle("Vibrazione", "vibration")
	add_button("Esporta salvataggio", _export)
	add_button("Ripristina da esportazione", _import)
	add_label("Acquisti: modalita' %s%s" % [ctx.purchases.mode(), " (dimostrativa)" if ctx.purchases.is_simulated() else ""], 30)
	add_back()


func _toggle(text: String, key: String) -> void:
	var cb := CheckButton.new()
	cb.text = text
	cb.button_pressed = bool(ctx.profile.settings[key])
	cb.toggled.connect(func(on: bool) -> void:
		ctx.profile.settings[key] = on
		ctx.apply_settings()
		ctx.persist())
	content.add_child(cb)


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
