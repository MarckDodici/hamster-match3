class_name MemorySaveBackend
extends SaveBackend

var text: String = ""
var backup: String = ""
var fail_next: bool = false


func read() -> String:
	return text


func read_backup() -> String:
	return backup


func write(t: String) -> bool:
	if fail_next:
		fail_next = false
		return false
	backup = text
	text = t
	return true
