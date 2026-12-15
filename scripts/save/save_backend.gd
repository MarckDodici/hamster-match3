class_name SaveBackend
extends RefCounted
## Interfaccia di persistenza (testo). Implementazioni: Memory (test), Json (provvisoria), SQLite (da fare).


func read() -> String:
	return ""


func read_backup() -> String:
	return ""


func write(_text: String) -> bool:
	return false
