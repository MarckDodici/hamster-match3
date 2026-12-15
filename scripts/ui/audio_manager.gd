class_name AudioManager
extends Node
## Effetti sonori (file in resources/audio/<nome>.wav). Se un file manca, resta silenzioso.

var enabled: bool = true
var volume: float = 0.8
var _cache: Dictionary = {}
var _players: Array = []


func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)


func play(sound: String) -> void:
	if not enabled or _players.is_empty():
		return
	var stream: AudioStream = _load(sound)
	if stream == null:
		return
	var chosen: AudioStreamPlayer = _players[0]
	for p in _players:
		if not p.playing:
			chosen = p
			break
	chosen.stream = stream
	chosen.volume_db = linear_to_db(maxf(volume, 0.0001))
	chosen.play()


func _load(sound: String) -> AudioStream:
	if _cache.has(sound):
		return _cache[sound]
	var path: String = "res://resources/audio/%s.wav" % sound
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	_cache[sound] = s
	return s
