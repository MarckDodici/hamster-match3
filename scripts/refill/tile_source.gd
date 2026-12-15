class_name TileSource
extends RefCounted
## Interfaccia: fornisce il colore della prossima tessera generata.
## bind() permette alle sorgenti adattive di leggere griglia e obiettivi (solo lettura).

var color_count: int = 5


func next_tile(_cell: Vector2i) -> int:
	return 0


func bind(_board: BoardState, _goals: Dictionary) -> void:
	pass
