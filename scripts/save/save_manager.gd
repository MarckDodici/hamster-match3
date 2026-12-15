class_name SaveManager
extends RefCounted
## Serializza il profilo con versione di schema e migrazioni; export/import per backup e ripristino.

const CURRENT_VERSION := 1

var _backend: SaveBackend


func _init(backend: SaveBackend) -> void:
	_backend = backend


## Porta un dizionario salvato alla versione corrente. {} se non valido o da versione futura.
static func migrate(d: Dictionary) -> Dictionary:
	var v: int = int(d.get("version", 0))
	if v > CURRENT_VERSION:
		return {}
	if v == 0:
		d = {"version": 1, "profile": d.get("profile", d)}
		v = 1
	return d


static func parse(text: String) -> Dictionary:
	if text.strip_edges() == "":
		return {}
	var data: Variant = JSON.parse_string(text)
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return migrate(data)


func load_profile(new_player_id: int = 1) -> PlayerProfile:
	var d: Dictionary = parse(_backend.read())
	if d.is_empty():
		d = parse(_backend.read_backup())
	if d.is_empty():
		var p := PlayerProfile.new()
		p.player_id = new_player_id
		return p
	return PlayerProfile.from_dict(d["profile"])


func save_profile(profile: PlayerProfile) -> bool:
	return _backend.write(export_json(profile))


func export_json(profile: PlayerProfile) -> String:
	return JSON.stringify({"version": CURRENT_VERSION, "profile": profile.to_dict()})


## null se il testo non e' un backup valido.
func import_json(text: String) -> PlayerProfile:
	var d: Dictionary = parse(text)
	if d.is_empty() or typeof(d.get("profile")) != TYPE_DICTIONARY:
		return null
	return PlayerProfile.from_dict(d["profile"])
