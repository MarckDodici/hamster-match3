class_name SaveBackendFactory
extends RefCounted
## SQLite se il plugin e' presente (migrando l'eventuale salvataggio JSON esistente), altrimenti JSON.


static func create() -> SaveBackend:
	if SqliteSaveBackend.available():
		var b := SqliteSaveBackend.new()
		if b.read() == "":
			var legacy: String = JsonSaveBackend.new().read()
			if legacy != "":
				b.write(legacy)
		return b
	return JsonSaveBackend.new()
