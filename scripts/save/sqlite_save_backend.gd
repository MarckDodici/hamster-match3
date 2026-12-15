class_name SqliteSaveBackend
extends SaveBackend
## Persistenza SQLite tramite il plugin godot-sqlite (GDExtension, Android arm64).
## NON VERIFICATO: il plugin non era disponibile in fase di sviluppo. Usa ClassDB per non rompere il progetto senza plugin.
## Schema: save(slot TEXT PRIMARY KEY, data TEXT, updated REAL); slot "main" e "backup". I dati sono il JSON versionato di SaveManager.

var path: String
var _db = null


func _init(p_path: String = "user://save.db") -> void:
	path = p_path


static func available() -> bool:
	return ClassDB.class_exists("SQLite")


func _open() -> bool:
	if _db != null:
		return true
	if not available():
		return false
	_db = ClassDB.instantiate("SQLite")
	_db.path = path
	if not _db.open_db():
		_db = null
		return false
	_db.query("CREATE TABLE IF NOT EXISTS save (slot TEXT PRIMARY KEY, data TEXT NOT NULL, updated REAL NOT NULL);")
	return true


func _get_slot(slot: String) -> String:
	if not _open():
		return ""
	if not _db.query_with_bindings("SELECT data FROM save WHERE slot = ?;", [slot]):
		return ""
	var rows: Array = _db.query_result
	return str(rows[0]["data"]) if not rows.is_empty() else ""


func read() -> String:
	return _get_slot("main")


func read_backup() -> String:
	return _get_slot("backup")


func write(text: String) -> bool:
	if not _open():
		return false
	var old: String = _get_slot("main")
	var now: float = Time.get_unix_time_from_system()
	_db.query("BEGIN;")
	var ok: bool = true
	if old != "":
		ok = _db.query_with_bindings("INSERT OR REPLACE INTO save (slot, data, updated) VALUES ('backup', ?, ?);", [old, now])
	ok = ok and _db.query_with_bindings("INSERT OR REPLACE INTO save (slot, data, updated) VALUES ('main', ?, ?);", [text, now])
	_db.query("COMMIT;" if ok else "ROLLBACK;")
	return ok
