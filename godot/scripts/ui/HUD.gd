extends CanvasLayer
## HUD: top bars, element, gold, prompt, toasts, wave banner, boss bar, flash.

var world = null
var hp_bar: ProgressBar
var en_bar: ProgressBar
var el_label: Label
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

func _ready() -> void:
	layer = 10
	_build()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash_rect)

	var top := HBoxContainer.new()
	top.position = Vector2(8, 6)
	top.size = Vector2(420, 28)
	top.add_theme_constant_override("separation", 6)
	root.add_child(top)
	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(160, 24)
	hp_bar.max_value = 100
	hp_bar.value = 100
	hp_bar.modulate = Color(1.0, 0.35, 0.35)
	top.add_child(hp_bar)
	en_bar = ProgressBar.new()
	en_bar.custom_minimum_size = Vector2(160, 24)
	en_bar.max_value = 100
	en_bar.value = 100
	en_bar.modulate = Color(0.35, 0.75, 1.0)
	top.add_child(en_bar)
	el_label = Label.new()
	el_label.text = "Fire"
	el_label.add_theme_font_size_override("font_size", 12)
	top.add_child(el_label)
	gold_label = Label.new()
	gold_label.text = "0g"
	gold_label.add_theme_font_size_override("font_size", 12)
	top.add_child(gold_label)

	# Top navigation buttons (also available on touch screens).
	var nav := [["LOG", "log"], ["MAP", "map"], ["BAG", "bag"]]
	for i in nav.size():
		var b := Button.new()
		b.text = str(nav[i][0])
		b.position = Vector2(320.0 + i * 62.0, 4.0)
		b.size = Vector2(56, 28)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 10)
		var panel_name: String = str(nav[i][1])
		b.pressed.connect(func(): _open_panel(panel_name))
		root.add_child(b)
		nav_buttons.append(b)

	prompt_label = Label.new()
	prompt_label.position = Vector2(8, 328)
	prompt_label.size = Vector2(624, 20)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 11)
	prompt_label.add_theme_color_override("font_color", Color(1.0, 0.89, 0.48))
	prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt_label.add_theme_constant_override("outline_size", 2)
	root.add_child(prompt_label)

	toast_label = Label.new()
	toast_label.position = Vector2(8, 32)
	toast_label.size = Vector2(624, 20)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 11)
	toast_label.add_theme_color_override("font_outline_color", Color.BLACK)
	toast_label.add_theme_constant_override("outline_size", 2)
	toast_label.visible = false
	root.add_child(toast_label)

	wave_label = Label.new()
	wave_label.position = Vector2(8, 200)
	wave_label.size = Vector2(624, 30)
	wave_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wave_label.visible = false
	root.add_child(wave_label)

	boss_label = Label.new()
	boss_label.position = Vector2(8, 30)
	boss_label.size = Vector2(624, 16)
	boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_label.visible = false
	root.add_child(boss_label)
	boss_bar = ProgressBar.new()
	boss_bar.position = Vector2(120, 52)
	boss_bar.size = Vector2(400, 16)
	boss_bar.visible = false
	boss_bar.modulate = Color(0.9, 0.4, 0.9)
	root.add_child(boss_bar)

	cast_label = Label.new()
	cast_label.position = Vector2(8, 160)
	cast_label.size = Vector2(624, 20)
	cast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cast_label.visible = false
	root.add_child(cast_label)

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
	toast_timer = 2.0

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
	cast_label.modulate = Color(color)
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
	hp_bar.max_value = p.max_hp
	hp_bar.value = p.hp
	en_bar.max_value = float(Data.cfg.get("energyMax", 100))
	en_bar.value = p.energy
	el_label.text = str(Data.el[p.el]["name"])
	el_label.modulate = Data.color_of(int(Data.el[p.el]["col"]))
	gold_label.text = str(State.data.get("gold", 0)) + "g"
	if boss_node != null and is_instance_valid(boss_node) and not boss_node.dying:
		boss_bar.visible = true
		boss_label.visible = true
		boss_bar.max_value = boss_node.max_hp
		boss_bar.value = boss_node.hp
		boss_label.text = str(boss_node.type).capitalize()
	else:
		boss_bar.visible = false
		boss_label.visible = false
