class_name ShapeGenerator
extends RefCounted
## Geometrie deterministiche parametriche: matrice rettangolare + maschera irregolare.
## Le forme fisse di shapes.json (rombo, anello, H, ...) non passano di qui: LevelGenerator le usa cosi' come sono.

const TEMPLATES := ["rect_7x7", "corners_cut", "shape_L", "shape_T", "shape_U", "corridor", "two_areas", "inner_hole", "cross", "staggered"]

func generate(template: String, seed_value: int, min_cols: int = 6, max_cols: int = 10, min_rows: int = 6, max_rows: int = 10) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var cols: int = rng.randi_range(mini(min_cols, max_cols), maxi(min_cols, max_cols))
	var rows: int = rng.randi_range(mini(min_rows, max_rows), maxi(min_rows, max_rows))
	cols = maxi(5, cols)
	rows = maxi(5, rows)
	var data: Array = []
	var center: int = int(floor(float(cols) / 2.0))
	var bar: int = maxi(2, int(ceil(float(cols) * 0.28)))
	for y in rows:
		var line: String = ""
		for x in cols:
			var active: bool = true
			match template:
				"corners_cut":
					var cut: int = 1 if y == 0 or y == rows - 1 else 0
					active = not (cut == 1 and (x == 0 or x == cols - 1))
				"shape_L":
					active = x < bar or y >= rows - 2
				"shape_T":
					active = y < 2 or absi(x - center) <= 1
				"shape_U":
					active = x < 2 or x >= cols - 2 or y >= rows - 2
				"corridor":
					active = y == 0 or y == rows - 1 or absi(x - center) <= 1
				"two_areas":
					active = x < center - 1 or x > center + 1
				"inner_hole":
					active = not (x >= 2 and x < cols - 2 and y >= 2 and y < rows - 2)
				"cross":
					active = absi(x - center) <= 1 or absi(y - int(rows / 2)) <= 1
				"staggered":
					active = not ((y % 2 == 0 and x == cols - 1) or (y % 2 == 1 and x == 0))
				_:
					active = true
			line += "#" if active else "."
		data.append(line)
	if _count_cells(data) < 20:
		return generate("rect_7x7", seed_value, min_cols, max_cols, min_rows, max_rows)
	return {"name": "generated_%s_%dx%d" % [template, cols, rows], "rows": data, "cols": cols, "row_count": rows}


func _count_cells(rows: Array) -> int:
	var count: int = 0
	for line in rows:
		count += String(line).count("#")
	return count
