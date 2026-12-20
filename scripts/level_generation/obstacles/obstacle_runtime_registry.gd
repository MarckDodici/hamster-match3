class_name ObstacleRuntimeRegistry
extends RefCounted
## Registro di handler runtime. Gli handler sono Callable registrate dall'applicazione.
## Firma: handler(board, cell, hits, context) -> Dictionary {handled, destroyed, remaining_hp, goal_key}.

var handlers: Dictionary = {}

func register(kind: String, handler: Callable) -> bool:
	if kind.strip_edges().is_empty() or not handler.is_valid():
		return false
	handlers[kind] = handler
	return true

func unregister(kind: String) -> void:
	handlers.erase(kind)

func has_handler(kind: String) -> bool:
	return handlers.has(kind)

func apply_damage(kind: String, board: BoardState, cell: Vector2i, hits: int, context: Dictionary = {}) -> Dictionary:
	if not handlers.has(kind):
		return {"handled": false}
	var result: Variant = handlers[kind].call(board, cell, hits, context)
	return result if typeof(result) == TYPE_DICTIONARY else {"handled": false}
