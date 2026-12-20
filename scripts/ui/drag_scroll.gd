class_name DragScroll
extends Node
## Scorrimento a trascinamento OVUNQUE nello ScrollContainer, anche partendo da pulsanti e riquadri
## (di solito i figli "interattivi" bloccano il gesto e il menu scorre solo dagli spazi vuoti).
## Un'istanza sola, creata dall'App: intercetta il trascinamento prima della GUI.

const DEADZONE := 18.0

var _sc: ScrollContainer = null
var _pressing: bool = false
var _dragging: bool = false
var _start := Vector2.ZERO
var _last := Vector2.ZERO


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_sc = _scroll_at(get_tree().root, event.position)
			_pressing = _sc != null
			_dragging = false
			_start = event.position
			_last = event.position
		else:
			if _dragging:
				get_viewport().set_input_as_handled() # il rilascio dopo un trascinamento non e' un tocco
			_pressing = false
			_dragging = false
	elif event is InputEventMouseMotion and _pressing:
		if not is_instance_valid(_sc):
			_pressing = false
			return
		if not _dragging and event.position.distance_to(_start) > DEADZONE:
			_dragging = true
			_cancel_press(_sc, _start)
		if _dragging:
			_sc.scroll_vertical -= int(event.position.y - _last.y)
			_last = event.position
			get_viewport().set_input_as_handled()


## ScrollContainer piu' interno, visibile e realmente scorrevole sotto il punto.
func _scroll_at(node: Node, pos: Vector2) -> ScrollContainer:
	var best: ScrollContainer = null
	if node is ScrollContainer:
		var sc := node as ScrollContainer
		if sc.is_visible_in_tree() and sc.get_global_rect().has_point(pos):
			var bar: ScrollBar = sc.get_v_scroll_bar()
			if bar.max_value > bar.page + 1.0:
				best = sc
	for ch in node.get_children():
		var r: ScrollContainer = _scroll_at(ch, pos)
		if r != null:
			best = r
	return best


## Annulla la pressione in corso sui pulsanti sotto il punto (il trascinamento non deve premerli).
func _cancel_press(node: Node, pos: Vector2) -> void:
	if node is BaseButton:
		var b := node as BaseButton
		if not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(pos):
			b.disabled = true
			b.disabled = false
	for ch in node.get_children():
		_cancel_press(ch, pos)
