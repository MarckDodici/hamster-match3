class_name SafeArea
extends RefCounted
## Margini (in unita' di viewport) occupati da foro fotocamera, notch, angoli arrotondati e barre di sistema.
## Ritorna Vector4(sinistra, sopra, destra, sotto). Zero su desktop/editor o se il sistema non fornisce l'area sicura.


static func insets(vp: Viewport) -> Vector4:
	if vp == null or not (OS.has_feature("android") or OS.has_feature("ios")):
		return Vector4.ZERO
	var win: Vector2i = DisplayServer.window_get_size()
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if win.x <= 0 or win.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var vis: Vector2 = vp.get_visible_rect().size
	var k: float = vis.y / float(win.y) # stretch canvas_items: stessa scala sui due assi
	var cap_x: float = vis.x * 0.2
	var cap_y: float = vis.y * 0.2
	var l: float = minf(maxf(0.0, float(safe.position.x)) * k, cap_x)
	var t: float = minf(maxf(0.0, float(safe.position.y)) * k, cap_y)
	var r: float = minf(maxf(0.0, float(win.x - safe.end.x)) * k, cap_x)
	var b: float = minf(maxf(0.0, float(win.y - safe.end.y)) * k, cap_y)
	return Vector4(l, t, r, b)
