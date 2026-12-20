class_name ObjectiveManager
extends RefCounted
## Unifica progressi di raccolta, distruzione, destinazione e sequenze.

var remaining: Dictionary = {}
var totals: Dictionary = {}
var progress: Dictionary = {}

func setup(goals: Dictionary) -> void:
	remaining = goals.duplicate(true)
	totals = goals.duplicate(true)
	progress.clear()
	for key in goals:
		progress[key] = 0

func add_goal(key: Variant, amount: int) -> void:
	if amount <= 0:
		return
	remaining[key] = int(remaining.get(key, 0)) + amount
	totals[key] = int(totals.get(key, 0)) + amount

func advance(key: Variant, amount: int = 1) -> Dictionary:
	if amount <= 0 or not remaining.has(key):
		return {"changed": false, "remaining": int(remaining.get(key, 0))}
	var before: int = int(remaining[key])
	remaining[key] = maxi(0, before - amount)
	progress[key] = int(progress.get(key, 0)) + before - int(remaining[key])
	return {"changed": before != int(remaining[key]), "remaining": int(remaining[key]), "collected": before - int(remaining[key])}

func is_complete() -> bool:
	for key in remaining:
		if int(remaining[key]) > 0:
			return false
	return true
