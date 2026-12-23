extends CanvasLayer
## HUD: health/energy bars with numbers, element, level + XP, gold, prompt, toasts,
## wave banner, boss bar, cast label, flash, and the defeated / retry overlay.
## Layout is anchored to the visible viewport so it stays usable on any screen shape.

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
var _root: Control
var death_overlay: ColorRect
var death_title: Label
var death_hint: Label
var retry_button: Button

func _ready() -> void:
	layer = 18
	_build()
	_layout()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout):
		vp.size_changed.connect(_layout)

func _bar_style(col: Color, bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(4)
	sb.border_color = Color(0, 0, 0, 0.75)
	sb.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = col
	fill.set_corner_radius_all(4)
	return sb

func _style_bar(bar: ProgressBar, fill: Color, bg: Color) -> void:
	bar.show_percentage = false
	var back := StyleBoxFlat.new()
	back.bg_color = bg
	back.set_corner_radius_all(4)
	back.border_color = Color(0, 0, 0, 0.75)
	back.set_border_width_all(1)
	var f := StyleBoxFlat.new()
	f.bg_color = fill
	f.set_corner_radius_all(4)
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

	hp_bar = ProgressBar.new()
	hp_bar.max_value = 100
	hp_bar.value = 100
	_style_bar(hp_bar, Color(0.86, 0.25, 0.3), Color(0.1, 0.08, 0.12, 0.85))
	hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hp_bar)
	hp_text = _mk_label("100/100", 10, Color(1, 1, 1), 2)
	hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(hp_text)

	en_bar = ProgressBar.new()
	en_bar.max_value = 100
	en_bar.value = 100
	_style_bar(en_bar, Color(0.25, 0.62, 0.95), Color(0.08, 0.09, 0.16, 0.85))
	en_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(en_bar)
	en_text = _mk_label("100", 10, Color(1, 1, 1), 2)
	en_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	en_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(en_text)

	el_label = _mk_label("Fire", 11, Color.WHITE)
	_root.add_child(el_label)

	lv_label = _mk_label("Lv 1", 11, Color(1.0, 0.88, 0.5))
	_root.add_child(lv_label)

	xp_bar = ProgressBar.new()
	xp_bar.max_value = 60
	xp_bar.value = 0
	_style_bar(xp_bar, Color(0.95, 0.78, 0.3), Color(0.1, 0.09, 0.1, 0.85))
	xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(xp_bar)

	gold_label = _mk_label("0g", 11, Color(1.0, 0.9, 0.55))
	_root.add_child(gold_label)

	# Top navigation buttons (also available on touch screens).
	var nav := [["LOG", "log"], ["MAP", "map"], ["BAG", "bag"]]
	for i in nav.size():
		var b := Button.new()
		b.text = str(nav[i][0])
		b.size = Vector2(54, 26)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 10)
		var panel_name: String = str(nav[i][1])
		b.pressed.connect(func(): _open_panel(panel_name))
		_root.add_child(b)
		nav_buttons.append(b)

	prompt_label = _mk_label("", 11, Color(1.0, 0.89, 0.48))
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.clip_text = true
	_root.add_child(prompt_label)

	toast_label = _mk_label("", 11, Color.WHITE)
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
	_style_bar(boss_bar, Color(0.86, 0.35, 0.86), Color(0.1, 0.06, 0.12, 0.88))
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
	_root.position = Vector2.ZERO
	_root.size = Vector2(W, H)
	flash_rect.position = Vector2.ZERO
	flash_rect.size = Vector2(W, H)
	# top-left bars
	hp_bar.position = Vector2(8, 6)
	hp_bar.size = Vector2(156, 18)
	hp_text.position = Vector2(8, 6)
	hp_text.size = Vector2(156, 18)
	en_bar.position = Vector2(170, 6)
	en_bar.size = Vector2(120, 18)
	en_text.position = Vector2(170, 6)
	en_text.size = Vector2(120, 18)
	el_label.position = Vector2(8, 26)
	el_label.size = Vector2(92, 14)
	lv_label.position = Vector2(104, 26)
	lv_label.size = Vector2(50, 14)
	xp_bar.position = Vector2(156, 31)
	xp_bar.size = Vector2(72, 6)
	gold_label.position = Vector2(236, 26)
	gold_label.size = Vector2(80, 14)
	# top-right nav
	var nx := W - 8.0 - nav_buttons.size() * 58.0 + 4.0
	if nx < 322.0:
		nx = 322.0
	for i in nav_buttons.size():
		var b: Button = nav_buttons[i]
		b.position = Vector2(nx + i * 58.0, 6.0)
		b.size = Vector2(54, 26)
	# centered readouts
	toast_label.position = Vector2(8, 46)
	toast_label.size = Vector2(W - 16, 36)
	boss_label.position = Vector2(8, 68)
	boss_label.size = Vector2(W - 16, 16)
	var bw: float = clamp(W - 200.0, 240.0, 420.0)
	boss_bar.position = Vector2(W * 0.5 - bw * 0.5, 88)
	boss_bar.size = Vector2(bw, 14)
	cast_label.position = Vector2(8, 110)
	cast_label.size = Vector2(W - 16, 20)
	wave_label.position = Vector2(8, H * 0.36)
	wave_label.size = Vector2(W - 16, 32)
	# prompt: above the bottom controls, centered
	var pw: float = min(W - 24.0, 290.0)
	prompt_label.position = Vector2(W * 0.5 - pw * 0.5, H - 98.0)
	prompt_label.size = Vector2(pw, 18)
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
	death_overlay.visible = true
	toast_label.visible = false
	boss_bar.visible = false
	boss_label.visible = false
	cast_label.visible = false
	if _root != null:
		death_overlay.move_to_front()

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
	el_label.text = str(Data.el[p.el]["name"])
	el_label.add_theme_color_override("font_color", Data.color_of(int(Data.el[p.el]["col"])))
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
		boss_label.text = "Ashen Warden" if boss_node.type == "ashenwarden" else ("Veil Magister" if boss_node.type == "veilwarden" else str(boss_node.type).capitalize())
		if boss_node.type == "gloomroot":
			boss_label.text += "  -  Phase " + ("3" if boss_node.p3 else ("2" if boss_node.p2 else "1"))
		elif boss_node.type in ["ashenwarden", "veilwarden"]:
			boss_label.text += "  -  Phase " + ("3" if boss_node.p3 else ("2" if boss_node.p2 else "1"))
			if boss_node.wd_quench > 0.0:
				boss_label.text += "   Quench %d%%" % int(boss_node.wd_quench)
	else:
		boss_bar.visible = false
		boss_label.visible = false
