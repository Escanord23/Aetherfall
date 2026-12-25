extends CanvasLayer
## Menu: modal dialogue, choices, shop, inventory, quest log, map.
## Stage 22: bag shows level / XP / stats and lets the player use consumables;
## log lists quest type, description, progress and rewards; map is a drawn map.

const MapViewScript := preload("res://scripts/ui/MapView.gd")

var world = null
var hud = null
var panel: PanelContainer
var scroll: ScrollContainer
var vbox: VBoxContainer
var open := false
var _done: Callable
var _root: Control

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

func is_open() -> bool:
	return open

func _show() -> void:
	open = true
	_layout()
	panel.visible = true
	if scroll != null:
		scroll.scroll_vertical = 0
	if world != null:
		world.ui_open = true

func close() -> void:
	open = false
	panel.visible = false
	if world != null:
		world.ui_open = false
	_clear()

func _clear() -> void:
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

func say(title: String, lines: Array, done: Callable = Callable()) -> void:
	_clear()
	if title != "":
		_add_label(title, 18)
	for l in lines:
		_add_label(str(l))
	_done = done
	_add_button("OK", func(): if _done.is_valid(): _done.call())
	_show()

func choose(title: String, text: String, opts: Array, add_cancel: bool = true) -> void:
	_clear()
	if title != "":
		_add_label(title, 18)
	_add_label(text)
	for o in opts:
		var cb: Callable = o[1]
		_add_button(str(o[0]), cb)
	if add_cancel:
		_add_button("Cancel", Callable())
	_show()

func show_shop() -> void:
	_clear()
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
	_add_label("Tobin's Wares", 18)
	_add_label("Gold: %dg" % int(State.data.get("gold", 0)), 12)
	for pair in priced:
		var id2: String = str(pair[0])
		var price := int(pair[1])
		var it: Dictionary = Data.items.get(id2, {})
		var owned: bool = str(it.get("t", "")) in ["weapon", "armor", "helmet", "accessory"] and int(State.data["inv"].get(id2, 0)) > 0
		var txt := str(it["n"]) + " - " + str(price) + "g   (" + str(Data.rar[it.get("r", "common")]["n"]) + ")"
		if owned:
			txt += "   (owned)"
		var b := _add_button(txt, func():
			if owned:
				show_shop()
				return
			if int(State.data.get("gold", 0)) < price:
				if world != null: world.toast("Not enough gold.")
				show_shop()
				return
			State.data["gold"] = int(State.data["gold"]) - price
			State.give_item(id2)
			if world != null: world.toast("Bought " + str(it["n"]))
			show_shop())
		b.disabled = owned
	_add_button("Close", Callable())
	_show()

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
	_add_label("Bag", 18)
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
	_show()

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
	_add_label("Quest Log", 18)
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
	_show()

func show_ending(ending_id: String, rec: Dictionary = {}) -> void:
	# Stage 25: the ending screen shown when Ayla answers the Wellheart Altar.
	_clear()
	var e: Dictionary = Data.endings.get(ending_id, {})
	var col := Color(str(e.get("color", "#ffffff")))
	var head := _add_label(str(e.get("title", ending_id)), 22)
	head.add_theme_color_override("font_color", col)
	_add_label("Ending %d of 4  -  %s" % [int(e.get("index", 0)), "secret ending" if Data.ending_role(ending_id) == "secret" else "main ending"], 11)
	var motto := _add_label(str(e.get("motto", "")), 14)
	motto.add_theme_color_override("font_color", col)
	for l in Data.ending_epilogue(ending_id):
		_add_label(str(l), 12)
	var tid := str(rec.get("timelineId", Timeline.timeline_id(ending_id)))
	_add_label("Timeline: " + tid + "  -  saved for Myravel II: Convergence. Every ending is its own timeline.", 10)
	_add_button("Continue exploring", Callable())
	_show()

func _quests_done() -> int:
	var n := 0
	for qid in Data.quest_ids():
		if Data.quest_done(qid):
			n += 1
	return n

func show_map() -> void:
	_clear()
	_add_label("Map", 18)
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
	_add_label("Tap a discovered area to travel there. Locked areas open as you explore. Gold ring: you. Padlock: locked. ?: undiscovered.", 10)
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
	_show()
