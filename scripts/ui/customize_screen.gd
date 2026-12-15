extends ScreenBase


func build() -> void:
	add_title("Personalizza")
	add_message()
	var box: VBoxContainer = add_scroll()
	add_label("Ambiente", 42, true, box)
	var envs: Dictionary = ctx.ui_cfg.get("environments", {})
	for id in envs:
		var unlocked: bool = id == "burrow" or ctx.profile.unlocks.has("environment:" + id)
		var b: Button = add_button(str(envs[id]["name"]) + ("  (in uso)" if ctx.profile.settings["environment"] == id else ""), func() -> void: _pick("environment", id), box)
		b.disabled = not unlocked
	add_label("Criceto", 42, true, box)
	var chars: Dictionary = ctx.ui_cfg.get("characters", {})
	for id in chars:
		var unlocked2: bool = id == "hamster_default" or ctx.profile.unlocks.has("character:" + id)
		var b2: Button = add_button(str(chars[id]["name"]) + ("  (in uso)" if ctx.profile.settings["character"] == id else ""), func() -> void: _pick("character", id), box)
		b2.disabled = not unlocked2
	add_back()


func _pick(key: String, id: String) -> void:
	ctx.profile.settings[key] = id
	ctx.apply_settings()
	ctx.persist()
	app.go("customize")
