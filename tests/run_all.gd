extends SceneTree
## Uso: godot --headless --import   (una volta, registra le class_name)
##      godot --headless -s tests/run_all.gd

const SUITES := [
	"res://tests/test_board.gd",
	"res://tests/test_matches.gd",
	"res://tests/test_gravity_refill.gd",
	"res://tests/test_engine.gd",
	"res://tests/test_tap_special.gd",
	"res://tests/test_irregular.gd",
	"res://tests/test_shuffle.gd",
	"res://tests/test_powerups.gd",
	"res://tests/test_combos.gd",
	"res://tests/test_levels.gd",
	"res://tests/test_presets.gd",
	"res://tests/test_generation_quality.gd",
	"res://tests/test_obstacles.gd",
	"res://tests/test_adaptive.gd",
	"res://tests/test_simulation.gd",
	"res://tests/test_level_generation_intelligence.gd",
	"res://tests/test_mechanics_runtime.gd",
	"res://tests/test_rewards.gd",
	"res://tests/test_start_boosters.gd",
	"res://tests/test_gadgets_save.gd",
	"res://tests/test_save_status.gd",
	"res://tests/test_economy.gd",
	"res://tests/test_purchases.gd",
	"res://tests/test_ui_smoke.gd",
	"res://tests/test_packaging.gd",
]


func _init() -> void:
	var t := TestHelper.new()
	for path in SUITES:
		var suite = load(path).new()
		suite.run(t)
	print("Test superati: %d, falliti: %d" % [t.passed, t.failed])
	quit(1 if t.failed > 0 else 0)
