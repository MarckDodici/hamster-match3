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
	"pass": "res://scripts/ui/pass_screen.gd",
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
	_hide_scrollbars(theme)
	ctx = GameContext.create(SaveBackendFactory.create())
	var audio := AudioManager.new()
	add_child(audio)
	ctx.audio = audio
	ctx.apply_settings()
	add_child(DragScroll.new()) # scorrimento a trascinamento anche sopra pulsanti e riquadri
	# chiusura/indietro del sistema: non si esce subito, si chiede conferma
	get_tree().set_auto_accept_quit(false)
	get_tree().quit_on_go_back = false
	go("main_menu")


## Barre di scorrimento invisibili e senza ingombro: lo scorrimento (tocco, trascinamento, rotella) resta attivo.
func _hide_scrollbars(th: Theme) -> void:
	var empty := StyleBoxEmpty.new()
	for bar in ["VScrollBar", "HScrollBar"]:
		for sb in ["scroll", "scroll_focus", "grabber", "grabber_highlight", "grabber_pressed"]:
			th.set_stylebox(sb, bar, empty)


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
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_back_or_quit()


## Indietro/chiusura: chiude la finestra aperta, torna al menu, o (dal menu) chiede conferma prima di uscire.
func _back_or_quit() -> void:
	if ctx == null or not (_current is ScreenBase):
		get_tree().quit()
		return
	var screen: ScreenBase = _current as ScreenBase
	if screen.has_open_overlay():
		screen.close_overlay()
		return
	if _current_name == "gameplay":
		screen.call("_pause")
	elif _current_name == "main_menu":
		_ask_quit(screen)
	else:
		go("main_menu")


func _ask_quit(screen: ScreenBase) -> void:
	screen.show_overlay("Uscire dal gioco?", "I tuoi progressi sono salvati.", [
		["ESCI", func() -> void:
			ctx.persist()
			get_tree().quit()],
		["Resta", screen.close_overlay]])
