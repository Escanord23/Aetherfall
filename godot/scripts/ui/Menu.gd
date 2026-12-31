extends CanvasLayer
## Menu: modal dialogue, choices, shop, inventory, quest log, map.
## Stage 22: bag shows level / XP / stats and lets the player use consumables;
## log lists quest type, description, progress and rewards; map is a drawn map.

const MapViewScript := preload("res://scripts/ui/MapView.gd")
const InventoryViewScript := preload("res://scripts/ui/InventoryView.gd")
const DialogueViewScript := preload("res://scripts/ui/DialogueView.gd")

var world = null
var hud = null
var touch = null
var panel: PanelContainer
var scroll: ScrollContainer
var vbox: VBoxContainer
var open := false
var _done: Callable
var _root: Control
var inv_root: Control
var inv_view: Control
# Stage 38: cinematic visual-novel dialogue presentation (the vbox list stays
# in sync behind it for the tests and accessibility).
var dlg: Control

func _ready() -> void:
	layer = 20
	_build()
	_layout()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_layout):
		vp.size_changed.connect(_layout)

func _build() -> void:
	_root = Control.new()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	panel = PanelContainer.new()
	panel.visible = false
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color(0.07, 0.08, 0.15, 0.97)
	pstyle.border_color = Color(0.62, 0.58, 0.9, 0.85)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(6)
	pstyle.content_margin_left = 12
	pstyle.content_margin_right = 12
	pstyle.content_margin_top = 10
	pstyle.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", pstyle)
	_root.add_child(panel)
	# Stage 32: parchment inventory sheet, shown instead of the dark panel for the Bag.
	inv_root = Control.new()
	inv_root.visible = false
	inv_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(inv_root)
	inv_view = InventoryViewScript.new()
	inv_root.add_child(inv_view)
	dlg = DialogueViewScript.new()
	dlg.name = "DialogueView"
	dlg.menu = self
	add_child(dlg)
	scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 4)
	scroll.add_child(vbox)

func _layout() -> void:
	if panel == null:
		return
	var W := 640.0
	var H := 360.0
	var vp := get_viewport()
	if vp != null:
		var vs := vp.get_visible_rect().size
		if vs.x > 1.0 and vs.y > 1.0:
			W = vs.x
			H = vs.y
	_root.size = Vector2(W, H)
	var pw: float = min(W - 32.0, 500.0)
	var ph: float = H - 28.0
	panel.position = Vector2(W * 0.5 - pw * 0.5, 14.0)
	panel.size = Vector2(pw, ph)
	if inv_root != null:
		inv_root.position = Vector2.ZERO
		inv_root.size = Vector2(W, H)
	if inv_view != null:
		inv_view.position = Vector2.ZERO
		inv_view.size = Vector2(W, H)
	if dlg != null:
		dlg.position = Vector2.ZERO
		dlg.size = Vector2(W, H)

func is_open() -> bool:
	return open

## Stage 45: cinematic dialogue hides the HUD and the touch controls so the
## portrait and text have a clean stage. Any other menu brings them back.
func _set_cast_mode(on: bool) -> void:
	if hud != null:
		hud.set_cinematic(on)
	if touch != null:
		touch.set_cinematic(on)

func _show() -> void:
	_set_cast_mode(false)
	open = true
	_layout()
	if dlg != null:
		dlg.hide_now()
	panel.visible = true
	if inv_root != null:
		inv_root.visible = false
	if scroll != null:
		scroll.scroll_vertical = 0
	if world != null:
		world.ui_open = true

func close() -> void:
	open = false
	_set_cast_mode(false)
	if dlg != null:
		dlg.hide_now()
	panel.visible = false
	if inv_root != null:
		inv_root.visible = false
	if world != null:
		world.ui_open = false
	_clear()

func _clear() -> void:
	if inv_root != null:
		inv_root.visible = false
	for c in vbox.get_children():
		vbox.remove_child(c)
		c.queue_free()

func _add_label(text: String, size: int = 14) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	vbox.add_child(l)
	return l

# Stage 31: a panel heading with a matching vector icon inside a rounded badge.
# Returns the title Label; the icon is a child of the heading row.
func _add_heading(kind: String, title: String, size: int = 18, col = null) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_px: float = float(size) + 12.0
	var ic := Control.new()
	ic.name = "MenuIcon_" + kind
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.custom_minimum_size = Vector2(icon_px, icon_px)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ic.draw.connect(_draw_menu_icon.bind(ic, kind))
	row.add_child(ic)
	var l := Label.new()
	l.text = title
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_size_override("font_size", size)
	if col != null:
		l.add_theme_color_override("font_color", col)
	row.add_child(l)
	vbox.add_child(row)
	return l

func _draw_menu_icon(ic: Control, kind: String) -> void:
	if ic == null or not is_instance_valid(ic) or ic.size.x < 6.0:
		return
	var r: float = minf(ic.size.x, ic.size.y) * 0.5
	# rounded navy badge with the same border tone as the HUD buttons
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.15, 0.29, 0.96)
	sb.border_color = Color(0.62, 0.58, 0.9, 0.78)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(roundf(r * 0.52)))
	ic.draw_style_box(sb, Rect2(Vector2.ZERO, ic.size))
	var c := ic.size * 0.5
	var s: float = r * 0.56
	var cream := Color(1.0, 0.96, 0.88, 0.98)
	var gold := Color(1.0, 0.82, 0.42, 0.98)
	var dark := Color(0.13, 0.15, 0.29, 1.0)
	match kind:
		"shop":
			# coin purse with a gold coin
			ic.draw_circle(c + Vector2(0, s * 0.24), s * 0.72, cream)
			ic.draw_rect(Rect2(c + Vector2(-s * 0.3, -s * 0.74), Vector2(s * 0.6, s * 0.3)), cream)
			ic.draw_line(c + Vector2(-s * 0.42, -s * 0.52), c + Vector2(s * 0.42, -s * 0.52), gold, maxf(1.6, s * 0.2), true)
			ic.draw_circle(c + Vector2(0, s * 0.2), s * 0.33, gold)
			ic.draw_arc(c + Vector2(0, s * 0.2), s * 0.18, 0.0, TAU, 14, dark, maxf(1.0, s * 0.1), true)
		"log":
			# journal list: three bullet lines (same mark as the LOG button)
			for i in 3:
				var y: float = c.y - s * 0.52 + i * s * 0.52
				ic.draw_circle(Vector2(c.x - s * 0.6, y), maxf(1.1, s * 0.15), cream)
				ic.draw_line(Vector2(c.x - s * 0.2, y), Vector2(c.x + s * (0.72 - 0.18 * i), y), cream, maxf(1.6, s * 0.19), true)
		"bag":
			# satchel: handle, body, flap and gold buckle (same mark as the BAG button)
			ic.draw_arc(c + Vector2(0, -s * 0.16), s * 0.5, PI, TAU, 12, cream, maxf(1.4, s * 0.16), true)
			ic.draw_rect(Rect2(c + Vector2(-s * 0.8, -s * 0.16), Vector2(s * 1.6, s * 1.08)), cream)
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.64, s * 0.34), c + Vector2(s * 0.64, s * 0.34), c + Vector2(0, s * 0.78)]), dark)
			ic.draw_circle(c + Vector2(0, s * 0.34), maxf(1.2, s * 0.16), gold)
		"map":
			# location pin (same mark as the MAP button)
			var hc := c + Vector2(0, -s * 0.28)
			ic.draw_arc(hc, s * 0.5, deg_to_rad(135), deg_to_rad(405), 16, cream, maxf(1.5, s * 0.17), true)
			ic.draw_colored_polygon(PackedVector2Array([hc + Vector2(-s * 0.37, s * 0.29), hc + Vector2(s * 0.37, s * 0.29), c + Vector2(0, s * 0.9)]), cream)
			ic.draw_circle(hc, maxf(1.2, s * 0.19), dark)
		"say":
			# speech bubble with three dots
			ic.draw_circle(c + Vector2(0, -s * 0.08), s * 0.74, cream)
			ic.draw_colored_polygon(PackedVector2Array([c + Vector2(-s * 0.48, s * 0.42), c + Vector2(-s * 0.62, s * 0.92), c + Vector2(-s * 0.06, s * 0.58)]), cream)
			for dx: float in [-0.36, 0.0, 0.36]:
				ic.draw_circle(c + Vector2(s * dx, -s * 0.08), maxf(1.1, s * 0.12), dark)
		"ending":
			# four-point star with two small sparks
			var pts := PackedVector2Array()
			for i in 8:
				var a: float = -PI * 0.5 + i * PI * 0.25
				pts.append(c + Vector2(cos(a), sin(a)) * s * (1.0 if i % 2 == 0 else 0.32))
			ic.draw_colored_polygon(pts, gold)
			ic.draw_circle(c + Vector2(-s * 0.8, -s * 0.72), s * 0.14, cream)
			ic.draw_circle(c + Vector2(s * 0.82, s * 0.66), s * 0.12, cream)
		_:
			ic.draw_circle(c, s * 0.6, cream)

func _add_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func():
		close()
		if cb.is_valid():
			cb.call())
	vbox.add_child(b)
	return b

func say(title: String, lines: Array, done: Callable = Callable(), expr: String = "", chapter: String = "") -> void:
	_clear()
	if title != "":
		_add_heading("say", title, 18)
	for l in lines:
		_add_label(str(l))
	_done = done
	_add_button("OK", func(): if _done.is_valid(): _done.call())
	_show()
	_cine_say(title, lines, done, expr, chapter)

func choose(title: String, text: String, opts: Array, add_cancel: bool = true, expr: String = "") -> void:
	_clear()
	if title != "":
		_add_heading("say", title, 18)
	_add_label(text)
	for o in opts:
		var cb: Callable = o[1]
		_add_button(str(o[0]), cb)
	if add_cancel:
		_add_button("Cancel", Callable())
	_show()
	_cine_choose(title, text, opts, add_cancel, expr)

# ------------------------------------------------------------------ cinematic dialogue (Stage 38)
func _is_chapter_title(title: String) -> bool:
	var t := title.to_lower()
	return t.contains("prologue") or t.begins_with("chapter") or t.contains(" - ")

# Shared opener for the three cinematic forms: hide the text panel and the
# parchment layer, show the dialogue view and hold world input.
func _open_cine(speaker: String, lines: Array, done: Callable, cid: String, expr: String, chap: String, accent: Color, keep_open: bool, choices: Array) -> void:
	if dlg == null:
		return
	_layout()
	panel.visible = false
	if inv_root != null:
		inv_root.visible = false
	_set_cast_mode(true)
	dlg.open(speaker, lines, done, cid, expr, chap, accent, keep_open, choices)
	open = true
	if world != null:
		world.ui_open = true

func _cine_say(title: String, lines: Array, done: Callable, expr: String, chapter: String) -> void:
	var chap := chapter
	var speaker := title
	var cid := PortraitArt.char_for_title(title)
	if chapter == "" and _is_chapter_title(title):
		chap = title
		speaker = ""
		cid = ""
	_open_cine(speaker, lines, done, cid, expr, chap, Color(0, 0, 0, 0), false, [])

func _cine_choose(title: String, text: String, opts: Array, add_cancel: bool, expr: String) -> void:
	var choices: Array = []
	for o in opts:
		choices.append([str(o[0]), o[1]])
	if add_cancel:
		choices.append(["Cancel", Callable()])
	var speaker := title
	var cid := PortraitArt.char_for_title(title)
	if _is_chapter_title(title):
		speaker = ""
		cid = ""
	_open_cine(speaker, [text], Callable(), cid, expr, "", Color(0, 0, 0, 0), false, choices)

func _cine_ending(ending_id: String) -> void:
	var cine: Dictionary = Data.ending_cine(ending_id)
	if cine.is_empty():
		return
	# The ending screen waits hidden behind the epilogue conversation and is
	# revealed by _after_ending_cine() when the conversation closes. The
	# narration pages carry no nameplate; the ending title is the chapter banner.
	_open_cine("", cine["lines"], Callable(), str(cine["char"]), str(cine["expr"]), str(cine["chapter"]), cine["accent"], true, [])

func _after_ending_cine() -> void:
	panel.visible = true
	open = true
	if world != null:
		world.ui_open = true

func _shop_priced() -> Array:
	# Stage 24: the shop sells potions (25g) and tonics (20g) again, as in the HTML reference,
	# next to the equipment that carries a price.
	var priced: Array = []
	for k in ["potion", "tonic"]:
		if Data.items.has(k):
			priced.append([k, 25 if k == "potion" else 20])
	for id in Data.items.keys():
		var it0: Dictionary = Data.items[id]
		if it0.has("price"):
			priced.append([id, int(it0["price"])])
	return priced

func _shop_owned(id: String) -> bool:
	var it: Dictionary = Data.items.get(id, {})
	return str(it.get("t", "")) in ["weapon", "armor", "helmet", "accessory"] and int(State.data["inv"].get(id, 0)) > 0

func _buy_item(id: String, price: int) -> void:
	var it: Dictionary = Data.items.get(id, {})
	var owned: bool = _shop_owned(id)
	if owned:
		show_shop()
		return
	if int(State.data.get("gold", 0)) < price:
		if world != null:
			world.toast("Not enough gold.")
		show_shop()
		return
	State.data["gold"] = int(State.data["gold"]) - price
	State.give_item(id)
	if world != null:
		world.toast("Bought " + str(it.get("n", id)))
	show_shop()

func show_shop() -> void:
	_clear()
	var priced := _shop_priced()
	_add_heading("shop", "Tobin's Wares", 18)
	_add_label("Gold: %dg" % int(State.data.get("gold", 0)), 12)
	for pair in priced:
		var id2: String = str(pair[0])
		var price := int(pair[1])
		var it: Dictionary = Data.items.get(id2, {})
		var owned: bool = _shop_owned(id2)
		var txt := str(it["n"]) + " - " + str(price) + "g   (" + str(Data.rar[it.get("r", "common")]["n"]) + ")"
		if owned:
			txt += "   (owned)"
		var b := _add_button(txt, func():
			_buy_item(id2, price))
		b.disabled = owned
	_add_button("Close", Callable())
	# Stage 33: show the parchment shop sheet; the text list above stays in sync for tests.
	inv_view.setup(_shop_model(), _shop_on_buy, Callable(), close, show_inventory, _parchment_nav)
	_show_parchment()

func _shop_on_buy(id: String) -> void:
	for pair in _shop_priced():
		if str(pair[0]) == id:
			_buy_item(id, int(pair[1]))
			return

func _shop_model() -> Dictionary:
	var entries: Array = []
	for pair in _shop_priced():
		var id := str(pair[0])
		var it: Dictionary = Data.items.get(id, {})
		var e := _inv_entry(id, 1, it, "gear")
		e["price"] = int(pair[1])
		e["owned"] = _shop_owned(id)
		entries.append(e)
	return {
		"mode": "shop", "title": "Tobin's Wares", "hint": "Tap an item, then Buy.",
		"ribbon": "Tobin's Wares", "gold": int(State.data.get("gold", 0)),
		"grid": entries, "quick": [], "slots": [], "stats": {},
	}

func _stat_line(it: Dictionary) -> String:
	var parts: Array = []
	if it.has("atk"): parts.append("ATK +%d" % int(it["atk"]))
	if it.has("def"): parts.append("DEF +%d" % int(it["def"]))
	if it.has("hp"): parts.append("Max HP +%d" % int(it["hp"]))
	if it.has("dm"): parts.append("Damage +%d%%" % int(round(float(it["dm"]) * 100.0)))
	if it.has("regen"): parts.append("Energy regen +%d%%" % int(round(float(it["regen"]) * 100.0)))
	return ", ".join(parts)

func show_inventory(tab: int = 0) -> void:
	_clear()
	_add_heading("bag", "Bag", 18)
	var pr := State.xp_progress()
	if bool(pr["max"]):
		_add_label("Level %d (max)   XP %d" % [int(pr["lvl"]), int(State.data.get("xp", 0))], 12)
	else:
		_add_label("Level %d   XP %d/%d" % [int(pr["lvl"]), int(pr["into"]), int(pr["need"])], 12)
	var st: Dictionary = State.stats()
	_add_label("ATK +%d (damage x%.2f)   DEF %d   Max HP %d   Regen x%.2f   Gold %d" % [int(st.get("atk", 0)), float(st.get("mul", 1.0)), int(st.get("def", 0)), State.max_hp(), float(st.get("regen", 1.0)), int(State.data.get("gold", 0))], 11)
	_add_label("Each level gives +8 max HP and +4% damage.", 9)
	_add_label("Equipped:", 13)
	for sl in Data.slots:
		var eqid := str(State.data["eq"].get(sl, ""))
		var it: Dictionary = Data.items.get(eqid, {})
		var nm := str(it.get("n", "(none)"))
		var sl_line := "  " + str(sl).capitalize() + ": " + nm
		if eqid != "" and _stat_line(it) != "":
			sl_line += "  (" + _stat_line(it) + ")"
		_add_label(sl_line, 11)
	_add_label("Inventory:", 13)
	var any_inv := false
	for id in State.data["inv"].keys():
		var it2: Dictionary = Data.items.get(id, {})
		if not (str(it2.get("t", "")) in ["weapon", "armor", "helmet", "accessory"]):
			continue
		any_inv = true
		var cnt := int(State.data["inv"][id])
		var txt := str(it2.get("n", id)) + " x" + str(cnt) + "  [" + str(Data.rar[it2.get("r", "common")]["n"]) + "]"
		if _stat_line(it2) != "":
			txt += "  " + _stat_line(it2)
		var iid: String = str(id)
		var b := _add_button(txt + "   (equip)", func():
			_equip(iid)
			show_inventory())
		b.add_theme_font_size_override("font_size", 11)
	if not any_inv:
		_add_label("  (empty)", 11)
	_add_label("Consumables:", 13)
	var any_cons := false
	for id in State.data["items"].keys():
		var it3: Dictionary = Data.items.get(id, {})
		var t3 := str(it3.get("t", ""))
		var cnt3 := int(State.data["items"][id])
		if t3 == "consumable":
			any_cons = true
			var cid: String = str(id)
			var b2 := _add_button("Use " + str(it3.get("n", id)) + " x" + str(cnt3) + "  - " + str(it3.get("d", "")), func():
				_use_consumable(cid)
				show_inventory())
			b2.add_theme_font_size_override("font_size", 11)
		else:
			_add_label("  " + str(it3.get("n", id)) + " x" + str(cnt3), 11)
	if not any_cons:
		_add_label("  (none)", 11)
	_add_label("Tools:", 13)
	_add_button("Reset game (keep backup)", func():
		State.reset_keep_backup()
		if world != null:
			world.load_area("village", [400.0, 330.0]))
	_add_button("Reset progress (erase all)", func():
		State.reset_hard()
		if world != null:
			world.load_area("village", [400.0, 330.0]))
	_add_button("Close", Callable())
	# Stage 32: show the parchment sheet; the text list above stays in sync for tests.
	inv_view.setup(_inventory_model(), _inv_on_equip, _inv_on_use, close, _inv_on_shop, _parchment_nav)
	_show_parchment()

func _parchment_nav(m: String) -> void:
	match m:
		"shop":
			show_shop()
		"inventory":
			show_inventory(0)
		"log":
			show_log()
		"map":
			show_map()

func _show_parchment() -> void:
	open = true
	_layout()
	if dlg != null:
		dlg.hide_now()
	panel.visible = false
	inv_root.visible = true
	if world != null:
		world.ui_open = true

func _inv_on_equip(id: String) -> void:
	_equip(id)
	show_inventory()

func _inv_on_use(id: String) -> void:
	_use_consumable(id)
	show_inventory()

func _inv_on_shop() -> void:
	show_shop()

func _inv_entry(id: String, cnt: int, it: Dictionary, group: String) -> Dictionary:
	var rar_key := str(it.get("r", "common"))
	var rinfo: Dictionary = Data.rar.get(rar_key, Data.rar["common"])
	var rw: Dictionary = {"legendary": 3, "epic": 2, "rare": 1, "common": 0}
	return {
		"id": id, "name": str(it.get("n", id)), "type": str(it.get("t", "")), "group": group,
		"count": cnt, "rar": rar_key, "rar_name": str(rinfo["n"]), "rar_col": Color(str(rinfo["css"])),
		"rw": int(rw.get(rar_key, 0)), "sub": str(it.get("k", "")),
		"stat": _stat_line(it), "desc": str(it.get("d", "")),
	}

func _inventory_model() -> Dictionary:
	var pr := State.xp_progress()
	var level_text: String = "Level " + str(int(pr["lvl"]))
	if bool(pr["max"]):
		level_text += " (max)"
	var st: Dictionary = State.stats()
	var slots: Array = []
	for sl in Data.slots:
		var eqid := str(State.data["eq"].get(sl, ""))
		var it: Dictionary = Data.items.get(eqid, {})
		var filled: bool = eqid != ""
		slots.append({
			"slot": str(sl), "slot_label": str(sl).capitalize(), "filled": filled, "id": eqid,
			"name": str(it.get("n", "(none)")) if filled else "(none)",
			"type": str(it.get("t", "")) if filled else str(sl), "sub": str(it.get("k", "")) if filled else "",
			"rar_col": Color(str(Data.rar.get(str(it.get("r", "common")), Data.rar["common"])["css"])) if filled else Color(0.72, 0.61, 0.44),
			"stat": _stat_line(it) if filled else "",
		})
	var gear: Array = []
	var cons: Array = []
	var other: Array = []
	for id in State.data["inv"].keys():
		var it2: Dictionary = Data.items.get(id, {})
		var cnt := int(State.data["inv"][id])
		if cnt > 0 and str(it2.get("t", "")) in ["weapon", "armor", "helmet", "accessory"]:
			gear.append(_inv_entry(str(id), cnt, it2, "gear"))
	for id in State.data["items"].keys():
		var it3: Dictionary = Data.items.get(id, {})
		var cnt3 := int(State.data["items"][id])
		if cnt3 <= 0:
			continue
		if str(it3.get("t", "")) == "consumable":
			cons.append(_inv_entry(str(id), cnt3, it3, "consumable"))
		else:
			other.append(_inv_entry(str(id), cnt3, it3, "other"))
	gear.sort_custom(func(a, b):
		if int(a["rw"]) != int(b["rw"]):
			return int(a["rw"]) > int(b["rw"])
		return str(a["name"]) < str(b["name"]))
	var grid: Array = []
	grid.append_array(gear)
	grid.append_array(cons)
	grid.append_array(other)
	var quick: Array = []
	quick.append_array(cons)
	quick.append_array(other)
	# Stage 35: what Ayla wears, so the Bag card can draw her with her gear.
	var eqd: Dictionary = State.data.get("eq", {})
	var eq_armor := str(eqd.get("armor", "tunic"))
	if not (eq_armor in ["tunic", "leather", "barkmail", "tidal_mail"]):
		eq_armor = "tunic"
	var eq_wit: Dictionary = Data.items.get(str(eqd.get("weapon", "")), {})
	var hero := {
		"armor": eq_armor, "weapon_kind": str(eq_wit.get("k", "sword")),
		"helmet": str(eqd.get("helmet", "")), "accessory": str(eqd.get("accessory", "")),
	}
	return {
		"name": "Ayla", "level_text": level_text, "level": int(pr["lvl"]),
		"stats": {"atk": int(st.get("atk", 0)), "def": int(st.get("def", 0)), "mul": float(st.get("mul", 1.0)), "hp": State.max_hp(), "regen": float(st.get("regen", 1.0)), "gold": int(State.data.get("gold", 0))},
		"slots": slots, "grid": grid, "quick": quick, "hero": hero,
	}

func _use_consumable(id: String) -> void:
	if world == null or world.player == null:
		return
	match id:
		"potion": world.player.use_potion()
		"tonic": world.player.use_tonic()

func _equip(id: String) -> void:
	var it: Dictionary = Data.items.get(id, {})
	if not State.equip(id):
		return
	if world != null and world.player != null:
		world.player.refresh_gear()
	if world != null:
		world.toast("Equipped " + str(it.get("n", id)))

func _reward_text(rew: Dictionary) -> String:
	var parts: Array = []
	if rew.has("gold"): parts.append(str(int(rew["gold"])) + "g")
	if rew.has("eq"):
		var eqit: Dictionary = Data.items.get(str(rew["eq"]), {})
		parts.append(str(eqit.get("n", rew["eq"])))
	if rew.has("item"):
		var iit: Dictionary = Data.items.get(str(rew["item"]), {})
		parts.append(str(int(rew.get("cnt", 1))) + "x " + str(iit.get("n", rew["item"])))
	return ", ".join(parts)

func show_log() -> void:
	_clear()
	_add_heading("log", "Quest Log", 18)
	var pr := State.xp_progress()
	_add_label("Level %d   XP %d/%d   Quests done: %d/%d" % [int(pr["lvl"]), int(pr["into"]), int(pr["need"]), _quests_done(), Data.quest_ids().size()], 11)
	for qid in Data.quest_ids():
		var qm: Dictionary = Data.quest_meta(qid)
		var g := Data.quest_goal(qid)
		var done := Data.quest_done(qid)
		var qs = State.data["quests"].get(qid, null)
		var state := "not accepted"
		if done:
			state = "DONE"
		elif qs is Dictionary and qs.get("s", "") == "active":
			state = str(g.get("text", ""))
		var head := str(qm.get("n", qid)) + "  [" + str(qm.get("t", "")) + "]  -  " + state
		_add_label(head, 13)
		if not done:
			_add_label("  " + str(qm.get("d", "")), 10)
			var rw := _reward_text(qm.get("rew", {}))
			if rw != "":
				_add_label("  Reward: " + rw + ", 60 XP", 10)
	# Stage 25: the ending the player gave at the Wellheart Altar
	var ended := str(State.data.get("flags", {}).get("ending", ""))
	if ended != "" and Data.endings.has(ended):
		_add_label("Ending reached: " + str(Data.endings[ended]["title"]) + "   Timelines recorded: " + str(Timeline.timelines().size()), 12)
	else:
		_add_label("Endings: the four answers wait at the Wellheart Altar in the Skyward Temple.", 10)
	_add_button("Close", Callable())
	# Stage 34: show the parchment quest log sheet; the text list above stays in sync for tests.
	inv_view.setup(_log_model(), Callable(), Callable(), close, Callable(), _parchment_nav)
	_show_parchment()

func _log_model() -> Dictionary:
	var pr := State.xp_progress()
	var level_text: String = "Level " + str(int(pr["lvl"]))
	if bool(pr["max"]):
		level_text += " (max)"
	var xp_text: String = "max" if bool(pr["max"]) else str(int(pr["into"])) + "/" + str(int(pr["need"]))
	var entries: Array = []
	var done_n := 0
	for qid in Data.quest_ids():
		var qm: Dictionary = Data.quest_meta(qid)
		var g := Data.quest_goal(qid)
		var done := Data.quest_done(qid)
		if done:
			done_n += 1
		var qs = State.data["quests"].get(qid, null)
		var state := "none"
		var state_text := "Not accepted"
		if done:
			state = "done"
			state_text = "Done"
		elif qs is Dictionary and qs.get("s", "") == "active":
			state = "active"
			state_text = str(g.get("text", ""))
		var rw := _reward_text(qm.get("rew", {}))
		if rw != "":
			rw += ", 60 XP"
		entries.append({
			"id": qid, "name": str(qm.get("n", qid)), "type": str(qm.get("t", "")),
			"desc": str(qm.get("d", "")), "state": state, "state_text": state_text, "reward": rw,
		})
	var ended := str(State.data.get("flags", {}).get("ending", ""))
	var ending_title := ""
	if ended != "" and Data.endings.has(ended):
		ending_title = str(Data.endings[ended]["title"])
	return {
		"mode": "log", "title": "Quest Log", "hint": "Tap a quest to see its details.",
		"name": "Ayla", "level_text": level_text, "ribbon": "",
		"grid": entries, "quests_done": done_n, "quests_total": Data.quest_ids().size(),
		"xp_text": xp_text, "ending_title": ending_title,
		"timelines": Timeline.timelines().size() if ending_title != "" else 0,
	}

func show_ending(ending_id: String, rec: Dictionary = {}) -> void:
	# Stage 25: the ending screen shown when Ayla answers the Wellheart Altar.
	_clear()
	var e: Dictionary = Data.endings.get(ending_id, {})
	var col := Color(str(e.get("color", "#ffffff")))
	var head := _add_heading("ending", str(e.get("title", ending_id)), 22, col)
	_add_label("Ending %d of 4  -  %s" % [int(e.get("index", 0)), "secret ending" if Data.ending_role(ending_id) == "secret" else "main ending"], 11)
	var motto := _add_label(str(e.get("motto", "")), 14)
	motto.add_theme_color_override("font_color", col)
	for l in Data.ending_epilogue(ending_id):
		_add_label(str(l), 12)
	var tid := str(rec.get("timelineId", Timeline.timeline_id(ending_id)))
	_add_label("Timeline: " + tid + "  -  saved for Myravel II: Convergence. Every ending is its own timeline.", 10)
	_add_button("Continue exploring", Callable())
	_show()
	# Stage 38: the ending plays as a cinematic epilogue conversation first; the
	# ending screen waits behind it and is revealed when the conversation closes.
	_cine_ending(ending_id)

func _quests_done() -> int:
	var n := 0
	for qid in Data.quest_ids():
		if Data.quest_done(qid):
			n += 1
	return n

func show_map() -> void:
	_clear()
	_add_heading("map", "Map", 18)
	var mv: Control = MapViewScript.new()
	mv.custom_minimum_size = Vector2(440, 214)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var unlocked := {}
	var notes := {}
	for n in Data.map_nodes:
		var nid := str(n[0])
		unlocked[nid] = Data.map_unlocked(nid)
		notes[nid] = Data.map_lock_note(nid)
	mv.setup(Data.map_nodes, Data.map_links, State.data.get("disc", {}), str(world.area_id) if world != null else "", unlocked, notes, State.data.get("visited", {}))
	if world != null:
		var w = world
		mv.node_chosen.connect(func(target: String):
			if not Data.map_unlocked(target):
				return
			close()
			if Data.areas.has(target):
				w.begin_travel(target, Data.areas[target]["spawn"]))
	vbox.add_child(mv)
	_add_label("Tap a discovered area on the world map to travel there. Planned regions are future places and cannot be entered yet. Gold ring: you. Padlock: locked. Hollow ring: future. ?: undiscovered.", 10)
	var locked_lines: Array = []
	for n in Data.map_nodes:
		var nid2 := str(n[0])
		if Data.map_hidden(nid2) or bool(unlocked[nid2]):
			continue
		locked_lines.append("  " + str(n[1]) + ": " + str(notes[nid2]))
	if not locked_lines.is_empty():
		_add_label("Locked places:", 11)
		for ln in locked_lines:
			_add_label(ln, 10)
	_add_button("Close", Callable())
	# Stage 34: show the parchment map sheet; the text list above stays in sync for tests.
	inv_view.setup(_map_model(), Callable(), Callable(), close, Callable(), _parchment_nav, _map_travel)
	_show_parchment()

func _map_model() -> Dictionary:
	var unlocked := {}
	var notes := {}
	for n in Data.map_nodes:
		var nid := str(n[0])
		unlocked[nid] = Data.map_unlocked(nid)
		notes[nid] = Data.map_lock_note(nid)
	var found := 0
	var total := 0
	var disc: Dictionary = State.data.get("disc", {})
	# Stage 42: the parchment sheet draws the full Myravel world map from world_map.json.
	for l in Data.world_locations:
		var ld: Dictionary = l
		if bool(ld.get("hidden", false)) or not bool(ld.get("implemented", false)):
			continue
		total += 1
		if bool(disc.get(str(ld.get("id", "")), false)):
			found += 1
	return {
		"mode": "map", "title": "World Map", "hint": "Tap an open place to travel. Hollow rings are future regions. Padlocks open as you progress.",
		"ribbon": "Map of Myravel",
		"nodes": Data.map_nodes, "links": Data.map_links, "disc": disc,
		"visited": State.data.get("visited", {}), "unlocked": unlocked, "notes": notes,
		"current": str(world.area_id) if world != null else "",
		"regions_found": found, "regions_total": total,
		"world": {"locations": Data.world_locations, "regions": Data.world_regions, "routes": Data.world_routes, "landmarks": Data.world_landmarks, "size": Data.world_map.get("WORLD_SIZE", [1000, 820])},
	}

func _map_travel(target: String) -> void:
	if not Data.map_unlocked(target):
		return
	close()
	if world != null and Data.areas.has(target):
		world.begin_travel(target, Data.areas[target]["spawn"])
