extends ScreenBase


func build() -> void:
	add_title("Personalizza")
	add_message()
	var box: VBoxContainer = add_scroll()
	var c1: VBoxContainer = add_card(box, "Ambiente")
	var envs: Dictionary = ctx.ui_cfg.get("environments", {})
	for id in envs:
		var unlocked: bool = id == "burrow" or ctx.profile.unlocks.has("environment:" + id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var sw := ColorRect.new()
		sw.custom_minimum_size = Vector2(90, 90)
		sw.color = Color(str(envs[id]["bottom"]))
		row.add_child(sw)
		var inuse: bool = ctx.profile.settings["environment"] == id
		var b: Button = add_button(str(envs[id]["name"]) + ("  (in uso)" if inuse else ("" if unlocked else "  (bloccato)")), func() -> void: _pick("environment", id), row, "ButtonGreen" if inuse else "ButtonBlue")
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.set_enabled(b, unlocked)
		c1.add_child(row)
	var c2: VBoxContainer = add_card(box, "Criceto")
	var chars: Dictionary = ctx.ui_cfg.get("characters", {})
	for id in chars:
		var unlocked2: bool = id == "hamster_default" or ctx.profile.unlocks.has("character:" + id)
		var inuse2: bool = ctx.profile.settings["character"] == id
		var b2: Button = add_button(str(chars[id]["name"]) + ("  (in uso)" if inuse2 else ("" if unlocked2 else "  (bloccato)")), func() -> void: _pick("character", id), c2, "ButtonGreen" if inuse2 else "ButtonBlue")
		UiKit.set_enabled(b2, unlocked2)
	add_back()


func _pick(key: String, id: String) -> void:
	ctx.profile.settings[key] = id
	ctx.apply_settings()
	ctx.persist()
	app.go("customize")
