class_name ScreenFit
## Safe-area insets (notch, status bar, gesture bar) in game units.
## The device reports them in screen pixels; the game draws in stretched units,
## so divide by the stretch scale (window pixels / viewport units).

## Returns (left, top, right, bottom) in viewport units.
static func insets(visible: Vector2) -> Vector4:
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or visible.x <= 0:
		return Vector4.ZERO
	var sc := float(win.x) / visible.x
	var a := DisplayServer.get_display_safe_area()
	# On desktop the reported area is the whole display, not our window: ignore it.
	if a.end.x > win.x or a.end.y > win.y or a.position.x < 0 or a.position.y < 0:
		return Vector4.ZERO
	return Vector4(
		maxf(0.0, a.position.x / sc),
		maxf(0.0, a.position.y / sc),
		maxf(0.0, (win.x - a.end.x) / sc),
		maxf(0.0, (win.y - a.end.y) / sc)
	)
