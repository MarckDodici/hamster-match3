class_name SpatialAnalyzer
extends RefCounted


var _connections := ConnectionGenerator.new()

func analyze(def: LevelDef) -> Dictionary:
	var active_cells: Array = []
	var rows: int = def.shape_rows.size()
	var cols: int = String(def.shape_rows[0]).length() if rows > 0 else 0
	for y in rows:
		for x in String(def.shape_rows[y]).length():
			if String(def.shape_rows[y]).substr(x, 1) == "#":
				active_cells.append(Vector2i(x, y))
	var locked: int = 0
	for area in def.area_unlocks:
		locked += area.get("cells", []).size()
	var graph: Dictionary = _connections.analyze(def.shape_rows)
	var components: int = int(graph["region_count"])
	var area_ratio: float = float(locked) / float(maxi(1, active_cells.size()))
	var gate_count: int = def.area_unlocks.size()
	var gate_cost: float = 0.0
	for area in def.area_unlocks:
		var trigger: Dictionary = area.get("trigger", {})
		gate_cost += float(def.goals.get(str(trigger.get("kind", "")), 0))
	return {
		"rows": rows, "cols": cols, "cells": active_cells.size(),
		"initial_cells": active_cells.size() - locked, "locked_cells": locked,
		"locked_ratio": area_ratio, "components": components,
		"unlock_count": gate_count, "unlock_cost": gate_cost,
		"aspect_ratio": float(cols) / float(maxi(1, rows)),
		"narrow_cells": graph["narrow_cells"].size()
	}

