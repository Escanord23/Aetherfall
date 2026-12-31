class_name UiSafe
extends RefCounted
## Stage 45: display safe-area insets for the 2D UI.
## Android phones can have a camera cutout, a notch or rounded corners. The
## window is full screen there, so the difference between the display safe area
## and the screen is a real inset. Values are converted from pixels to the 2D
## UI units of the stretch mode ("canvas_items"). On desktop, or in a window,
## the insets are zero.

const MAX_FRAC := 0.15

static func zero() -> Dictionary:
	return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}

## insets from explicit rectangles. `vp` is the logical 2D size, `win` the window
## size in pixels, `scr` the screen size in pixels, `safe` the safe-area rect in
## screen pixels relative to the screen origin.
static func insets(vp: Vector2, win: Vector2i, scr: Vector2i, safe: Rect2i) -> Dictionary:
	if vp.x < 1.0 or vp.y < 1.0 or win.x <= 0 or win.y <= 0 or scr.x <= 0 or scr.y <= 0:
		return zero()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return zero()
	# only a full-screen window can be under a cutout
	if absi(win.x - scr.x) > 2 or absi(win.y - scr.y) > 2:
		return zero()
	var k: float = vp.x / float(win.x)
	var l: float = maxf(0.0, float(safe.position.x) * k)
	var t: float = maxf(0.0, float(safe.position.y) * k)
	var r: float = maxf(0.0, float(scr.x - safe.end.x) * k)
	var b: float = maxf(0.0, float(scr.y - safe.end.y) * k)
	var mx: float = vp.x * MAX_FRAC
	var my: float = vp.y * MAX_FRAC
	return {"left": minf(l, mx), "top": minf(t, my), "right": minf(r, mx), "bottom": minf(b, my)}

## insets from the live display. Returns zero on desktop and in windowed mode.
static func current(vp: Vector2) -> Dictionary:
	var win := DisplayServer.window_get_size()
	var scr := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	return insets(vp, win, scr, safe)
