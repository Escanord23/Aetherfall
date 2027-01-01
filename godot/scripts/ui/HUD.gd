extends CanvasLayer
## HUD: health/energy bars with numbers, element emblem, level + XP, gold, prompt,
## toasts, area banner, wave banner, boss bar, cast label, flash and the defeated
## overlay. Layout is anchored to the visible viewport so it stays usable on any
## screen shape. All readouts sit on a rounded status panel so they stay legible
## over bright grass, snow and fire alike.

var world = null
var hp_bar: ProgressBar
var en_bar: ProgressBar
var hp_text: Label
var en_text: Label
var el_label: Label
var lv_label: Label
var xp_bar: ProgressBar
var gold_label: Label
var prompt_label: Label
var toast_label: Label
var toast_timer := 0.0
var wave_label: Label
var wave_timer := 0.0
var boss_bar: ProgressBar
var boss_label: Label
var boss_node = null
var cast_label: Label
var cast_timer := 0.0
var flash_rect: ColorRect
var nav_buttons: Array = []
var nav_icons: Array = []
var _root: Control
var _status_panel: Panel
var _el_dot: Panel
var _gold_dot: Panel
var area_label: Label
var area_timer := 0.0
var death_overlay: ColorRect
var death_title: Label
var death_hint: Label
var retry_button: Button
# Stage 45: safe-area insets (camera cutout / rounded corners) in 2D UI units
var safe := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
var safe_override = null
var cinematic := false

func _ready() -> void:
	layer = 18
	_build()
	_layout()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout):
		vp.size_changed.connect(_layout)

func _panel_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	return sb

func _style_bar(bar: ProgressBar, fill: Color, bg: Color) -> void:
	bar.show_percentage = false
	var back := StyleBoxFlat.new()
	back.bg_color = bg
	back.set_corner_radius_all(5)
	back.border_color = Color(0, 0, 0, 0.85)
	back.set_border_width_all(1)
	var f := StyleBoxFlat.new()
	f.bg_color = fill
	f.set_corner_radius_all(5)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", f)

func _mk_label(txt: String, size: int, col: Color = Color.WHITE, outline: int = 2) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	return l

func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(flash_rect)

	# top-left status panel: HP, energy, emblem, level, XP, gold
	_status_panel = Panel.new()
	_status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.06, 0.11, 0.72), Color(0.55, 0.6, 0.85, 0.45), 10))
	_root.add_child(_status_panel)

	hp_bar = ProgressBar.new()
	hp_bar.max_value = 100
	hp_bar.value = 100
	_style_bar(hp_bar, Color(0.88, 0.26, 0.31), Color(0.12, 0.07, 0.1, 0.92))
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hp_bar)
	hp_text = _mk_label("100/100", 10, Color(1, 1, 1), 2)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(hp_text)

	en_bar = ProgressBar.new()
	en_bar.max_value = 100
	en_bar.value = 100
	_style_bar(en_bar, Color(0.26, 0.64, 0.96), Color(0.07, 0.09, 0.16, 0.92))
	en_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(en_bar)
	en_text = _mk_label("100", 10, Color(1, 1, 1), 2)
	en_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(en_text)

	# element emblem pill: coloured dot + element name on a tinted plate
	_el_dot = Panel.new()
	_el_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_el_dot.add_theme_stylebox_override("panel", _panel_style(Color(1, 0.5, 0.3), Color(0, 0, 0, 0.8), 6))
	_root.add_child(_el_dot)
	el_label = _mk_label("Fire", 11, Color.WHITE, 2)
	_root.add_child(el_label)

	lv_label = _mk_label("Lv 1", 11, Color(1.0, 0.88, 0.5))
	_root.add_child(lv_label)

	xp_bar = ProgressBar.new()
	xp_bar.max_value = 60
	xp_bar.value = 0
	_style_bar(xp_bar, Color(0.96, 0.8, 0.32), Color(0.1, 0.09, 0.1, 0.9))
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(xp_bar)

	_gold_dot = Panel.new()
	_gold_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gold_dot.add_theme_stylebox_override("panel", _panel_style(Color(0.95, 0.78, 0.3), Color(0, 0, 0, 0.8), 5))
	_root.add_child(_gold_dot)
	gold_label = _mk_label("0g", 11, Color(1.0, 0.9, 0.55))
	_root.add_child(gold_label)

	# Top navigation buttons (also available on touch screens).
	var nav := [["LOG", "log"], ["MAP", "map"], ["BAG", "bag"]]
	for i in nav.size():
		var b := Button.new()
		b.text = ""
		b.tooltip_text = str(nav[i][0])
		b.focus_mode = Control.FOCUS_NONE
		var nb := _panel_style(Color(0.09, 0.11, 0.2, 0.88), Color(0.55, 0.6, 0.85, 0.6), 8)
		var nb_h := _panel_style(Color(0.16, 0.19, 0.33, 0.95), Color(0.8, 0.85, 1.0, 0.85), 8)
		var nb_p := _panel_style(Color(0.25, 0.3, 0.5, 1.0), Color(1, 1, 1, 0.9), 8)
		b.add_theme_stylebox_override("normal", nb)
		b.add_theme_stylebox_override("hover", nb_h)
		b.add_theme_stylebox_override("pressed", nb_p)
		var panel_name: String = str(nav[i][1])
		b.pressed.connect(func(): _open_panel(panel_name))
		# Stage 30: logo (icon + label) drawn on a child overlay.
		var ic := Control.new()
		ic.name = "Icon_" + panel_name
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.focus_mode = Control.FOCUS_NONE
		b.add_child(ic)
		ic.set_anchors_preset(Control.PRESET_FULL_RECT)
		ic.draw.connect(_draw_nav_icon.bind(ic, panel_name, str(nav[i][0])))
		_root.add_child(b)
		nav_buttons.append(b)
		nav_icons.append(ic)

	# area name banner (shown briefly on arrival)
	area_label = _mk_label("", 18, Color(1.0, 0.93, 0.72), 3)
	area_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	area_label.visible = false
	_root.add_child(area_label)

	prompt_label = _mk_label("", 11, Color(1.0, 0.92, 0.55), 3)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.clip_text = true
	_root.add_child(prompt_label)

	toast_label = _mk_label("", 11, Color.WHITE, 2)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.visible = false
	_root.add_child(toast_label)

	wave_label = _mk_label("", 22, Color(1.0, 0.88, 0.5), 3)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.visible = false
	_root.add_child(wave_label)

	boss_label = _mk_label("", 12, Color.WHITE)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.visible = false
	_root.add_child(boss_label)
	boss_bar = ProgressBar.new()
	_style_bar(boss_bar, Color(0.88, 0.36, 0.88), Color(0.1, 0.06, 0.12, 0.9))
	boss_bar.visible = false
	boss_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(boss_bar)

	cast_label = _mk_label("", 14, Color.WHITE, 3)
	cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cast_label.visible = false
	_root.add_child(cast_label)

	# Defeated overlay (Stage 22: mobile players need a tap target to retry; R still works).
	death_overlay = ColorRect.new()
	death_overlay.color = Color(0.03, 0.03, 0.08, 0.78)
	death_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	death_overlay.visible = false
	_root.add_child(death_overlay)
	death_title = _mk_label("DEFEATED", 36, Color(1.0, 0.45, 0.45), 4)
	death_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.add_child(death_title)
	death_hint = _mk_label("Tap RETRY or press R", 12, Color(0.9, 0.9, 1.0), 2)
	death_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	death_overlay.add_child(death_hint)
	retry_button = Button.new()
	retry_button.text = "RETRY"
	retry_button.focus_mode = Control.FOCUS_NONE
	retry_button.add_theme_font_size_override("font_size", 16)
	retry_button.pressed.connect(_on_retry)
	death_overlay.add_child(retry_button)

# ================================================================== nav button logos
func _draw_nav_icon(ic: Control, kind: String, label: String) -> void:
	if ic == null or not is_instance_valid(ic) or ic.size.x < 8.0:
		return
	var col := Color(0.96, 0.97, 1.0, 0.96)
	var c := Vector2(13.0, ic.size.y * 0.5)
	var dark := Color(0.09, 0.11, 0.2, 1.0)
	match kind:
		"log":
			# journal list: three bullet lines
			for i in 3:
				var y := c.y - 5.0 + i * 5.0
				ic.draw_circle(Vector2(c.x - 4.0, y), 1.2, col)
				ic.draw_line(Vector2(c.x, y), Vector2(c.x + 5.0 - i, y), col, 1.6, true)
		"map":
			# location pin
			var hc := c + Vector2(0, -2.0)
			ic.draw_arc(hc, 3.4, deg_to_rad(135), deg_to_rad(405), 16, col, 1.7, true)
			ic.draw_colored_polygon(PackedVector2Array([hc + Vector2(-2.5, 1.9), hc + Vector2(2.5, 1.9), c + Vector2(0, 6.2)]), col)
			ic.draw_circle(hc, 1.3, dark)
		"bag":
			# satchel: handle, body and flap
			ic.draw_arc(c + Vector2(0, -0.6), 3.1, PI, TAU, 10, col, 1.6, true)
			ic.draw_rect(Rect2(c + Vector2(-5.5, -0.6), Vector2(11.0, 7.6)), col)
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(-4.4, 2.6), c + Vector2(4.4, 2.6), c + Vector2(0, 5.2)]), dark)
			ic.draw_circle(c + Vector2(0, 2.8), 1.1, col)
	var font := ic.get_theme_default_font()
	if font == null:
		return
	var tx := 19.0
	var tw: float = ic.size.x - tx - 1.0
	var ty: float = ic.size.y * 0.5 + 3.6
	ic.draw_string_outline(font, Vector2(tx, ty), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 10, 2, Color(0.0, 0.0, 0.0, 0.8))
	ic.draw_string(font, Vector2(tx, ty), label, HORIZONTAL_ALIGNMENT_CENTER, tw, 10, col)

## Stage 45: hide the HUD and its buttons during cinematic dialogue so the
## portrait, chapter banner and text have a clean stage on every screen shape.
func set_cinematic(on: bool) -> void:
	cinematic = on
	if _root != null:
		_root.visible = not on

func _layout() -> void:
	if _root == null:
		return
	var W := 640.0
	var H := 360.0
	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.x > 1.0 and vs.y > 1.0:
			W = vs.x
			H = vs.y
	# Stage 45: keep every readout clear of a camera cutout and rounded corners
	if safe_override is Dictionary:
		safe = {"left": float(safe_override.get("left", 0.0)), "top": float(safe_override.get("top", 0.0)), "right": float(safe_override.get("right", 0.0)), "bottom": float(safe_override.get("bottom", 0.0))}
	else:
		safe = UiSafe.current(Vector2(W, H))
	var sl := float(safe["left"])
	var st := float(safe["top"])
	var sr := float(safe["right"])
	var sb := float(safe["bottom"])
	_root.position = Vector2.ZERO
	_root.size = Vector2(W, H)
	flash_rect.position = Vector2.ZERO
	flash_rect.size = Vector2(W, H)
	# top-left status panel and bars
	_status_panel.position = Vector2(6 + sl, 5 + st)
	_status_panel.size = Vector2(334, 46)
	hp_bar.position = Vector2(14, 12)
	hp_bar.size = Vector2(146, 16)
	hp_text.position = Vector2(14, 12)
	hp_text.size = Vector2(146, 16)
	en_bar.position = Vector2(168, 12)
	en_bar.size = Vector2(100, 16)
	en_text.position = Vector2(168, 12)
	en_text.size = Vector2(100, 16)
	_el_dot.position = Vector2(14, 34)
	_el_dot.size = Vector2(9, 9)
	el_label.position = Vector2(27, 31)
	el_label.size = Vector2(72, 15)
	lv_label.position = Vector2(100, 31)
	lv_label.size = Vector2(46, 15)
	xp_bar.position = Vector2(146, 36)
	xp_bar.size = Vector2(76, 6)
	_gold_dot.position = Vector2(232, 34)
	_gold_dot.size = Vector2(9, 9)
	gold_label.position = Vector2(245, 31)
	gold_label.size = Vector2(82, 15)
	# top-right nav: compact, evenly spaced, right aligned 8 px from the edge
	var bsize := Vector2(56, 28)
	var nx := W - 8.0 - sr - bsize.x - (nav_buttons.size() - 1) * 60.0
	if nx < 350.0 + sl:
		nx = 350.0 + sl
	for i in nav_buttons.size():
		var b: Button = nav_buttons[i]
		b.position = Vector2(nx + i * 60.0, 8.0 + st)
		b.size = bsize
		if i < nav_icons.size() and is_instance_valid(nav_icons[i]):
			var ic: Control = nav_icons[i]
			ic.position = Vector2.ZERO
			ic.size = bsize
			ic.queue_redraw()
	# centered readouts. Stage 45: the area banner, boss name, boss bar, toast and
	# cast label each get their own row so they never draw over one another.
	area_label.position = Vector2(8, 52 + st)
	area_label.size = Vector2(W - 16, 24)
	boss_label.position = Vector2(8, 78 + st)
	boss_label.size = Vector2(W - 16, 18)
	var bw: float = clamp(W - 200.0, 240.0, 420.0)
	boss_bar.position = Vector2(W * 0.5 - bw * 0.5, 102 + st)
	boss_bar.size = Vector2(bw, 14)
	toast_label.position = Vector2(8, 118 + st)
	toast_label.size = Vector2(W - 16, 36)
	cast_label.position = Vector2(8, 156 + st)
	cast_label.size = Vector2(W - 16, 20)
	wave_label.position = Vector2(8, maxf(H * 0.36, 182.0) + st)
	wave_label.size = Vector2(W - 16, 32)
	# prompt: above the bottom controls, centered
	var pw: float = min(W - 24.0 - sl - sr, 290.0)
	prompt_label.size = Vector2(pw, 18)
	var prompt_y: float = H - 98.0 - sb
	# Stage 45: on narrow/tall screens the USE and HEAL buttons sit under the
	# prompt row; lift the prompt above the button cluster so it never covers them.
	if W < 762.0:
		prompt_y = minf(prompt_y, H - sb - 140.0 - prompt_label.size.y)
	prompt_label.position = Vector2(sl + (W - sl - sr) * 0.5 - pw * 0.5, prompt_y)
	# defeated overlay
	death_overlay.position = Vector2.ZERO
	death_overlay.size = Vector2(W, H)
	death_title.position = Vector2(0, H * 0.5 - 74.0)
	death_title.size = Vector2(W, 46)
	death_hint.position = Vector2(0, H * 0.5 - 24.0)
	death_hint.size = Vector2(W, 20)
	retry_button.position = Vector2(W * 0.5 - 85.0, H * 0.5 + 8.0)
	retry_button.size = Vector2(170, 46)

func _on_retry() -> void:
	death_overlay.visible = false
	if world != null:
		world.retry()

func show_death() -> void:
	set_cinematic(false)
	death_overlay.visible = true
	toast_label.visible = false
	boss_bar.visible = false
	boss_label.visible = false
	cast_label.visible = false
	if _root != null:
		death_overlay.move_to_front()

func show_area_name(nm: String) -> void:
	if nm == "":
		return
	area_label.text = nm
	area_label.visible = true
	area_timer = 2.2

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_label.visible = false
	if wave_timer > 0.0:
		wave_timer -= delta
		if wave_timer <= 0.0:
			wave_label.visible = false
	if cast_timer > 0.0:
		cast_timer -= delta
		if cast_timer <= 0.0:
			cast_label.visible = false
	if area_timer > 0.0:
		area_timer -= delta
		if area_timer <= 0.0:
			area_label.visible = false

func _open_panel(panel_name: String) -> void:
	if world == null or world.menu == null:
		return
	if world.player != null and world.player.dead:
		return
	var m = world.menu
	if panel_name == "log":
		m.show_log()
	elif panel_name == "map":
		m.show_map()
	elif panel_name == "bag":
		m.show_inventory()

func toast(msg: String) -> void:
	toast_label.text = msg
	toast_label.visible = true
	toast_timer = 2.4

func show_wave_banner(text: String) -> void:
	wave_label.text = text
	wave_label.visible = true
	wave_timer = 1.5

func flash(col: Color, strength: float = 0.25) -> void:
	flash_rect.color = Color(col.r, col.g, col.b, strength)
	var tw := create_tween()
	tw.tween_property(flash_rect, "color:a", 0.0, 0.3)

func show_cast(pos: Vector2, label: String, color: String) -> void:
	cast_label.text = label
	cast_label.add_theme_color_override("font_color", Color(color))
	cast_label.visible = true
	cast_timer = 1.2

func set_boss(e) -> void:
	boss_node = e
	if e != null:
		boss_label.visible = true
		boss_bar.visible = true

func set_prompt(txt: String) -> void:
	prompt_label.text = txt

func sync_world(w) -> void:
	world = w
	if w == null or w.player == null:
		return
	var p = w.player
	if not p.dead and death_overlay.visible:
		death_overlay.visible = false
	hp_bar.max_value = p.max_hp
	hp_bar.value = p.hp
	hp_text.text = "%d/%d" % [int(ceil(p.hp)), int(p.max_hp)]
	var emax := float(Data.cfg.get("energyMax", 100))
	en_bar.max_value = emax
	en_bar.value = p.energy
	en_text.text = str(int(p.energy))
	var elname := str(Data.el[p.el]["name"])
	el_label.text = elname
	var elcol: Color = Data.color_of(int(Data.el[p.el]["col"]))
	el_label.add_theme_color_override("font_color", elcol.lightened(0.35))
	if _el_dot != null:
		_el_dot.add_theme_stylebox_override("panel", _panel_style(elcol, Color(0, 0, 0, 0.8), 6))
	var pr := State.xp_progress()
	lv_label.text = "Lv %d" % int(pr["lvl"])
	if bool(pr["max"]):
		xp_bar.value = xp_bar.max_value
		xp_bar.tooltip_text = "Max level"
	else:
		xp_bar.max_value = int(pr["need"])
		xp_bar.value = int(pr["into"])
	gold_label.text = str(State.data.get("gold", 0)) + "g"
	if boss_node != null and is_instance_valid(boss_node) and not boss_node.dying:
		boss_bar.visible = true
		boss_label.visible = true
		boss_bar.max_value = boss_node.max_hp
		boss_bar.value = boss_node.hp
		boss_label.text = "Ashen Warden" if boss_node.type == "ashenwarden" else ("Veil Magister" if boss_node.type == "veilwarden" else ("The Drowned Bell" if boss_node.type == "drownedbell" else ("Slag Warden" if boss_node.type == "slagwarden" else ("Cinder Alpha" if boss_node.type == "cinder_alpha" else ("Bramble Sentinel" if boss_node.type == "bramble_sentinel" else ("Tidebound Sentinel" if boss_node.type == "tidebound_sentinel" else ("The Drowned Sovereign" if boss_node.type == "tideking" else ("Verdant Warden" if boss_node.type == "verdant_warden" else str(boss_node.type).capitalize()))))))))
		if boss_node.type == "gloomroot":
			boss_label.text += "  -  Phase " + ("3" if boss_node.p3 else ("2" if boss_node.p2 else "1"))
		elif boss_node.type in ["ashenwarden", "veilwarden", "drownedbell", "tideking"]:
			boss_label.text += "  -  Phase " + ("3" if boss_node.p3 else ("2" if boss_node.p2 else "1"))
			if boss_node.wd_quench > 0.0:
				boss_label.text += "   Quench %d%%" % int(boss_node.wd_quench)
	else:
		boss_bar.visible = false
		boss_label.visible = false
