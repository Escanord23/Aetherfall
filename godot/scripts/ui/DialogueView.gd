extends Control
## Stage 38: cinematic visual-novel style dialogue view for MYRAVEL.
## A large burgundy panel along the bottom with gold ornamental borders, floral
## corner flourishes, a central crest and a subtle patterned background. Large
## illustrated character portraits sit on the right, drawn by PortraitArt for
## Ayla, Elder Maren, Tobin, Pip, Warden Hask, Archivist Sera, Ashe, Orsolo Vane,
## the Ashen Warden and a generic traveller for future NPCs.
##
## Tap once to reveal the complete text, tap again to advance. Player choices
## appear above the panel once the prompt is fully shown. Menu.gd keeps the text
## list in menu.vbox in sync for the tests; this view is the visible presentation.

const GOLD := Color(0.86, 0.68, 0.32)
const GOLD_L := Color(0.98, 0.86, 0.56)
const GOLD_D := Color(0.50, 0.37, 0.16)
const BURG := Color(0.27, 0.06, 0.11)
const BURG_D := Color(0.17, 0.035, 0.07)
const BURG_L := Color(0.40, 0.10, 0.16)
const CREAM := Color(0.98, 0.93, 0.82)

var menu = null
var active := false
var closing := false
var speaker := ""
var chapter := ""
var char_id := ""
var expr := "neutral"
var accent := Color(0, 0, 0, 0)
var pages: Array = []
var choices: Array = []
var page := 0
var shown := 0.0
var charset := 44.0
var on_done: Callable
var stay_open := false
var _close_menu := false
var _waiting_choice := false
var _t := 0.0
var _fade := 0.0
var _time := 0.0
var _tick_at := 0.0
var _wrap_cache: Dictionary = {}
var _max_lines := 1
var _choice_rects: Array = []
var _choice_hover := -1
var _p_tx := 0.0
var _p_tall := false
# Stage 45: safe-area insets and the available panel area (2D UI units)
var _sl := 0.0
var _st := 0.0
var _sr := 0.0
var _sb := 0.0
var safe_override = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	focus_mode = Control.FOCUS_NONE
	resized.connect(_on_resized)

func _on_resized() -> void:
	_wrap_cache.clear()
	_wrap_all()
	queue_redraw()

func open(p_speaker: String, p_lines: Array, p_done: Callable, p_char: String, p_expr: String, p_chapter: String = "", p_accent: Color = Color(0, 0, 0, 0), keep_open: bool = false, p_choices: Array = []) -> void:
	speaker = p_speaker
	chapter = p_chapter
	char_id = p_char
	accent = p_accent
	stay_open = keep_open
	on_done = p_done
	pages = []
	_wrap_cache.clear()
	for l in p_lines:
		pages.append(str(l))
	if pages.is_empty():
		pages.append("")
	page = 0
	shown = 0.0
	_t = 0.0
	_fade = 0.0
	closing = false
	active = true
	_close_menu = false
	_choice_hover = -1
	choices = []
	for o in p_choices:
		choices.append({"label": str(o[0]), "cb": o[1]})
	_waiting_choice = not choices.is_empty()
	var joined := ""
	for l in pages:
		joined += str(l) + " "
	if p_expr != "":
		expr = PortraitArt.resolve_expr(p_expr)
	elif char_id != "":
		expr = PortraitArt.expr_from_text(char_id, joined)
	else:
		expr = "neutral"
	visible = true
	_wrap_all()
	Sfx.play("dlg_open")
	queue_redraw()

func hide_now() -> void:
	active = false
	closing = false
	visible = false
	stay_open = false
	choices = []
	on_done = Callable()
	_choice_rects.clear()
	_waiting_choice = false

func text_complete() -> bool:
	return shown >= float(cur_text().length())

func cur_text() -> String:
	if page < 0 or page >= pages.size():
		return ""
	return str(pages[page])

func choices_visible() -> bool:
	if _waiting_choice and text_complete() and not closing:
		_refresh_choice_rects()
		return true
	return false

func _choice_layout() -> Array:
	var out: Array = []
	var n: int = choices.size()
	if n <= 0:
		return out
	var m := _metrics()
	var H := float(m["h"])
	var u := float(m["u"])
	var pw := float(m["pw"])
	var ph := float(m["ph"])
	var px := float(m["px"])
	var py := float(m["py"])
	var tall := bool(m["tall"])
	var panel := Rect2(px, py, pw, ph)
	# Stage 45: larger touch targets and text, especially on tall phone screens
	var cfs: int = max(14, int(round((23.0 if tall else 20.0) * u)))
	var bw: float = pw * (0.90 if tall else 0.52)
	var bh: float = maxf((46.0 if tall else 34.0) * u, float(cfs) + (22.0 if tall else 16.0) * u)
	var gap: float = (8.0 if tall else 7.0) * u
	# Stage 45: on very short screens five large choices can be taller than the free
	# space above the panel; squeeze the button height (never below the font) so
	# the list still clears the nameplate instead of covering the panel.
	var avail: float = panel.position.y - H * 0.12 - 8.0 * u
	var total: float = float(n) * bh + float(n - 1) * gap
	if total > avail and n > 0:
		bh = maxf(float(cfs) + 6.0, (avail - float(n - 1) * gap) / float(n))
		total = float(n) * bh + float(n - 1) * gap
	var x: float = px + pw * 0.05
	# tall: a little more air below the list so its plate never covers the nameplate
	var y: float = panel.position.y - total - (24.0 if tall else 16.0) * u
	if y < H * 0.12:
		y = maxf(H * 0.12, panel.position.y - total - 8.0 * u)
	for i in n:
		out.append(Rect2(x, y + float(i) * (bh + gap), bw, bh))
	return out

func _refresh_choice_rects() -> void:
	_choice_rects = _choice_layout()

# Test / accessibility helper: the current choice rectangles in screen space.
func choice_rects() -> Array:
	if choices_visible():
		_refresh_choice_rects()
	return _choice_rects.duplicate()

func pick_choice(i: int) -> void:
	if not choices_visible():
		return
	if i < 0 or i >= choices.size():
		return
	var cb: Callable = choices[i].get("cb", Callable())
	Sfx.play("dlg_choice")
	hide_now()
	if menu != null:
		menu.close()
	if cb.is_valid():
		cb.call()

# One tap: reveal the full text first, then advance (or pick a choice).
func tap(pos: Vector2) -> void:
	if not active or closing:
		return
	if choices_visible():
		for i in _choice_rects.size():
			var r: Rect2 = _choice_rects[i]
			if r.has_point(pos):
				pick_choice(i)
				return
		return
	if not text_complete():
		shown = float(cur_text().length())
		Sfx.play("dlg_advance")
		queue_redraw()
		return
	if page < pages.size() - 1:
		page += 1
		shown = 0.0
		Sfx.play("dlg_advance")
		queue_redraw()
		return
	_complete()

func _complete() -> void:
	if _waiting_choice:
		return
	var cb := on_done
	on_done = Callable()
	if stay_open or not cb.is_valid():
		# smooth closing animation, then close (or reveal the ending screen)
		_close_menu = not stay_open
		closing = true
		_fade = 0.0
		Sfx.play("dlg_close")
		return
	active = false
	closing = false
	visible = false
	choices = []
	if menu != null:
		menu.close()
	if cb.is_valid():
		cb.call()

func _end_close() -> void:
	var close_menu := _close_menu
	_close_menu = false
	visible = false
	active = false
	closing = false
	choices = []
	if close_menu and menu != null:
		menu.close()
	elif stay_open and menu != null:
		stay_open = false
		if menu.has_method("_after_ending_cine"):
			menu._after_ending_cine()

func _process(delta: float) -> void:
	if not active and not closing:
		_set_alpha(1.0)
		return
	_time += delta
	if closing:
		_fade = minf(1.0, _fade + delta / 0.14)
		_set_alpha(1.0 - _fade)
		if _fade >= 1.0:
			_end_close()
		queue_redraw()
		return
	if _t < 1.0:
		_t = minf(1.0, _t + delta / 0.18)
	_set_alpha(maxf(0.0, _t))
	queue_redraw()
	var txt := cur_text()
	if shown < float(txt.length()):
		shown = minf(float(txt.length()), shown + delta * charset)
		if _time > _tick_at:
			_tick_at = _time + 0.055
			Sfx.play("dlg_text")

func _set_alpha(a: float) -> void:
	modulate = Color(1, 1, 1, a)

func _gui_input(event: InputEvent) -> void:
	if not active or closing:
		return
	if event is InputEventScreenTouch and event.pressed:
		accept_event()
		tap(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		tap(event.position)
	elif event is InputEventMouseMotion:
		if choices_visible():
			_refresh_choice_rects()
			var h := -1
			for i in _choice_rects.size():
				if (_choice_rects[i] as Rect2).has_point(event.position):
					h = i
			if h != _choice_hover:
				_choice_hover = h
				queue_redraw()

# ------------------------------------------------------------------ text layout
func _metrics() -> Dictionary:
	var w: float = maxf(size.x, 1.0)
	var h: float = maxf(size.y, 1.0)
	var tall: bool = w < h * 0.92
	# Stage 45: keep the panel and the choices inside the display safe area
	if safe_override is Dictionary:
		_sl = float(safe_override.get("left", 0.0))
		_st = float(safe_override.get("top", 0.0))
		_sr = float(safe_override.get("right", 0.0))
		_sb = float(safe_override.get("bottom", 0.0))
	else:
		var si: Dictionary = UiSafe.current(Vector2(w, h))
		_sl = float(si["left"])
		_st = float(si["top"])
		_sr = float(si["right"])
		_sb = float(si["bottom"])
	var aw: float = maxf(w - _sl - _sr, 1.0)
	var u: float = 0.667
	var pw: float = aw * 0.965
	var tw: float = pw * 0.52
	var base_ph: float = maxf(h * 0.29, 104.0 * u)
	if tall:
		u = clampf(w / 760.0, 0.55, 2.2)
		pw = aw * 0.96
		tw = pw * 0.90
		base_ph = h * 0.25
	else:
		u = clampf(minf(w / 960.0, h / 540.0), 0.55, 3.0)
		pw = aw * 0.965
		# keep the text clear of the portrait on the right
		tw = pw * 0.52
		base_ph = maxf(h * 0.29, 104.0 * u)
	# Stage 45: slightly larger body text with more line spacing for phone screens
	var fs: int = int(round((21.0 if tall else 19.0) * u))
	var lh: int = int(round(float(fs) * 1.40))
	var top_pad: float = 40.0 * u
	var bottom_pad: float = 48.0 * u
	var max_lines: int = maxi(1, _max_lines)
	var ph: float = maxf(base_ph, top_pad + float(max_lines) * float(lh) + bottom_pad)
	if tall:
		ph = minf(ph, h * 0.46)
	else:
		ph = minf(ph, h * 0.58)
	var px: float = _sl + (w - _sl - _sr - pw) * 0.5
	var py: float = h - _sb - ph - h * 0.022
	return {"w": w, "h": h, "tall": tall, "u": u, "pw": pw, "ph": ph, "px": px, "py": py, "tw": tw, "fs": fs, "lh": lh, "top_pad": top_pad, "sl": _sl, "st": _st, "sr": _sr, "sb": _sb}

func _wrap_all() -> void:
	_max_lines = 1
	if not is_inside_tree():
		return
	var m := _metrics()
	var font: Font = get_theme_default_font()
	if font == null:
		return
	for i in pages.size():
		var key := str(i) + "|" + str(int(m["tw"])) + "|" + str(int(m["fs"]))
		if not _wrap_cache.has(key):
			_wrap_cache[key] = _wrap_text(str(pages[i]), font, int(m["fs"]), float(m["tw"]))
		_max_lines = maxi(_max_lines, (_wrap_cache[key] as Array).size())

func _wrap_text(text: String, font: Font, fs: int, width: float) -> Array:
	var out: Array = []
	var paras := text.split("\n")
	var pos := 0
	for para in paras:
		var words := para.split(" ")
		var line := ""
		var line_start := pos
		var cur := pos
		for w in words:
			var wl: int = w.length()
			if line != "" and font.get_string_size(line + " " + w, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x > width:
				out.append({"s": line, "start": line_start})
				line_start = cur
				line = w
			else:
				line = w if line == "" else line + " " + w
			cur += wl + 1
		out.append({"s": line, "start": line_start})
		pos = cur
	return out

func _wrapped_for_page() -> Array:
	var m := _metrics()
	var key := str(page) + "|" + str(int(m["tw"])) + "|" + str(int(m["fs"]))
	if not _wrap_cache.has(key):
		var font: Font = get_theme_default_font()
		if font == null:
			return []
		_wrap_cache[key] = _wrap_text(cur_text(), font, int(m["fs"]), float(m["tw"]))
	return _wrap_cache[key]

# ------------------------------------------------------------------ paint helpers
func _rr(r: Rect2, fill: Color, rad: int, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.set_corner_radius_all(rad)
	if bw > 0:
		sb.border_color = border
		sb.set_border_width_all(bw)
	draw_style_box(sb, r)

func _poly(pts: Array, col: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		var v: Vector2 = p
		arr.append(v)
	draw_colored_polygon(arr, col)

func _diamond(c: Vector2, r: float, col: Color) -> void:
	_poly([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)], col)

func _txt(pos: Vector2, s: String, fs: int, col: Color, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, bold: bool = false, shadow: bool = true) -> void:
	var f: Font = get_theme_default_font()
	if f == null:
		return
	if shadow:
		draw_string(f, pos + Vector2(0.0, 1.5), s, align, width, fs, Color(0.06, 0.02, 0.03, 0.85))
	draw_string(f, pos, s, align, width, fs, col)
	if bold:
		draw_string(f, pos + Vector2(0.8, 0.0), s, align, width, fs, col)

func _text_w(s: String, fs: int) -> float:
	var f: Font = get_theme_default_font()
	if f == null:
		return 0.0
	return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fs).x

# ------------------------------------------------------------------ draw
func _draw() -> void:
	if not visible or size.x < 8.0 or size.y < 8.0:
		return
	var m := _metrics()
	var font: Font = get_theme_default_font()
	if font == null:
		return
	var W := float(m["w"])
	var H := float(m["h"])
	var u := float(m["u"])
	var tall := bool(m["tall"])
	var pw := float(m["pw"])
	var ph := float(m["ph"])
	var px := float(m["px"])
	var py := float(m["py"])
	var tw := float(m["tw"])
	var fs := int(m["fs"])
	var lh := int(m["lh"])
	var sr := float(m["sr"])
	var st := float(m["st"])
	_p_tall = tall
	_p_tx = px + W * (0.045 if tall else 0.030)
	var anim: float = (1.0 - _fade) if closing else _t
	anim = clampf(anim, 0.0, 1.0)
	var ease_k: float = 1.0 - (1.0 - anim) * (1.0 - anim)
	var slide: float = (1.0 - ease_k) * 30.0 * u

	# dim the world behind the conversation
	draw_rect(Rect2(0.0, 0.0, W, H), Color(0.03, 0.015, 0.03, 0.50 * ease_k))

	# portrait on the right (it rises from behind the panel)
	if char_id != "":
		var p_rect := _portrait_rect(W, H, px, py, pw, ph, tall, sr)
		var ps: float = minf(float(p_rect.size.x) / 340.0, float(p_rect.size.y) / 440.0)
		var po := Vector2(p_rect.position.x + float(p_rect.size.x) * 0.5, p_rect.end.y) + Vector2((1.0 - ease_k) * 36.0 * u, 0.0)
		# Stage 45: a soft, dark vignette plate behind the portrait so the figure
		# separates from bright grass, water and fire alike.
		draw_circle(po + Vector2(0.0, -150.0 * ps), 188.0 * ps, Color(0.09, 0.03, 0.05, 0.16 * ease_k))
		PortraitArt.draw_bust(self, po, ps, char_id, expr, accent)
	else:
		_draw_narration_emblem(_portrait_rect(W, H, px, py, pw, ph, tall, sr), u, ease_k)
	# warm glow between the portrait and the panel
	var g_c := Vector2(px + pw - 120.0 * u, py)
	draw_circle(g_c, 150.0 * u, Color(0.98, 0.74, 0.36, 0.035))

	# chapter banner at the top
	if chapter != "":
		_draw_chapter(W, H, u, ease_k, st)

	# the burgundy panel
	var panel := Rect2(px, py + slide, pw, ph)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(BURG.r, BURG.g, BURG.b, 0.965)
	sb.set_corner_radius_all(int(round(10.0 * u)))
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	sb.shadow_size = int(round(9.0 * u))
	sb.shadow_offset = Vector2(0.0, 4.0 * u)
	draw_style_box(sb, panel)
	# subtle pattern: damask diamonds and soft inner bands
	draw_rect(Rect2(panel.position.x + 8.0 * u, panel.position.y + 8.0 * u, pw - 16.0 * u, 26.0 * u), Color(0.92, 0.72, 0.36, 0.055))
	draw_rect(Rect2(panel.position.x + 8.0 * u, panel.end.y - 30.0 * u, pw - 16.0 * u, 22.0 * u), Color(0.08, 0.01, 0.03, 0.30))
	var step := 34.0 * u
	var rows := int(ph / step) + 2
	var cols := int(pw / step) + 2
	for ry in rows:
		for cx in cols:
			var ox: float = panel.position.x + (float(cx) + (0.5 if ry % 2 == 1 else 0.0)) * step
			var oy: float = panel.position.y + 14.0 * u + float(ry) * step * 0.72
			if ox < panel.position.x + 16.0 * u or ox > panel.end.x - 16.0 * u or oy < panel.position.y + 20.0 * u or oy > panel.end.y - 18.0 * u:
				continue
			_diamond(Vector2(ox, oy), 4.6 * u, Color(0.96, 0.80, 0.48, 0.045))
			draw_circle(Vector2(ox, oy), 1.2 * u, Color(0.96, 0.80, 0.48, 0.075))
	# gold double border
	_rr(panel.grow(-2.0 * u), Color(0, 0, 0, 0), int(round(9.0 * u)), GOLD, int(max(2, round(2.6 * u))))
	_rr(panel.grow(-8.0 * u), Color(0, 0, 0, 0), int(round(6.0 * u)), Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.9), int(max(1, round(1.2 * u))))
	# top gold rule with a small diamond
	draw_line(Vector2(panel.position.x + 34.0 * u, panel.position.y + 12.0 * u), Vector2(panel.position.x + pw * 0.34, panel.position.y + 12.0 * u), Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.55), maxf(1.0, 1.2 * u), true)
	draw_line(Vector2(panel.position.x + pw * 0.66, panel.position.y + 12.0 * u), Vector2(panel.end.x - 34.0 * u, panel.position.y + 12.0 * u), Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.55), maxf(1.0, 1.2 * u), true)
	_diamond(Vector2(panel.position.x + pw * 0.34, panel.position.y + 12.0 * u), 3.4 * u, GOLD)
	_diamond(Vector2(panel.position.x + pw * 0.66, panel.position.y + 12.0 * u), 3.4 * u, GOLD)
	# floral corner flourishes
	_draw_flourish(Vector2(panel.position.x + 10.0 * u, panel.position.y + 10.0 * u), 1.0, 1.0, u)
	_draw_flourish(Vector2(panel.end.x - 10.0 * u, panel.position.y + 10.0 * u), -1.0, 1.0, u)
	_draw_flourish(Vector2(panel.position.x + 10.0 * u, panel.end.y - 10.0 * u), 1.0, -1.0, u)
	_draw_flourish(Vector2(panel.end.x - 10.0 * u, panel.end.y - 10.0 * u), -1.0, -1.0, u)
	# central ornamental crest on the top edge
	_draw_crest(Vector2(W * 0.5, panel.position.y), 19.0 * u)

	# nameplate
	if speaker != "":
		var nfs: int = max(12, int(round(22.0 * u)))
		var nw: float = _text_w(speaker, nfs) + 46.0 * u
		nw = minf(nw, pw - 48.0 * u)
		var nplate := Rect2(panel.position.x + 54.0 * u, panel.position.y - 15.0 * u, minf(nw, pw - 72.0 * u), 32.0 * u)
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(BURG_D.r, BURG_D.g, BURG_D.b, 0.98)
		nsb.set_corner_radius_all(int(round(7.0 * u)))
		nsb.border_color = GOLD
		nsb.set_border_width_all(int(max(1, round(2.0 * u))))
		draw_style_box(nsb, nplate)
		_diamond(Vector2(nplate.position.x + 14.0 * u, nplate.position.y + 16.0 * u), 4.0 * u, GOLD_L)
		draw_line(Vector2(nplate.end.x - 16.0 * u, nplate.position.y + 8.0 * u), Vector2(nplate.end.x - 16.0 * u, nplate.end.y - 8.0 * u), Color(GOLD.r, GOLD.g, GOLD.b, 0.6), maxf(1.0, 1.2 * u), true)
		_txt(Vector2(nplate.position.x + 26.0 * u, nplate.position.y + 22.5 * u), speaker, nfs, GOLD_L, HORIZONTAL_ALIGNMENT_LEFT, -1.0, true)

	# body text (typewriter)
	var lines := _wrapped_for_page()
	var text_top := panel.position.y + float(m["top_pad"])
	var visible_n: int = int(floor(shown))
	for i in lines.size():
		var ld: Dictionary = lines[i]
		var full := str(ld["s"])
		var start := int(ld["start"])
		var cnt: int = clampi(visible_n - start, 0, full.length())
		if cnt <= 0:
			continue
		var y := text_top + float(i + 1) * float(lh)
		draw_string(font, Vector2(_p_tx + 1.0 * u, y + 1.5 * u), full.substr(0, cnt), HORIZONTAL_ALIGNMENT_LEFT, tw, fs, Color(0.05, 0.015, 0.03, 0.8))
		draw_string(font, Vector2(_p_tx, y), full.substr(0, cnt), HORIZONTAL_ALIGNMENT_LEFT, tw, fs, CREAM)

	# continuation marker (blinking gold diamond) when the page is fully shown
	if text_complete() and not closing and not _waiting_choice:
		var pulse: float = 0.55 + 0.45 * sin(_time * 5.0)
		var mc := Vector2(panel.end.x - 34.0 * u, panel.end.y - 24.0 * u)
		_diamond(mc, 7.5 * u, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, pulse))
		_diamond(mc, 3.4 * u, Color(1.0, 0.97, 0.86, 0.95))
		draw_line(Vector2(mc.x - 12.0 * u, mc.y), Vector2(mc.x - 20.0 * u, mc.y), Color(GOLD.r, GOLD.g, GOLD.b, 0.6 * pulse), maxf(1.0, 1.4 * u), true)
		draw_line(Vector2(mc.x + 12.0 * u, mc.y), Vector2(mc.x + 20.0 * u, mc.y), Color(GOLD.r, GOLD.g, GOLD.b, 0.6 * pulse), maxf(1.0, 1.4 * u), true)

	# player choices above the panel
	if choices_visible():
		_refresh_choice_rects()
		_draw_choices(W, H, u, panel)
	else:
		_choice_rects.clear()

func _portrait_rect(W: float, H: float, px: float, py: float, pw: float, ph: float, tall: bool, sr: float = 0.0) -> Rect2:
	# Stage 45: the portrait stays inside the right safe inset and is sized so the
	# head, shoulders and the held prop are visible on wide, 16:9, 4:3 and tall screens.
	var inset: float = minf(sr, W * 0.08)
	if tall:
		var pr_w: float = (W - inset) * 0.52
		var bottom: float = py + ph * 0.08
		var height: float = minf(H * 0.42, bottom - H * 0.05)
		return Rect2(W - inset - pr_w, bottom - height, pr_w, height)
	var pr_w2: float = minf(H * 0.70, W * 0.42)
	var bottom2: float = py + ph * 0.22
	var height2: float = bottom2 - H * 0.025
	return Rect2(W - inset - pr_w2, bottom2 - height2, pr_w2, height2)

func _draw_chapter(W: float, H: float, u: float, k: float, st: float = 0.0) -> void:
	var cfs: int = max(13, int(round(25.0 * u)))
	var cx: float = W * 0.5
	var max_w: float = W * 0.92 - 92.0 * u
	if char_id != "" and not _p_tall:
		# keep the banner clear of the portrait on the right
		var pr_w: float = minf(H * 0.70, W * 0.42)
		var region_l: float = W * 0.04
		var region_r: float = W - pr_w - 16.0 * u
		cx = (region_l + region_r) * 0.5
		max_w = region_r - region_l - 92.0 * u
	var tw := _text_w(chapter, cfs)
	while tw > max_w and cfs > 11:
		cfs -= 1
		tw = _text_w(chapter, cfs)
	var y: float = H * (0.085 if _p_tall else 0.195) + st + (1.0 - k) * -12.0 * u
	var c := Vector2(cx, y)
	# soft dark plate behind the banner so it stays readable over bright grass
	_rr(Rect2(c.x - tw * 0.5 - 46.0 * u, c.y - 24.0 * u, tw + 92.0 * u, 44.0 * u), Color(0.10, 0.02, 0.04, 0.74 * k), int(round(8.0 * u)), Color(GOLD.r, GOLD.g, GOLD.b, 0.75 * k), int(max(1, round(1.6 * u))))
	_diamond(Vector2(c.x - tw * 0.5 - 22.0 * u, c.y - 2.0 * u), 6.0 * u, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, k))
	_diamond(Vector2(c.x + tw * 0.5 + 22.0 * u, c.y - 2.0 * u), 6.0 * u, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, k))
	draw_line(Vector2(c.x - tw * 0.5 - 12.0 * u, c.y - 2.0 * u), Vector2(c.x - tw * 0.5 - 2.0 * u, c.y - 2.0 * u), Color(GOLD.r, GOLD.g, GOLD.b, 0.8 * k), maxf(1.0, 1.6 * u), true)
	draw_line(Vector2(c.x + tw * 0.5 + 2.0 * u, c.y - 2.0 * u), Vector2(c.x + tw * 0.5 + 12.0 * u, c.y - 2.0 * u), Color(GOLD.r, GOLD.g, GOLD.b, 0.8 * k), maxf(1.0, 1.6 * u), true)
	draw_string(get_theme_default_font(), Vector2(c.x - tw * 0.5 + 1.0, c.y + 1.5), chapter, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cfs, Color(0.06, 0.02, 0.03, 0.9 * k))
	draw_string(get_theme_default_font(), Vector2(c.x - tw * 0.5, c.y), chapter, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cfs, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, k))
	draw_string(get_theme_default_font(), Vector2(c.x - tw * 0.5 + 0.8, c.y), chapter, HORIZONTAL_ALIGNMENT_LEFT, -1.0, cfs, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, k))

func _draw_narration_emblem(r: Rect2, u: float, k: float) -> void:
	# Stage 45: a refined compass-rose crest instead of the oversized star.
	var rad: float = minf(r.size.x, r.size.y) * 0.20
	var c := Vector2(r.get_center().x, r.position.y + r.size.y * 0.62)
	var gold := Color(GOLD.r, GOLD.g, GOLD.b, 0.80 * k)
	var gl := Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.92 * k)
	draw_circle(c, rad * 1.75, Color(0.98, 0.78, 0.40, 0.05 * k))
	draw_arc(c, rad * 1.42, 0.0, TAU, 56, Color(GOLD.r, GOLD.g, GOLD.b, 0.45 * k), maxf(1.2, 1.6 * u), true)
	draw_arc(c, rad * 1.22, 0.0, TAU, 56, Color(GOLD.r, GOLD.g, GOLD.b, 0.30 * k), maxf(1.0, 1.2 * u), true)
	# leaf tips outside the ring at the four cardinal points
	for i in 4:
		var a: float = PI * 0.5 * float(i)
		var dir := Vector2(cos(a), sin(a))
		var base_a := c + dir * rad * 1.42
		var tip := c + dir * rad * 1.74
		var side := Vector2(-dir.y, dir.x) * rad * 0.14
		draw_colored_polygon(PackedVector2Array([base_a + side, tip, base_a - side]), gold)
	# 8-point compass star: long cardinal points, short diagonal points
	for i in 8:
		var a2: float = -PI * 0.5 + float(i) * PI * 0.25
		var outer: float = rad * (1.0 if i % 2 == 0 else 0.62)
		var inner: float = rad * 0.26
		var v := Vector2(cos(a2), sin(a2))
		var n := Vector2(-v.y, v.x)
		draw_colored_polygon(PackedVector2Array([c + v * outer, c + n * inner, c - v * inner, c - n * inner]), gl if i % 2 == 0 else gold)
	# inner ring and centre gem
	draw_arc(c, rad * 0.44, 0.0, TAU, 36, Color(GOLD_D.r, GOLD_D.g, GOLD_D.b, 0.9 * k), maxf(1.2, 1.8 * u), true)
	draw_circle(c, rad * 0.20, gl)
	draw_circle(c, rad * 0.09, Color(1.0, 0.98, 0.90, k))

func _draw_crest(c: Vector2, r: float) -> void:
	# wing leaves either side
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var a0: float = (-0.55 - 0.28 * float(i)) if side > 0 else (PI + 0.55 + 0.28 * float(i))
			var p0 := c + Vector2(cos(a0), sin(a0) * 0.75) * (r * 0.9)
			var p1 := c + Vector2(cos(a0), sin(a0) * 0.75) * (r * (1.85 + 0.34 * float(i)))
			draw_line(p0, p1, Color(GOLD.r, GOLD.g, GOLD.b, 0.9), maxf(1.6, r * 0.14), true)
			draw_circle(p1, r * 0.15, GOLD_L)
	draw_circle(c, r * 1.10, BURG_D)
	draw_arc(c, r * 1.10, 0.0, TAU, 30, GOLD, maxf(2.0, r * 0.16), true)
	draw_arc(c, r * 0.82, 0.0, TAU, 26, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.75), maxf(1.0, r * 0.08), true)
	# four-point star gem in the middle
	var pts := PackedVector2Array()
	for i in 8:
		var a: float = -PI * 0.5 + float(i) * PI * 0.25
		var rr: float = r * 0.68 if i % 2 == 0 else r * 0.24
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, GOLD_L)
	draw_circle(c, r * 0.16, Color(1.0, 0.98, 0.90))
	draw_circle(c + Vector2(0.0, -r * 0.42), r * 0.09, Color(1.0, 0.92, 0.70))

func _draw_flourish(corner: Vector2, sx: float, sy: float, u: float) -> void:
	# curling gold stem with leaves and a small blossom in each panel corner
	var col := Color(GOLD.r, GOLD.g, GOLD.b, 0.95)
	var col_l := Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.9)
	var p := func(x: float, y: float) -> Vector2:
		return corner + Vector2(x * sx, y * sy) * u
	draw_line(p.call(4.0, 4.0), p.call(26.0, 6.0), col, maxf(1.4, 2.0 * u), true)
	draw_line(p.call(4.0, 4.0), p.call(6.0, 26.0), col, maxf(1.4, 2.0 * u), true)
	draw_arc(p.call(26.0, 18.0), 10.0 * u, PI * 1.2, PI * 2.5, 12, col, maxf(1.2, 1.7 * u), true)
	draw_arc(p.call(18.0, 26.0), 10.0 * u, PI * 1.5, PI * 2.8, 12, col, maxf(1.2, 1.7 * u), true)
	for i in 3:
		var a: float = PI * (0.10 + 0.22 * float(i))
		var lp: Vector2 = corner + Vector2(cos(a) * 6.0 * sx, sin(a) * 6.0 * sy) * u
		var tip: Vector2 = corner + Vector2(cos(a - 0.12) * (17.0 + 5.0 * float(i)) * sx, sin(a - 0.12) * (17.0 + 5.0 * float(i)) * sy) * u
		draw_line(lp, tip, col_l, maxf(1.2, 1.5 * u), true)
		draw_circle(lp + (tip - lp) * 0.55, 2.4 * u, col_l)
	# blossom dots
	draw_circle(p.call(34.0, 30.0), 2.8 * u, col_l)
	draw_circle(p.call(42.0, 40.0), 1.9 * u, col)
	draw_circle(p.call(40.0, 24.0), 1.9 * u, col)

func _draw_choices(_W: float, _H: float, u: float, panel: Rect2) -> void:
	var n: int = choices.size()
	if n <= 0:
		return
	var cfs: int = max(14, int(round((23.0 if _p_tall else 20.0) * u)))
	var bw: float = panel.size.x * (0.90 if _p_tall else 0.52)
	# Stage 45: on tall screens the choice list spans the width and sits over the
	# portrait, so a burgundy plate keeps every label clear and readable.
	if _p_tall and not _choice_rects.is_empty():
		var u_min: Vector2 = (_choice_rects[0] as Rect2).position
		var u_max: Vector2 = (_choice_rects[_choice_rects.size() - 1] as Rect2).end
		var plate := Rect2(u_min - Vector2(10.0, 8.0) * u, (u_max - u_min) + Vector2(20.0, 16.0) * u)
		_rr(plate, Color(BURG_D.r, BURG_D.g, BURG_D.b, 0.80), int(round(11.0 * u)), Color(GOLD.r, GOLD.g, GOLD.b, 0.7), int(max(1, round(1.6 * u))))
		for k in 4:
			_diamond(Vector2(plate.position.x + 6.0 * u, plate.position.y + 14.0 * u + k * 14.0 * u), 3.0 * u, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.55))
			_diamond(Vector2(plate.end.x - 6.0 * u, plate.position.y + 14.0 * u + k * 14.0 * u), 3.0 * u, Color(GOLD_L.r, GOLD_L.g, GOLD_L.b, 0.55))
	for i in n:
		if i >= _choice_rects.size():
			break
		var r: Rect2 = _choice_rects[i]
		var hovered: bool = i == _choice_hover
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.33, 0.08, 0.13, 0.95) if hovered else Color(0.22, 0.05, 0.09, 0.93)
		sb.set_corner_radius_all(int(round(7.0 * u)))
		sb.border_color = GOLD_L if hovered else GOLD
		sb.set_border_width_all(int(max(1, round((2.2 if hovered else 1.6) * u))))
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = int(round(4.0 * u))
		sb.shadow_offset = Vector2(0.0, 2.0 * u)
		draw_style_box(sb, r)
		_diamond(Vector2(r.position.x + 16.0 * u, r.get_center().y), 5.0 * u, GOLD_L if hovered else GOLD)
		var label := str(choices[i]["label"])
		var lfs: int = cfs
		while lfs > 10 and _text_w(label, lfs) > bw - 44.0 * u:
			lfs -= 1
		_txt(Vector2(r.position.x + 30.0 * u, r.get_center().y + float(lfs) * 0.34), label, lfs, CREAM if not hovered else Color(1.0, 0.97, 0.88), HORIZONTAL_ALIGNMENT_LEFT, -1.0, hovered)
		draw_line(Vector2(r.position.x + 30.0 * u, r.end.y - 4.0 * u), Vector2(r.end.x - 14.0 * u, r.end.y - 4.0 * u), Color(GOLD.r, GOLD.g, GOLD.b, 0.28), maxf(1.0, 1.0 * u), true)
