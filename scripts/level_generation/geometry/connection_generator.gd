class_name ConnectionGenerator
extends RefCounted
## Costruisce un grafo topologico delle regioni e dei passaggi ortogonali.

func analyze(rows: Array) -> Dictionary:
	var cells: Dictionary = {}
	for y in rows.size():
		for x in String(rows[y]).length():
			if String(rows[y]).substr(x, 1) == "#":
				cells[Vector2i(x, y)] = true
	var remaining: Dictionary = cells.duplicate()
	var regions: Array = []
	var cell_region: Dictionary = {}
	var dirs: Array = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]
	while not remaining.is_empty():
		var region_id: int = regions.size()
		var start: Vector2i = remaining.keys()[0]
		remaining.erase(start)
		var queue: Array = [start]
		var region_cells: Array = []
		var head: int = 0
		while head < queue.size():
			var current: Vector2i = queue[head]
			head += 1
			region_cells.append([current.x, current.y])
			cell_region[current] = region_id
			for direction in dirs:
				var next: Vector2i = current + direction
				if remaining.has(next):
					remaining.erase(next)
					queue.append(next)
		regions.append({"id": region_id, "cells": region_cells, "size": region_cells.size()})
	var narrow_cells: Array = []
	for cell in cells:
		var neighbours: int = 0
		for direction in dirs:
			if cells.has(cell + direction):
				neighbours += 1
		if neighbours <= 2:
			narrow_cells.append([cell.x, cell.y])
	return {"regions": regions, "region_count": regions.size(), "cell_count": cells.size(), "narrow_cells": narrow_cells}
