class_name SaveManager
extends RefCounted
## Serializza il profilo con versione di schema e migrazioni; export/import per backup e ripristino.
## Dopo load_profile(), last_load_status dice com'e' andato il caricamento (la UI puo' avvisare il giocatore).

const CURRENT_VERSION := 1

const LOAD_OK := "ok"                         # salvataggio principale valido
const LOAD_NEW := "new"                       # nessun salvataggio: profilo nuovo
const LOAD_RECOVERED := "recovered_backup"    # principale mancante/corrotto, ripristinato dal backup
const LOAD_CORRUPT_RESET := "corrupt_reset"   # dati presenti ma illeggibili: profilo nuovo (NON silenzioso)

var last_load_status: String = LOAD_NEW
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
	var raw: String = _backend.read()
	var d: Dictionary = parse(raw)
	if not d.is_empty():
		last_load_status = LOAD_OK
	else:
		var raw_backup: String = _backend.read_backup()
		d = parse(raw_backup)
		if not d.is_empty():
			last_load_status = LOAD_RECOVERED
		elif raw.strip_edges() == "" and raw_backup.strip_edges() == "":
			last_load_status = LOAD_NEW
		else:
			last_load_status = LOAD_CORRUPT_RESET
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
