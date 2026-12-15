extends RefCounted


func run(t: TestHelper) -> void:
	var b: SaveBackend = SaveBackendFactory.create()
	t.check(b != null, "backend di salvataggio creato")
	if not SqliteSaveBackend.available():
		t.check(b is JsonSaveBackend, "senza plugin: fallback JSON")
	var f := FileAccess.open("res://export_presets.cfg", FileAccess.READ)
	t.check(f != null, "preset di export presente")
	if f != null:
		var txt: String = f.get_as_text()
		t.check(txt.contains("scripts/ui/debug_screen.gd") and txt.contains("dev_config.json"), "strumenti dev esclusi dall'export")
	t.check(ResourceLoader.exists("res://icon.svg"), "icona presente")
	t.check(ResourceLoader.exists("res://scenes/main.tscn"), "scena principale presente")
	for key in App.SCREENS:
		t.check(FileAccess.file_exists(App.SCREENS[key]), "schermata presente: " + key)
