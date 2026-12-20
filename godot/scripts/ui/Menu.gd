extends CanvasLayer
## Menu: modal dialogue, choices, shop, inventory, quest log, map.

var world = null
var hud = null
var panel: PanelContainer
var scroll: ScrollContainer
var vbox: VBoxContainer
var open := false
var _done: Callable

func _ready() -> void:
	layer = 20
	_build()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	panel = PanelContainer.new()
	panel.visible = false
	root.add_child(panel)
	panel.position = Vector2(80, 22)
	panel.size = Vector2(480, 316)
	scroll = ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	vbox = VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(vbox)

func is_open() -> bool:
	return open

func _show() -> void:
	open = true
	panel.visible = true
	panel.position = Vector2(80, 22)
	panel.size = Vector2(480, 316)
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

func _add_label(text: String, size: int = 14) -> void:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	vbox.add_child(l)

func _add_button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(func():
		close()
		if cb.is_valid():
			cb.call())
	vbox.add_child(b)

func say(title: String, lines: Array, done: Callable = Callable()) -> void:
	_clear()
	if title != "":
		_add_label(title, 18)
	for l in lines:
		_add_label(str(l))
	_done = done
	_add_button("OK", func(): if _done.is_valid(): _done.call())
	_show()

func choose(title: String, text: String, opts: Array) -> void:
	_clear()
	if title != "":
		_add_label(title, 18)
	_add_label(text)
	for o in opts:
		var cb: Callable = o[1]
		_add_button(str(o[0]), cb)
	_add_button("Cancel", Callable())
	_show()

func show_shop() -> void:
	_clear()
	_add_label("Tobin's Wares", 18)
	for id in Data.items.keys():
		var it: Dictionary = Data.items[id]
		if it.has("price"):
			var price := int(it["price"])
			_add_button(str(it["n"]) + " - " + str(price) + "g", func():
				if int(State.data.get("gold", 0)) < price:
					if world != null: world.toast("Not enough gold.")
					return
				State.data["gold"] = int(State.data["gold"]) - price
				State.give_item(id)
				if world != null: world.toast("Bought " + str(it["n"]))
				show_shop())
	_add_button("Close", Callable())
	_show()

func show_inventory(tab: int = 0) -> void:
	_clear()
	_add_label("Bag", 18)
	_add_label("Equipped:")
	for sl in Data.slots:
		var eqid := str(State.data["eq"].get(sl, ""))
		var nm := str(Data.items.get(eqid, {}).get("n", "(none)"))
		_add_label("  " + sl + ": " + nm)
	_add_label("Inventory:")
	for id in State.data["inv"].keys():
		var it: Dictionary = Data.items.get(id, {})
		var cnt := int(State.data["inv"][id])
		var b := Button.new()
		b.text = str(it.get("n", id)) + " x" + str(cnt) + "  (equip)"
		var iid: String = str(id)
		b.pressed.connect(func():
			close()
			_equip(iid))
		vbox.add_child(b)
	_add_label("Consumables:")
	for id in State.data["items"].keys():
		var it: Dictionary = Data.items.get(id, {})
		_add_label("  " + str(it.get("n", id)) + " x" + str(int(State.data["items"][id])))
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

func _equip(id: String) -> void:
	var it: Dictionary = Data.items.get(id, {})
	var t := str(it.get("t", ""))
	var sl := ""
	match t:
		"weapon": sl = "weapon"
		"armor": sl = "armor"
		"helmet": sl = "helmet"
		"accessory": sl = "accessory"
	if sl == "":
		return
	if int(State.data["inv"].get(id, 0)) <= 0:
		return
	State.data["inv"][id] = int(State.data["inv"][id]) - 1
	if int(State.data["inv"][id]) <= 0:
		State.data["inv"].erase(id)
	var old := str(State.data["eq"].get(sl, ""))
	if old != "":
		State.data["inv"][old] = int(State.data["inv"].get(old, 0)) + 1
	State.data["eq"][sl] = id
	State.commit()
	if world != null and world.player != null:
		world.player.refresh_gear()
	if world != null:
		world.toast("Equipped " + str(it.get("n", id)))

func show_log() -> void:
	_clear()
	_add_label("Quest Log", 18)
	for qid in Data.quest_ids():
		var qm: Dictionary = Data.quest_meta(qid)
		var g := Data.quest_goal(qid)
		var done := Data.quest_done(qid)
		var status := "DONE" if done else str(g.get("text", ""))
		_add_label(str(qm.get("n", qid)) + " - " + status)
	_add_button("Close", Callable())
	_show()

func show_map() -> void:
	_clear()
	_add_label("Map", 18)
	for node in Data.map_nodes:
		var nm := str(node[1])
		var id := str(node[0])
		var unlocked := bool(State.data.get("disc", {}).get(id, false))
		var b := Button.new()
		b.text = nm + (" (locked)" if not unlocked else "")
		b.disabled = not unlocked
		var target := id
		b.pressed.connect(func():
			close()
			if world != null:
				world.begin_travel(target, Data.areas[target]["spawn"]))
		vbox.add_child(b)
	_add_button("Close", Callable())
	_show()
