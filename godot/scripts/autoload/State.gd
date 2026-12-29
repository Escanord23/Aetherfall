extends Node
## State: the persistent save game. The JSON shape matches the Phaser reference save
## (`aetherfall-save-v1`), so a save exported from the web game can be loaded here.

signal changed

const SAVE_PATH := "user://aetherfall_save.json"
const BACKUP_PATH := "user://aetherfall_save_backup.json"

var data: Dictionary = {}
var _test_memory: Dictionary = {}
var use_memory := false   # tests can switch off disk storage

func _ready() -> void:
	load_game()

func default_data() -> Dictionary:
	return {"area": "village", "sa": "village", "sx": 400, "sy": 330, "gold": 0, "items": {}, "taken": [],
		"flags": {}, "quests": {}, "kills": 0, "inv": {}, "eq": {}, "opened": {}, "disc": {}, "visited": {}, "carry": 0,
		"xp": 0, "lvl": 1, "save_version": 2}

func load_game() -> void:
	var raw = null
	if use_memory:
		raw = _test_memory.get("save", null)
	else:
		var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if f != null:
			raw = JSON.parse_string(f.get_as_text())
	adopt(raw)

func adopt(raw) -> void:
	var d := default_data()
	if raw is Dictionary:
		for k in raw.keys():
			d[k] = raw[k]
	data = d
	_migrate()
	commit()

func _migrate() -> void:
	# Stage 42: explicit save version. Old saves (no field, or 1) load unchanged and
	# are marked current; every new key is additive with a safe default.
	if not data.has("save_version"):
		data["save_version"] = 2
	elif not (data["save_version"] is int or data["save_version"] is float):
		data["save_version"] = 2
	else:
		data["save_version"] = max(2, int(data["save_version"]))
	if not data.has("eq") or not (data["eq"] is Dictionary):
		data["eq"] = {}
	if not data.has("inv") or not (data["inv"] is Dictionary):
		data["inv"] = {}
	if not data.has("flags") or not (data["flags"] is Dictionary):
		data["flags"] = {}
	if not data.has("items") or not (data["items"] is Dictionary):
		data["items"] = {}
	if not data.has("quests") or not (data["quests"] is Dictionary):
		data["quests"] = {}
	if not data.has("opened") or not (data["opened"] is Dictionary):
		data["opened"] = {}
	if not data.has("disc") or not (data["disc"] is Dictionary):
		data["disc"] = {}
	# Stage 28: visited areas (for the map: visited / unvisited / locked / unknown)
	if not data.has("visited") or not (data["visited"] is Dictionary):
		data["visited"] = {}
	if not data["visited"].get("village", false):
		data["visited"]["village"] = true
	if not data["visited"].get(str(data.get("area", "village")), false):
		data["visited"][str(data.get("area", "village"))] = true
	if not data.has("taken") or not (data["taken"] is Array):
		data["taken"] = []
	if not data.get("eqInit", false):
		data["inv"]["blade"] = data["inv"].get("blade", 1)
		data["inv"]["tunic"] = data["inv"].get("tunic", 1)
		data["eq"]["weapon"] = data["eq"].get("weapon", "blade")
		data["eq"]["armor"] = data["eq"].get("armor", "tunic")
		if data["flags"].get("boss1", false):
			data["inv"]["rootscythe"] = data["inv"].get("rootscythe", 1)
			data["items"]["shard"] = data["items"].get("shard", 1)
		if data["flags"].get("grotto", false):
			data["inv"]["circlet"] = data["inv"].get("circlet", 1)
		for pair in [["flicker", "barkmail"], ["glow", "ember_charm"], ["secret", "signet"], ["trial", "warden_helm"]]:
			var q = data["quests"].get(pair[0], null)
			if q is Dictionary and q.get("s", "") == "done":
				data["inv"][pair[1]] = data["inv"].get(pair[1], 1)
		data["eqInit"] = true
	if not data.get("s8", false):
		data["disc"]["village"] = true
		data["disc"][str(data.get("area", "village"))] = true
		if data["quests"].has("flicker") or data["flags"].get("boss1", false) or data["taken"].size() > 0:
			data["disc"]["forest"] = true
		if int(data.get("kills", 0)) > 0:
			data["disc"]["yard"] = true
		data["s8"] = true
	# Stage 22: XP / level progression (old saves start at level 1 with 0 XP)
	if not (data.get("xp", null) is float or data.get("xp", null) is int) or int(data.get("xp", 0)) < 0:
		data["xp"] = 0
	data["xp"] = int(data["xp"])
	data["lvl"] = level_for_xp(data["xp"])
	# Stage 22: the Ashen Warden reward was granted without item data before; repair old saves.
	if data["items"].has("warden_heart"):
		data["items"].erase("warden_heart")
	if data["flags"].get("boss2", false) and Data.items.has("warden_heart"):
		var owned: bool = str(data["eq"].get("accessory", "")) == "warden_heart" or int(data["inv"].get("warden_heart", 0)) > 0
		if not owned:
			if str(data["eq"].get("accessory", "")) == "":
				data["eq"]["accessory"] = "warden_heart"
			else:
				data["inv"]["warden_heart"] = 1

func commit() -> void:
	if use_memory:
		_test_memory["save"] = data.duplicate(true)
	else:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(data))
	changed.emit()

func reset_hard() -> void:
	if use_memory:
		_test_memory.erase("save")
		_test_memory.erase("backup")
	else:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(SAVE_PATH)
		if FileAccess.file_exists(BACKUP_PATH):
			DirAccess.remove_absolute(BACKUP_PATH)
	data = default_data()
	_migrate()
	commit()

func reset_keep_backup() -> void:
	if use_memory:
		_test_memory["backup"] = data.duplicate(true)
	else:
		var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if src != null:
			var b := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if b != null:
				b.store_string(src.get_as_text())
	# keep GameData identity, clear the live save
	data = default_data()
	_migrate()
	commit()

func backup_data() -> Dictionary:
	if use_memory:
		return _test_memory.get("backup", {})
	var f := FileAccess.open(BACKUP_PATH, FileAccess.READ)
	if f == null:
		return {}
	var parsed = JSON.parse_string(f.get_as_text())
	return parsed if parsed is Dictionary else {}

# ------------------------------------------------------------------ helpers
func get_items() -> Dictionary:
	return data["items"]

func add_item(id: String, n: int = 1) -> void:
	data["items"][id] = int(data["items"].get(id, 0)) + n
	commit()

func take_item(id: String, n: int = 1) -> bool:
	if int(data["items"].get(id, 0)) < n:
		return false
	data["items"][id] = int(data["items"].get(id, 0)) - n
	if int(data["items"][id]) <= 0:
		data["items"].erase(id)
	commit()
	return true

func add_gold(n: int) -> void:
	data["gold"] = int(data["gold"]) + n
	commit()

func flag(name: String) -> bool:
	return bool(data["flags"].get(name, false))

func set_flag(name: String, v: bool = true) -> void:
	data["flags"][name] = v
	commit()

func give_item(id: String) -> bool:
	# equipment goes to the bag; materials/consumables stack in items
	if not Data.items.has(id):
		push_warning("State.give_item: unknown item id '%s'" % id)
		return false
	var it: Dictionary = Data.items.get(id, {})
	var t := str(it.get("t", ""))
	if t in ["weapon", "armor", "helmet", "accessory"]:
		data["inv"][id] = int(data["inv"].get(id, 0)) + 1
	else:
		data["items"][id] = int(data["items"].get(id, 0)) + 1
	commit()
	return true

func mark_disc(area: String) -> void:
	if not data["disc"].get(area, false):
		data["disc"][area] = true
		commit()

func stats() -> Dictionary:
	return Data.calc_stats(data)

func max_hp() -> int:
	return int(Data.cfg.get("playerHP", 100)) + int(stats().get("hp", 0)) + (15 if flag("wellBlessing") else 0) + 8 * (level_for_xp(int(data.get("xp", 0))) - 1)

# ------------------------------------------------------------------ progression
const MAX_LEVEL := 50

func xp_need(level: int) -> int:
	return 60 + 40 * (level - 1)

func level_for_xp(xp: int) -> int:
	var lvl := 1
	var rem: int = max(0, xp)
	while lvl < MAX_LEVEL:
		var need := xp_need(lvl)
		if rem < need:
			break
		rem -= need
		lvl += 1
	return lvl

func xp_progress() -> Dictionary:
	var xp := int(data.get("xp", 0))
	var lvl := 1
	var rem: int = max(0, xp)
	while lvl < MAX_LEVEL:
		var need := xp_need(lvl)
		if rem < need:
			break
		rem -= need
		lvl += 1
	return {"lvl": lvl, "into": rem, "need": xp_need(lvl), "max": lvl >= MAX_LEVEL}

func add_xp(n: int) -> int:
	if n <= 0:
		return 0
	var before := level_for_xp(int(data.get("xp", 0)))
	data["xp"] = int(data.get("xp", 0)) + n
	var after := level_for_xp(int(data["xp"]))
	data["lvl"] = after
	commit()
	return after - before

func equip(id: String) -> bool:
	# Equip one owned copy of an equipment item; the replaced item returns to the bag.
	var it: Dictionary = Data.items.get(id, {})
	var t := str(it.get("t", ""))
	var sl := ""
	match t:
		"weapon": sl = "weapon"
		"armor": sl = "armor"
		"helmet": sl = "helmet"
		"accessory": sl = "accessory"
	if sl == "" or int(data["inv"].get(id, 0)) <= 0:
		return false
	data["inv"][id] = int(data["inv"][id]) - 1
	if int(data["inv"][id]) <= 0:
		data["inv"].erase(id)
	var old := str(data["eq"].get(sl, ""))
	if old != "" and old != id:
		data["inv"][old] = int(data["inv"].get(old, 0)) + 1
	elif old == id:
		data["inv"][id] = int(data["inv"].get(id, 0)) + 1
	data["eq"][sl] = id
	commit()
	return true
