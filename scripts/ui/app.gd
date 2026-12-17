class_name App
extends Control
## Radice dell'app: contesto condiviso, navigazione tra schermate, audio.

const SCREENS := {
	"main_menu": "res://scripts/ui/main_menu_screen.gd",
	"level_map": "res://scripts/ui/level_map_screen.gd",
	"gameplay": "res://scripts/ui/gameplay_screen.gd",
	"victory": "res://scripts/ui/victory_screen.gd",
	"defeat": "res://scripts/ui/defeat_screen.gd",
	"shop": "res://scripts/ui/shop_screen.gd",
	"inventory": "res://scripts/ui/inventory_screen.gd",
	"daily": "res://scripts/ui/daily_screen.gd",
	"story": "res://scripts/ui/story_screen.gd",
	"customize": "res://scripts/ui/customize_screen.gd",
	"settings": "res://scripts/ui/settings_screen.gd",
	"profile": "res://scripts/ui/profile_screen.gd",
	"debug": "res://scripts/ui/debug_screen.gd",
}

var ctx: GameContext
var _current: Control = null
var _current_name: String = ""


func _ready() -> void:
	theme = UiTheme.build()
	ctx = GameContext.create(SaveBackendFactory.create())
	var audio := AudioManager.new()
	add_child(audio)
	ctx.audio = audio
	ctx.apply_settings()
	add_child(DragScroll.new()) # scorrimento a trascinamento anche sopra pulsanti e riquadri
	go("main_menu")


func go(screen: String, a: Dictionary = {}) -> void:
	if screen == "debug" and not DevTools.available():
		screen = "main_menu"
	if _current != null:
		_current.queue_free()
	var s: Control = load(SCREENS[screen]).new()
	add_child(s)
	s.setup(ctx, self, a)
	_current = s
	_current_name = screen


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and _current_name != "main_menu" and _current_name != "gameplay" and ctx != null:
		go("main_menu")
