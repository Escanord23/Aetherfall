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
		"flags": {}, "quests": {}, "kills": 0, "inv": {}, "eq": {}, "opened": {}, "disc": {}, "carry": 0}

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
	if not data.has("taken") or not (data["taken"] is Array):
		data["taken"] = []
	if not data.get("eqInit", false):
		data["inv"]["blade"] = data["inv"].get("blade", 1)
		data["inv"]["tunic"] = data["inv"].get("tunic", 1)
		data["eq"]["weapon"] = data["eq"].get("weapon", "blade")
		data["eq"]["armor"] = data["eq"].get("armor", "tunic")
		if data["flags"].get("boss1", false):
			data["inv"]["rootscythe"] = data["inv"].get("rootscythe", 1)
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
	return int(Data.cfg.get("playerHP", 100)) + int(stats().get("hp", 0)) + (15 if flag("wellBlessing") else 0)
