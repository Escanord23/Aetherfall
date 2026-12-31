extends Node
## Stage 45 tests: world and visual quality integration.
## Covers safe-area math (UiSafe), HUD and touch layout with safe-area insets and
## on tall / narrow / wide screens, the prompt staying clear of the touch buttons,
## cinematic dialogue layout (text, portrait, choices, narration) at five screen
## shapes, HUD and touch controls hiding during dialogue, NPC speech bubbles,
## NPC alignment and behaviour (no chasing, leash bound, not trapping Ayla),
## preserved dialogue / area / enemy data, boss frame quality (no frame clipped at
## its border, real per-frame motion, dark contour, unique phase moods), live boss
## playback of every animation, phase presentation, defeat animation, the live
## in-world equipment overlays for every weapon and armor, and the full door
## matrix (every door leads to a valid arrival spot and never bounces back).
## Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/Stage45Tests.tscn

const SCRIPT_MD5 := "4a2394e412d948d295152d374f6c41c4"
const AREAS_MD5 := "2957135dbb9f22eb569981ff6c3d1e66"
const ENEMIES_MD5 := "47f5a5f92bb8d04fb374b9bac21609f7"
const SIZES := [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(720, 1280), Vector2i(360, 640)]
const LONG1 := "The three pearls' song settles into the keystone. The spiral scratches of the Veil Order dim, one by one. The great gate grinds open, and beyond it a violet dusk waits."
const LONG2 := "Ayla lays her hand on the Wellheart and thinks of the Hollow. The Earth Well answers: roots climb the temple stair and carry warm green light to the village green."

var main = null
var world = null
var hud = null
var menu = null
var touch = null
var player = null
var passed := 0
var failed := 0
var fails: Array = []

func _ready() -> void:
	State.use_memory = true
	State.reset_hard()
	await get_tree().process_frame
	main = load("res://scenes/Main.tscn").instantiate()
	add_child(main)
	await _frames(3)
	world = main.world
	hud = main.hud
	menu = main.menu
	touch = main.touch
	world.intro_shown_this_session = true
	world.timers.clear()
	if menu.is_open():
		menu.close()
	await _run_all()
	print("\n==== STAGE 45 TESTS: %d passed, %d failed ====" % [passed, failed])
	for f in fails:
		print("  FAILED: " + str(f))
	await _frames(2)
	get_tree().quit(0 if failed == 0 else 1)

# ------------------------------------------------------------------ helpers
func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func ok(cond: bool, name: String, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PASS  " + name)
	else:
		failed += 1
		var line := name + (" :: " + detail if detail != "" else "")
		fails.append(line)
		print("FAIL  " + line)

func _fresh(area: String = "yard", sp = null, unlocked: bool = false, park_npcs: bool = true) -> void:
	if menu.is_open():
		menu.close()
	State.data = State.default_data()
	State._migrate()
	if unlocked:
		for g in ["boss1", "boss2", "boss3", "veilgate_open", "tide_heart", "bramble_down", "tidebound_down", "emberfall_cleared"]:
			State.data["flags"][g] = true
		State.data["quests"]["pearls"] = {"s": "done", "base": 0}
		# Stage 46: Emberdeep door gate
		State.data["quests"]["embers"] = {"s": "done", "base": 0}
	State.commit()
	world.timers.clear()
	world.changing = false
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.joystick_vec = Vector2.ZERO
	world.use_pressed = false
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()
	if park_npcs:
		for n in world.npcs:
			n.state = "idle"
			n.position = Vector2(-600, -600)
			n.home = Vector2(-600, -600)
			n.spot = Vector2(-600, -600)
			n.next_at = 1e15
			n.routine_next = 1e15
			n.look_at = 1e15
			n.bark_at = 1e15

func _dlg():
	return menu.dlg

func _rect(c: Control) -> Rect2:
	return Rect2(c.position, c.size)

func _md5(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return FileAccess.get_md5(path)

func _run_all() -> void:
	await _t_safe_area()
	await _t_hud_layout()
	await _t_touch_layout()
	await _t_dialogue_layout()
	await _t_npc_visuals()
	await _t_npc_behaviour()
	await _t_data_preserved()
	await _t_boss_frames()
	await _t_boss_live()
	await _t_equipment_world()
	await _t_doors()
	await _t_prompt()

# ------------------------------------------------------------------ 1 safe area math
func _t_safe_area() -> void:
	print("\n-- UiSafe: safe-area insets --")
	var r := {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	# 2400x1080 physical display at 2D scale 1.333 (logical 800x360) with a left+right
	# camera cutout of 88 physical px each side
	var a: Dictionary = UiSafe.insets(Vector2(800, 360), Vector2i(2400, 1080), Vector2i(2400, 1080), Rect2i(88, 0, 2224, 1080))
	ok(abs(float(a["left"]) - 29.33) < 0.05 and abs(float(a["right"]) - 29.33) < 0.05 and abs(float(a["top"])) < 0.01 and abs(float(a["bottom"])) < 0.01, "safe area: a side camera cutout becomes a 29.33 unit inset on each side at 800x360", str(a))
	# portrait cutout at the top and a gesture bar at the bottom (1080x2400 display, logical 540x1200)
	var b: Dictionary = UiSafe.insets(Vector2(540, 1200), Vector2i(1080, 2400), Vector2i(1080, 2400), Rect2i(0, 80, 1080, 2280))
	ok(abs(float(b["top"]) - 40.0) < 0.05 and abs(float(b["bottom"]) - 20.0) < 0.05 and abs(float(b["left"])) < 0.01 and abs(float(b["right"])) < 0.01, "safe area: a top notch and a bottom gesture bar become 40 and 20 unit insets on a 540x1200 portrait screen", str(b))
	# windowed: the window is smaller than the screen, so the safe rect is ignored
	var c: Dictionary = UiSafe.insets(Vector2(800, 360), Vector2i(1700, 900), Vector2i(2400, 1080), Rect2i(300, 100, 1800, 880))
	ok(c == r, "safe area: a windowed (not fullscreen) window gets no insets", str(c))
	# a bogus tiny safe rect is capped at 15 % per side
	var d: Dictionary = UiSafe.insets(Vector2(800, 360), Vector2i(2400, 1080), Vector2i(2400, 1080), Rect2i(700, 140, 4, 4))
	ok(abs(float(d["left"]) - 120.0) < 0.01 and abs(float(d["right"]) - 120.0) < 0.01 and abs(float(d["top"]) - 46.67) < 0.01 and abs(float(d["bottom"]) - 54.0) < 0.01, "safe area: an impossible safe rect is capped at 15% of each side", str(d))
	# a zero inset fullscreen rect gives zero insets
	var e: Dictionary = UiSafe.insets(Vector2(800, 360), Vector2i(2400, 1080), Vector2i(2400, 1080), Rect2i(0, 0, 2400, 1080))
	ok(e == r, "safe area: a full display without cutouts gives zero insets", str(e))
	# live (headless, windowed) current() is zero
	ok(UiSafe.current(Vector2(640, 360)) == r, "safe area: current() is zero in a normal desktop window")

# Drawn glyph area of a Label: its position plus the font size per line (1.3 line gap).
func _ink(l: Label, lines: int) -> Rect2:
	var fs: int = l.get_theme_font_size("font_size")
	return Rect2(l.position.x, l.position.y, l.size.x, float(fs) * 1.30 * float(lines))

# ------------------------------------------------------------------ 2 HUD layout
func _t_hud_layout() -> void:
	print("\n-- HUD: safe-area insets and non-overlapping rows on every screen shape --")
	await _fresh("yard")
	var win := get_window()
	var orig: Vector2i = win.size
	var vs: Vector2 = get_viewport().get_visible_rect().size
	var W := vs.x
	var H := vs.y
	# safe override: every edge-anchored element moves in by the inset
	hud.safe_override = {"left": 30.0, "top": 20.0, "right": 12.0, "bottom": 16.0}
	hud._layout()
	await _frames(2)
	var sp: Vector2 = hud._status_panel.position
	var nlast: Button = hud.nav_buttons[hud.nav_buttons.size() - 1]
	var sb: String = ""
	if abs(sp.x - 36.0) > 0.6 or abs(sp.y - 25.0) > 0.6:
		sb += "status@%s " % str(sp)
	if abs((nlast.position.x + nlast.size.x) - (W - 8.0 - 12.0)) > 0.6:
		sb += "nav-right@%.1f " % (nlast.position.x + nlast.size.x)
	if abs(hud.area_label.position.y - 72.0) > 0.6 or abs(hud.boss_label.position.y - 98.0) > 0.6 or abs(hud.boss_bar.position.y - 122.0) > 0.6 or abs(hud.toast_label.position.y - 138.0) > 0.6 or abs(hud.cast_label.position.y - 176.0) > 0.6:
		sb += "rows(area %.1f boss %.1f bar %.1f toast %.1f cast %.1f) " % [hud.area_label.position.y, hud.boss_label.position.y, hud.boss_bar.position.y, hud.toast_label.position.y, hud.cast_label.position.y]
	var want_py: float = H - 98.0 - 16.0
	if W < 762.0:
		want_py = minf(want_py, H - 16.0 - 140.0 - hud.prompt_label.size.y)
	if abs(hud.prompt_label.position.y - want_py) > 0.6:
		sb += "prompt-y@%.1f want %.1f " % [hud.prompt_label.position.y, want_py]
	if abs((hud.prompt_label.position.x + hud.prompt_label.size.x * 0.5) - (30.0 + (W - 30.0 - 12.0) * 0.5)) > 0.6:
		sb += "prompt-center "
	ok(sb == "", "hud: status panel, nav, prompt and all five text rows move inside the safe-area insets", sb)
	hud.safe_override = null
	hud._layout()
	await _frames(2)
	ok(abs(hud._status_panel.position.x - 6.0) < 0.01 and abs(hud._status_panel.position.y - 5.0) < 0.01 and abs(hud.area_label.position.y - 52.0) < 0.01 and abs(hud.boss_label.position.y - 78.0) < 0.01 and abs(hud.boss_bar.position.y - 102.0) < 0.01 and abs(hud.toast_label.position.y - 118.0) < 0.01 and abs(hud.cast_label.position.y - 156.0) < 0.01, "hud: without insets every readout returns to its normal position")

	var bad := ""
	for sz in SIZES:
		win.size = sz
		await _frames(3)
		var v: Vector2 = get_viewport().get_visible_rect().size
		hud.set_boss(null)
		hud.show_area_name("Lumen Hollow")
		hud.toast("A test message long enough to wrap onto a second line inside the toast row.")
		hud.show_cast(Vector2(10, 10), "Verdant Surge!", "#8fe8d0")
		hud.show_wave_banner("Wave 2")
		world.queue_prompt()
		hud._layout()
		# the text rows are compared by their drawn glyph area (font size x 1.3 per
		# line), because these pixel-font Labels have a much taller line box than ink
		var rows := {
			"area": _ink(hud.area_label, 1), "boss": _ink(hud.boss_label, 1), "bar": _rect(hud.boss_bar),
			"toast": _ink(hud.toast_label, 2), "cast": _ink(hud.cast_label, 1), "wave": _ink(hud.wave_label, 1),
			"status": _rect(hud._status_panel),
		}
		var keys: Array = rows.keys()
		var tag := str(sz) + ":"
		for i in keys.size():
			var ri: Rect2 = rows[keys[i]]
			if ri.position.x < -0.5 or ri.position.y < -0.5 or ri.end.x > v.x + 0.5 or ri.end.y > v.y + 0.5:
				bad += tag + str(keys[i]) + "-off "
			for j in range(i + 1, keys.size()):
				if keys[i] == "status" or keys[j] == "status":
					continue
				if ri.intersects(rows[keys[j]] as Rect2):
					bad += tag + "%s-over-%s " % [str(keys[i]), str(keys[j])]
		if _rect(hud.prompt_label).end.y > v.y + 0.5 or _rect(hud.prompt_label).position.y < v.y * 0.5:
			bad += tag + "prompt-row "
		# nav buttons never cover the status panel or the area banner
		for b in hud.nav_buttons:
			var br := _rect(b as Button)
			if br.intersects(rows["status"] as Rect2) or br.intersects(rows["area"] as Rect2):
				bad += tag + "nav-over-top "
		# area banner stays below the status panel
		if (rows["area"] as Rect2).position.y < (rows["status"] as Rect2).end.y - 0.5:
			bad += tag + "area-over-status "
		hud.area_label.visible = false
		hud.boss_label.visible = false
		hud.boss_bar.visible = false
		hud.toast_label.visible = false
		hud.cast_label.visible = false
		hud.wave_label.visible = false
	win.size = orig if orig.x >= 320 else Vector2i(960, 540)
	await _frames(3)
	hud._layout()
	ok(bad == "", "hud: area banner, boss name, boss bar, toast, cast and wave rows never overlap at 16:9, 20:9, 4:3 and two portrait sizes", bad)

# ------------------------------------------------------------------ 3 touch layout
func _t_touch_layout() -> void:
	print("\n-- touch controls: safe-area insets and the prompt row --")
	await _fresh("village")
	var win := get_window()
	var orig: Vector2i = win.size
	var vs: Vector2 = get_viewport().get_visible_rect().size
	touch.safe_override = {"left": 24.0, "top": 20.0, "right": 20.0, "bottom": 30.0}
	touch._layout()
	await _frames(2)
	var atk: Rect2 = touch.buttons[0]["rect"]
	var tbad := ""
	if abs(atk.get_center().x - (vs.x - 20.0 - 64.0)) > 0.6 or abs(atk.get_center().y - (vs.y - 30.0 - 64.0)) > 0.6:
		tbad += "atk@%s " % str(atk)
	if abs(touch.joystick_origin.x - (76.0 + 24.0)) > 0.6 or abs(touch.joystick_origin.y - (vs.y - 78.0 - 30.0)) > 0.6:
		tbad += "stick@%s " % str(touch.joystick_origin)
	for b in touch.buttons:
		var r: Rect2 = b["rect"]
		if r.position.x < 0.0 or r.position.y < 0.0 or r.end.x > vs.x + 0.5 or r.end.y > vs.y + 0.5:
			tbad += "btn-off "
	ok(tbad == "", "touch: the ATK button and the joystick move in by the safe-area insets and stay on screen", tbad)
	touch.safe_override = null
	touch._layout()
	await _frames(2)
	var bad := ""
	for sz in SIZES:
		win.size = sz
		await _frames(3)
		var v: Vector2 = get_viewport().get_visible_rect().size
		touch._layout()
		hud._layout()
		var pr := _rect(hud.prompt_label)
		var base := Rect2(touch._base.position, touch._base.size)
		var tag := str(sz) + ":"
		for b in touch.buttons:
			var r: Rect2 = b["rect"]
			if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > v.x + 0.5 or r.end.y > v.y + 0.5:
				bad += tag + "btn-off(%s) " % str(b["action"])
			if r.intersects(pr):
				bad += tag + "prompt-over-%s(pr=%s btn=%s v=%s) " % [str(b["action"]), str(pr), str(r), str(v)]
		if base.intersects(pr):
			bad += tag + "prompt-over-stick "
		if pr.end.y > v.y + 0.5 or pr.position.y < v.y * 0.5:
			bad += tag + "prompt-row "
		for i in touch.buttons.size():
			for j in range(i + 1, touch.buttons.size()):
				if (touch.buttons[i]["rect"] as Rect2).intersects(touch.buttons[j]["rect"] as Rect2):
					bad += tag + "btn-overlap "
	win.size = orig
	await _frames(3)
	ok(bad == "", "touch: the prompt bar never covers a touch button or the joystick, and buttons never overlap, at 16:9, 20:9, 4:3 and two portrait sizes", bad)

# ------------------------------------------------------------------ 4 dialogue
func _t_dialogue_layout() -> void:
	print("\n-- cinematic dialogue: text, portrait, choices and cast mode at five screen shapes --")
	await _fresh("village")
	var win := get_window()
	var orig: Vector2i = win.size
	var bad := ""
	for sz in SIZES:
		win.size = sz
		await _frames(3)
		menu.say("Elder Maren", [LONG1, LONG2])
		var d = _dlg()
		var m: Dictionary = d._metrics()
		var W := float(m["w"])
		var H := float(m["h"])
		var pw := float(m["pw"])
		var ph := float(m["ph"])
		var px := float(m["px"])
		var py := float(m["py"])
		var tw := float(m["tw"])
		var u := float(m["u"])
		var tall := bool(m["tall"])
		var tag := str(sz) + ":"
		# cast mode: HUD and touch controls are hidden while dialogue is open
		if not (hud.cinematic and not hud._root.visible and touch.cinematic and not touch._root.visible):
			bad += tag + "cast-not-hidden "
		if not (menu.is_open() and world.ui_open and d.visible and d.active):
			bad += tag + "dialogue-not-open "
		if px < -0.5 or py < -0.5 or px + pw > W + 0.5 or py + ph > H + 0.5:
			bad += tag + "panel-off "
		# fonts: Stage 45 body text is larger, tall screens get the tall sizes
		var want_fs: int = int(round((21.0 if tall else 19.0) * u))
		if int(m["fs"]) != want_fs or int(m["fs"]) < 13:
			bad += tag + "fs(%d != %d) " % [int(m["fs"]), want_fs]
		if int(m["lh"]) != int(round(float(int(m["fs"])) * 1.40)):
			bad += tag + "lh(%d) " % int(m["lh"])
		# every wrapped line fits the text column; the block fits the panel
		var wrapped: Array = d._wrapped_for_page()
		var font: Font = d.get_theme_default_font()
		for wl in wrapped:
			var ls := str((wl as Dictionary)["s"])
			if font.get_string_size(ls, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(m["fs"])).x > tw + 1.0:
				bad += tag + "line-too-wide "
		var text_bottom: float = py + float(m["top_pad"]) + float(d._max_lines) * float(m["lh"])
		if text_bottom > py + ph + 0.5:
			bad += tag + "text-overflow "
		# the portrait stays out of the text column and inside the screen's right side
		var sr := float(m["sr"])
		var pr: Rect2 = d._portrait_rect(W, H, px, py, pw, ph, tall, sr)
		if not tall:
			if pr.position.x < px + 0.030 * W + tw - 1.0:
				bad += tag + "portrait-over-text "
		else:
			if pr.end.y > py + ph * 0.40:
				bad += tag + "portrait-over-panel "
		if pr.end.x > W - minf(sr, 0.08 * W) + 0.5:
			bad += tag + "portrait-right "
		menu.close()
		await _frames(1)
		# cast mode ends with the dialogue
		if hud.cinematic or not hud._root.visible or touch.cinematic or not touch._root.visible or world.ui_open:
			bad += tag + "cast-not-restored "

		# choices: bigger touch targets, no overlap, never on the nameplate/panel
		var picked := {"v": ""}
		menu.choose("Elder Maren", "What will you hold to when you face Orsolo Vane?", [
			["I will meet him steel to steel.", func(): picked["v"] = "blade"],
			["I will try to reach the father before the magister.", func(): picked["v"] = "words"],
			["I will show him what the Wells truly hold.", func(): picked["v"] = "truth"],
			["I do not know yet. I will decide when I stand before him.", func(): picked["v"] = "unsure"],
		])
		d = _dlg()
		m = d._metrics()
		px = float(m["px"])
		py = float(m["py"])
		pw = float(m["pw"])
		ph = float(m["ph"])
		var tall2 := bool(m["tall"])
		u = float(m["u"])
		d.tap(Vector2(4, 4))
		var rects: Array = d.choice_rects()
		var panel := Rect2(px, py, pw, ph)
		var want_bh: float = (46.0 if tall2 else 34.0) * u
		var cfs_w: int = max(14, int(round((23.0 if tall2 else 20.0) * u)))
		if d.pages.is_empty() or d.choices.size() != 5:
			bad += tag + "choice-model(%d/%d) " % [d.pages.size(), d.choices.size()]
		if rects.size() != 5:
			bad += tag + "choice-count(%d) " % rects.size()
		for i in rects.size():
			var r: Rect2 = rects[i]
			if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > W + 0.5 or r.end.y > H + 0.5:
				bad += tag + "choice-off(%d) " % i
			if r.size.y < minf(want_bh, float(cfs_w) + 6.0) - 0.6:
				bad += tag + "choice-small(%d:%.1f<%.1f) " % [i, r.size.y, want_bh]
			if r.intersects(panel):
				bad += tag + "choice-over-panel(%d r=%s panel=%s H=%.1f lines=%d) " % [i, str(r), str(panel), H, int(d._max_lines)]
			if r.end.y > py - 2.0:
				bad += tag + "choice-on-nameplate(%d) " % i
			if r.position.y < H * 0.12 - 0.6:
				bad += tag + "choice-too-high(%d) " % i
			for j in range(i + 1, rects.size()):
				if r.intersects(rects[j] as Rect2):
					bad += tag + "choice-overlap "
		if sz == Vector2i(1280, 720) or sz == Vector2i(720, 1280):
			d.tap((rects[2] as Rect2).get_center())
			await _frames(1)
			if str(picked["v"]) != "truth" or menu.is_open() or not hud._root.visible or touch.cinematic:
				bad += tag + "choice-tap(%s) " % str(picked["v"])
		else:
			menu.close()
			await _frames(1)
	# narration / chapter title opens without errors and shows the narrator stage
	win.size = Vector2i(1280, 720)
	await _frames(3)
	menu.say("Prologue - The Four Lanterns", Data.PROLOGUE)
	var d2 = _dlg()
	var narr_ok: bool = d2.speaker == "" and d2.char_id == "" and d2.chapter != "" and d2.has_method("_draw_narration_emblem") and hud.cinematic and not hud._root.visible
	ok(narr_ok, "dialogue: a chapter title opens the narrator presentation (no portrait, emblem available) and hides the HUD", "speaker=%s char=%s chapter=%s" % [d2.speaker, d2.char_id, d2.chapter])
	d2.tap(Vector2(4, 4))
	d2.tap(Vector2(4, 4))
	await _frames(1)
	d2.tap(Vector2(4, 4))
	d2.tap(Vector2(4, 4))
	await _frames(1)
	menu.close()
	await _frames(1)

	# portrait and panel keep clear of a display safe area
	var pbad := ""
	for sz in [Vector2i(1280, 720), Vector2i(720, 1280)]:
		win.size = sz
		await _frames(3)
		var d3 = _dlg()
		d3.safe_override = {"left": 26.0, "top": 18.0, "right": 40.0, "bottom": 22.0}
		menu.say("Elder Maren", [LONG1])
		var m3: Dictionary = d3._metrics()
		var W3 := float(m3["w"])
		var H3 := float(m3["h"])
		var px3 := float(m3["px"])
		var py3 := float(m3["py"])
		var pw3 := float(m3["pw"])
		var ph3 := float(m3["ph"])
		var tall3 := bool(m3["tall"])
		var sr3 := float(m3["sr"])
		var t3 := str(sz) + ":"
		if px3 < 26.0 - 0.6 or px3 + pw3 > W3 - 40.0 + 0.6 or py3 + ph3 > H3 - 22.0 + 0.6:
			pbad += t3 + "panel-outside-safe "
		var p3: Rect2 = d3._portrait_rect(W3, H3, px3, py3, pw3, ph3, tall3, sr3)
		if p3.end.x > W3 - minf(sr3, 0.08 * W3) + 0.6:
			pbad += t3 + "portrait-under-cutout "
		if tall3 and p3.end.y > H3 - 22.0 + 0.6:
			pbad += t3 + "portrait-over-bottom "
		menu.close()
		d3.safe_override = null
		await _frames(1)
	win.size = orig
	await _frames(3)
	ok(pbad == "", "dialogue: the text panel stays inside the safe area and the portrait stays clear of a side cutout", pbad)
	ok(bad == "", "dialogue: at 16:9, 20:9, 4:3 and two portrait sizes the panel, text, portrait and five choices fit, stay tappable and clear the nameplate; the HUD and touch controls hide during dialogue and return afterwards", bad.substr(0, 600))

# ------------------------------------------------------------------ 5 NPC visuals
func _t_npc_visuals() -> void:
	print("\n-- NPC: sprite / shadow / label alignment and speech bubbles --")
	var bad := ""
	var n_count := 0
	for aid in ["village", "ruins", "caves", "tidewatch"]:
		await _fresh(aid, null, false, false)
		for n in world.npcs:
			n_count += 1
			var tag: String = str(aid) + "/" + str(n.npc_id) + ":"
			if n.sprite.texture == null or not str(n.sprite.texture.resource_path).contains("/npc_" + str(n.npc_id) + ".png"):
				bad += tag + "sprite "
			if n.sprite.position != Vector2.ZERO or n.sprite.offset != Vector2(-16, -n.foot):
				bad += tag + "sprite-origin "
			if n.shadow.position != Vector2.ZERO or n.shadow.z_index != -1 or n.shadow.texture == null:
				bad += tag + "shadow "
			if n.label.position.y != -64.0 or n.label.text != n.display_name:
				bad += tag + "label "
			# the label sits above the sprite art and the bubble above the label
			var art_top: float = n.sprite.offset.y
			var art_bot: float = art_top + 40.0
			if n.label.position.y + n.label.size.y > art_top + 0.5:
				bad += tag + "label-over-art "
			if n.foot != -art_top:
				bad += tag + "foot "
			# the collider sits on the feet at the body origin
			var cs: CollisionShape2D = null
			for c in n.get_children():
				if c is CollisionShape2D:
					cs = c
			if cs == null or cs.position != Vector2.ZERO or not (cs.shape is CircleShape2D) or not is_equal_approx((cs.shape as CircleShape2D).radius, 7.0):
				bad += tag + "collider "
			# barks: the bubble wraps and sizes to its text, and never covers the name
			var f: Font = n.bubble.get_theme_font("font")
			for i in 14:
				var txt: String = Data.npc_bark(str(n.npc_id), i)
				if txt == "":
					continue
				n.say(txt, 2800.0)
				if not n.bubble.visible or n.bubble.text != txt:
					bad += tag + "bark-hidden "
					continue
				var bw: float = n.bubble.size.x
				var bh: float = n.bubble.size.y
				if bw < 63.5 or bw > 208.5:
					bad += tag + "bubble-width(%.1f) " % bw
				if abs(n.bubble.position.x + bw * 0.5) > 0.01:
					bad += tag + "bubble-center "
				if n.bubble.position.y + bh > -65.5:
					bad += tag + "bubble-on-label(%.1f) " % (n.bubble.position.y + bh)
				if f != null:
					var tw: float = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9).x + 20.0
					var want_w: float = clampf(tw, 64.0, 208.0)
					if abs(bw - want_w) > 0.6:
						bad += tag + "bubble-fit(%.1f!=%.1f) " % [bw, want_w]
					if tw > 208.0:
						var mh: float = f.get_multiline_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, bw - 10.0, 9).y
						if bh < mh + 7.0 or n.bubble.autowrap_mode == TextServer.AUTOWRAP_OFF:
							bad += tag + "bubble-wrap(%.1f<%.1f) " % [bh, mh]
					elif bh > 36.0:
						bad += tag + "bubble-tall(%.1f) " % bh
				if not str(n.bubble.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER):
					bad += tag + "bubble-align "
			n.bubble.visible = false
	ok(n_count == 10 and bad == "", "npc: all 10 villagers have aligned sprite, shadow, name label and collider; speech bubbles size to every bark (wrapping within 208 px) and never cover the name", bad.substr(0, 500))

# ------------------------------------------------------------------ 6 NPC behaviour
func _safe_spot(aid: String, p: Vector2, rad: float) -> bool:
	if p.x < 26.0 or p.y < 26.0 or p.x > world.area_w - 26.0 or p.y > world.area_h - 26.0:
		return false
	if world._solid_hit(p + Vector2(0, 6.0), rad):
		return false
	for d in Data.areas[aid].get("doors", []):
		var ty := float(d.get("ty", d["y"]))
		var th := float(d.get("th", d["h"]))
		if world._is_interior_exit(d):
			ty = world._interior_exit_y() + 6.0
			th = 44.0
		if abs(p.x - float(d["x"])) < float(d["w"]) * 0.5 + 26.0 and abs(p.y - ty) < th * 0.5 + 26.0:
			return false
	return true

func _t_npc_behaviour() -> void:
	print("\n-- NPC: no chasing, leash bound, does not trap Ayla --")
	var bad := ""
	var tested := 0
	for aid in ["village", "ruins", "caves", "tidewatch"]:
		await _fresh(aid, null, false, false)
		for n in world.npcs.duplicate():
			if not is_instance_valid(n) or world.area_id != aid:
				continue
			tested += 1
			var tag: String = str(aid) + "/" + str(n.npc_id) + ":"
			# pick free approach spots: open ground, inside the area, clear of every door
			var dirs: Array = [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]
			var dir := Vector2(0, 1)
			var near_spot := Vector2.ZERO
			var far_spot := Vector2.ZERO
			var have_dir := false
			for d in dirs:
				var probe: Vector2 = n.position + (d as Vector2) * 52.0
				var farp: Vector2 = n.position + (d as Vector2) * 190.0
				if _safe_spot(aid, probe, 6.0) and _safe_spot(aid, farp, 25.0) and _safe_spot(aid, n.position + (d as Vector2) * 20.0, 6.0):
					dir = d
					near_spot = probe
					far_spot = farp
					have_dir = true
					break
			if not have_dir:
				continue
			# a nearby Ayla puts the villager in chat and the villager does not move
			player.position = near_spot
			player.velocity = Vector2.ZERO
			n.state = "idle"
			n.going = false
			n.next_at = world.now_ms + 1.0
			n.routine_next = 1e15
			n.look_at = 1e15
			n.bark_at = 1e15
			n.stuck = 0.0
			var p0: Vector2 = n.position
			var moved := 0.0
			var state_bad := false
			for i in 45:
				await get_tree().physics_frame
				moved = max(moved, n.position.distance_to(p0))
				if n.state != "chat":
					state_bad = true
			if moved > 0.75 or state_bad:
				bad += tag + "chat-moved(%.2f,%s) " % [moved, n.state]
			# when Ayla walks away the villager leaves chat and stays inside its leash
			player.position = far_spot
			player.velocity = Vector2.ZERO
			n.state = "idle"
			n.next_at = world.now_ms + 1.0
			n.routine_next = 1e15
			var bound: float = maxf(n.leash, n.home.distance_to(n.spot)) + 18.0
			var far_bad := false
			var target_bad := false
			for i in 150:
				await get_tree().physics_frame
				if n.position.distance_to(n.home) > bound:
					far_bad = true
				if n.state == "walk" and not n.going:
					var tbound: float = maxf(n.leash, n.home.distance_to(n.spot)) + 1.0
					if abs(n.tx - n.home.x) > tbound or abs(n.ty - n.home.y) > tbound:
						target_bad = true
			if n.state == "chat":
				bad += tag + "still-chat "
			if far_bad:
				bad += tag + "left-leash(%.1f>%.1f) " % [n.position.distance_to(n.home), bound]
			if target_bad:
				bad += tag + "target-outside-leash "
			# Ayla standing beside the villager can walk away freely
			var free_dirs := 0
			var tried_dirs := 0
			var best_mv := 0.0
			for d in dirs:
				var start: Vector2 = n.position + (d as Vector2) * 15.0
				# the walk-away path must be clear of door bands so Ayla cannot leave the area
				if not _safe_spot(aid, start, 2.0) or not _safe_spot(aid, start + (d as Vector2) * 50.0, 2.0):
					continue
				tried_dirs += 1
				if not is_instance_valid(n) or world.area_id != aid:
					break
				player.position = start
				player.velocity = Vector2.ZERO
				n.state = "chat"
				n.look_at = 1e15
				world.joystick_vec = (d as Vector2)
				for i in 26:
					await get_tree().physics_frame
					if world.area_id != aid or world.player == null:
						break
				world.joystick_vec = Vector2.ZERO
				if world.area_id != aid:
					bad += tag + "left-area "
					break
				player = world.player
				if is_instance_valid(player):
					player.velocity = Vector2.ZERO
					var mv: float = player.position.distance_to(start)
					best_mv = max(best_mv, mv)
					if mv >= 14.0:
						free_dirs += 1
			if free_dirs < 1 or best_mv < 14.0:
				bad += tag + "trapped(free=%d tried=%d best=%.1f) " % [free_dirs, tried_dirs, best_mv]
			if is_instance_valid(n):
				player.position = n.position + Vector2(-600, -600)
			player.velocity = Vector2.ZERO
	await _fresh("yard")
	ok(tested == 10 and bad == "", "npc: a villager near Ayla stays in chat without moving, does not follow her when she leaves, stays inside its leash, and Ayla can always walk away from any villager", bad.substr(0, 500))

# ------------------------------------------------------------------ 7 data preserved
func _t_data_preserved() -> void:
	print("\n-- data: dialogue, lore, areas and enemy definitions are unchanged --")
	ok(_md5("res://data/script.json") == SCRIPT_MD5, "data: script.json matches the Stage 46 baseline (Stage 45 dialogue kept, Emberdeep nodes added)", _md5("res://data/script.json"))
	ok(_md5("res://data/areas.json") == AREAS_MD5, "data: areas.json matches the Stage 46 baseline (Stage 45 layout kept, Emberdeep areas added)", _md5("res://data/areas.json"))
	ok(_md5("res://data/enemies.json") == ENEMIES_MD5, "data: enemies.json matches the Stage 46 baseline (Stage 45 enemies kept, Emberdeep enemies added)", _md5("res://data/enemies.json"))
	var dbad := ""
	for nid in ["maren", "tobin", "pip", "sera", "ashe", "hask", "bram_tidewatch", "dockmaster_fen", "nia", "gatewatch_orrin", "foreman_dalk", "rilla"]:
		if not Data.dialogue.has(nid) or str(Data.dialogue[nid].get("who", "")) == "":
			dbad += nid + " "
	ok(dbad == "" and Data.endings.size() == 4 and Data.ending_ids.size() == 4 and Data.PROLOGUE.size() == 3, "data: all 12 NPC dialogue nodes, four endings and the three prologue paragraphs are present", dbad)
	var cbad := ""
	var titles := {"maren": "Elder Maren", "tobin": "Tobin the Peddler", "pip": "Pip", "sera": "Archivist Sera", "ashe": "Ashe the Forgekeeper", "hask": "Warden Hask", "bram_tidewatch": "Bram Tidewatch", "dockmaster_fen": "Dockmaster Fen", "nia": "Nia"}
	for nid in titles.keys():
		if PortraitArt.char_for_title(str(titles[nid])) != str(nid):
			cbad += str(nid) + " "
	ok(cbad == "", "data: every NPC display name still maps to its portrait character", cbad)

# ------------------------------------------------------------------ 8 boss frame QA
func _qa_frame_group(tag0: String, mood: String, anim: String, arr: Array, px: int) -> Dictionary:
	var bad := ""
	var checked := 0
	if arr.is_empty():
		return {"bad": "%s/%s/%s:empty " % [tag0, mood, anim], "n": 0}
	var sigs := {}
	for i in arr.size():
		var tex = arr[i]
		var fn := str((tex as Texture2D).resource_path).get_file()
		var path := ProjectSettings.globalize_path("res://assets/tex/" + fn)
		var img := Image.load_from_file(path)
		var tag := "%s/%s/%s#%d " % [tag0, mood, anim, i]
		if img == null or img.is_empty():
			bad += tag + "missing "
			continue
		checked += 1
		var w := img.get_width()
		var h := img.get_height()
		if w != px or h != px:
			bad += tag + "size(%dx%d) " % [w, h]
		# 1) no frame touches its own border (nothing is clipped)
		var edge := 0
		for x in w:
			edge = maxi(edge, img.get_pixel(x, 0).a8)
			edge = maxi(edge, img.get_pixel(x, h - 1).a8)
		for y in h:
			edge = maxi(edge, img.get_pixel(0, y).a8)
			edge = maxi(edge, img.get_pixel(w - 1, y).a8)
		if edge > 70:
			bad += tag + "clipped(%d) " % edge
		# 2) sampled coverage, dark contour fraction and frame signature
		var n_op := 0
		var n_dark := 0
		var n_tot := 0
		var hsh := 0
		var step := 8 if px >= 128 else 4
		for gy in range(step / 2, h, step):
			for gx in range(step / 2, w, step):
				var c := img.get_pixel(gx, gy)
				n_tot += 1
				hsh = (hsh * 31 + (c.r8 + c.g8 * 3 + c.b8 * 7 + c.a8 * 11)) & 0x7fffffffffffffff
				if c.a8 > 140:
					n_op += 1
					if (0.299 * c.r8 + 0.587 * c.g8 + 0.114 * c.b8) < 60.0:
						n_dark += 1
		var cov := float(n_op) / float(maxi(1, n_tot))
		var dark := float(n_dark) / float(maxi(1, n_op))
		sigs[hsh] = true
		var min_cov: float = 0.04 if anim == "def" else 0.10
		if cov < min_cov:
			bad += tag + "blank(%.2f) " % cov
		if (anim == "idle" or anim == "hurt" or anim == "move") and dark < 0.08:
			bad += tag + "no-outline(%.2f) " % dark
	var n_fr: int = arr.size()
	var n_sig: int = sigs.size()
	if n_fr > 1:
		var need := 2
		if anim == "idle" or anim == "move":
			need = n_fr - 1
		elif anim == "def":
			need = 3
		if n_sig < need:
			bad += "%s/%s/%s:static(%d of %d distinct) " % [tag0, mood, anim, n_sig, n_fr]
	return {"bad": bad, "n": checked}

func _t_boss_frames() -> void:
	print("\n-- boss art: new atlases have no clipped frames, real motion and a dark contour --")
	var bad := ""
	var checked := 0
	# Veil Magister (vw_) and Drowned Bell (db_): 128x128 boss atlases, three phase moods
	for pair in [["veilwarden", "vw"], ["drownedbell", "db"]]:
		var type := str(pair[0])
		var pre := str(pair[1])
		for mood in ["m1", "m2", "m3"]:
			for anim in (Data.boss_counts(type) as Dictionary).keys():
				var arr: Array = Data.boss_frame_list(type, mood, str(anim))
				var res: Dictionary = _qa_frame_group(pre, mood, str(anim), arr, 128)
				bad += str(res["bad"])
				checked += int(res["n"])
	# Bramble Sentinel (bs_) and Tidebound Sentinel (ts_): 64x64 sentinel atlases
	for pair in [["bramble_sentinel", "bs"], ["tidebound_sentinel", "ts"]]:
		var stype := str(pair[0])
		var spre := str(pair[1])
		var counts: Dictionary = Data.enemy_counts(stype)
		var anims: Array = counts.keys()
		anims.sort()
		for anim in anims:
			var arr2: Array = []
			for i in int(counts[anim]):
				arr2.append(Data.tex("%s_%s_%d" % [spre, str(anim), i]))
			var res2: Dictionary = _qa_frame_group(spre, "", str(anim), arr2, 64)
			bad += str(res2["bad"])
			checked += int(res2["n"])
	# legacy atlases are untouched
	var lbad := ""
	for pair in [["gloomroot", "gl"], ["ashenwarden", "wd"]]:
		var arr3: Array = Data.boss_frame_list(str(pair[0]), "m1", "idle")
		for t in arr3:
			var p := ProjectSettings.globalize_path("res://assets/tex/" + str((t as Texture2D).resource_path).get_file())
			if not FileAccess.file_exists(p) or not str((t as Texture2D).resource_path).contains("/" + str(pair[1]) + "_"):
				lbad += str(pair[0]) + " "
	ok(bad == "" and checked > 250, "boss art: all %d frames of the new atlases (Veil Magister, Drowned Bell, Bramble and Tidebound Sentinels) sit fully inside their frame, are not blank, carry a dark contour and animate with distinct frames per motion" % checked, bad.substr(0, 700))
	ok(lbad == "", "boss art: Gloomroot and the Ashen Warden keep their original gl_/wd_ atlases", lbad)

# ------------------------------------------------------------------ 9 boss live
func _t_boss_live() -> void:
	print("\n-- bosses: live sprites play every animation, phases and the defeat animation --")
	await _fresh("yard")
	var gl = world.spawn_enemy("earth", "gloomroot", 330.0, 330.0, 0, false)
	var wd = world.spawn_enemy("fire", "ashenwarden", 300.0, 330.0, 0, false)
	var vw = world.spawn_enemy("fire", "veilwarden", 470.0, 330.0, 0, false)
	var db = world.spawn_enemy("water", "drownedbell", 400.0, 300.0, 0, false)
	var bs = world.spawn_enemy("earth", "bramble_sentinel", 420.0, 330.0, 0, false)
	var ts = world.spawn_enemy("water", "tidebound_sentinel", 460.0, 330.0, 0, false)
	var bad := ""
	var shots := 0
	for pair in [[gl, "gloomroot", "gl"], [wd, "ashenwarden", "wd"], [vw, "veilwarden", "vw"], [db, "drownedbell", "db"]]:
		var e = pair[0]
		var type := str(pair[1])
		var pre := str(pair[2])
		var counts: Dictionary = Data.boss_counts(type)
		for mood in ["m1", "m2", "m3"]:
			e.p2 = mood != "m1"
			e.p3 = mood == "m3"
			for anim in counts.keys():
				var arr: Array = Data.boss_frame_list(type, mood, str(anim))
				e._play(str(anim), true)
				for i in arr.size():
					e.anim_frame = i
					e._apply_frame()
					shots += 1
					var got: String = str(e.sprite.texture.resource_path).get_file() if e.sprite.texture != null else ""
					var want: String = str((arr[i] as Texture2D).resource_path).get_file()
					if got != want:
						bad += "%s/%s/%s#%d(%s) " % [pre, mood, str(anim), i, got]
						break
		# the idle and move animations advance on their own over time
		for anim in ["idle", "move"]:
			if not counts.has(anim):
				continue
			e.p2 = false
			e.p3 = false
			e._play(str(anim), true)
			var f0: String = str(e.sprite.texture.resource_path).get_file()
			e.anim_t = 0.0
			e._advance(float(e.anim_ms) * 1.2 + 1.0)
			var f1: String = str(e.sprite.texture.resource_path).get_file()
			if f0 == f1:
				bad += "%s/%s:stuck " % [pre, anim]
	var sbad := ""
	for pair in [[bs, "bramble", "bs"], [ts, "tidebound", "ts"]]:
		var e2 = pair[0]
		var pre2 := str(pair[2])
		for anim in ["idle", "move", "prep", "atk", "rec", "hurt", "def"]:
			var arr2: Array = e2.frames.get(anim, [])
			if arr2.size() != int(Data.en_fr["brute"][anim]):
				sbad += "%s/%s:count " % [pre2, anim]
			e2._play(anim, true)
			for i in arr2.size():
				e2.anim_frame = i
				e2._apply_frame()
				shots += 1
				var got2: String = str(e2.sprite.texture.resource_path).get_file() if e2.sprite.texture != null else ""
				var want2: String = str((arr2[i] as Texture2D).resource_path).get_file()
				if got2 != want2:
					sbad += "%s/%s#%d(%s) " % [pre2, anim, i, got2]
					break
		for anim in ["idle", "move", "atk"]:
			e2._play(anim, true)
			var g0: String = str(e2.sprite.texture.resource_path).get_file()
			e2.anim_t = 0.0
			e2._advance(float(e2.anim_ms) * 1.2 + 1.0)
			var g1: String = str(e2.sprite.texture.resource_path).get_file()
			if g0 == g1:
				sbad += "%s/%s:stuck " % [pre2, anim]
	ok(bad == "" and shots > 200, "bosses: live Gloomroot, Ashen Warden, Veil Magister and Drowned Bell render the exact frame of every animation in every phase mood, and idle/move advance over time (%d frames checked)" % shots, bad.substr(0, 500))
	ok(sbad == "", "bosses: live Bramble and Tidebound Sentinels render every action frame from their own atlases and advance over time", sbad.substr(0, 400))

	# phase presentation: the phase animation is shown and the HUD names the phase
	var pbad := ""
	for pair in [["gloomroot", "earth", 330.0, "_gloom_phase", "gl"], ["ashenwarden", "fire", 330.0, "_warden_phase", "wd"], ["veilwarden", "fire", 470.0, "_warden_phase", "vw"], ["drownedbell", "water", 400.0, "_bell_phase", "db"]]:
		await _fresh("yard")
		var b = world.spawn_enemy(str(pair[1]), str(pair[0]), float(pair[2]), 300.0, 0, false)
		await _frames(1)
		var n0: int = world._fx_anims.size() + world.hazards.size() + world.enemies.size()
		if b.has_method(str(pair[3])):
			b.call(str(pair[3]), world.now_ms, 2)
			b.step(16.0)
		else:
			pbad += str(pair[0]) + ":no-phase-fn "
			continue
		var n1: int = world._fx_anims.size() + world.hazards.size() + world.enemies.size()
		var tp: String = str(b.sprite.texture.resource_path).get_file() if b.sprite.texture != null else ""
		if not b.p2 or b.state != "phase" or not b.until > world.now_ms:
			pbad += "%s:state(%s,%s) " % [str(pair[0]), str(b.p2), str(b.state)]
		if not tp.begins_with(str(pair[4]) + "_m2_phase_"):
			pbad += "%s:phase-art(%s) " % [str(pair[0]), tp]
		if n1 <= n0:
			pbad += "%s:no-fx " % str(pair[0])
		hud.set_boss(b)
		hud.sync_world(world)
		var want_lbl := ""
		match str(pair[0]):
			"gloomroot": want_lbl = "Gloomroot  -  Phase 2"
			"ashenwarden": want_lbl = "Ashen Warden  -  Phase 2"
			"veilwarden": want_lbl = "Veil Magister  -  Phase 2"
			"drownedbell": want_lbl = "The Drowned Bell  -  Phase 2"
		if hud.boss_label.text != want_lbl or not hud.boss_label.visible or not hud.boss_bar.visible:
			pbad += "%s:hud(%s) " % [str(pair[0]), hud.boss_label.text]
	ok(pbad == "", "bosses: entering phase 2 shows the phase animation (m2_phase frames), adds phase effects and the HUD names the boss and its phase", pbad.substr(0, 500))

	# defeat animation: plays the def frames in one direction and advances
	await _fresh("yard")
	var dbad := ""
	for pair in [["gloomroot", "earth"], ["ashenwarden", "fire"], ["veilwarden", "fire"], ["drownedbell", "water"], ["bramble_sentinel", "earth"], ["tidebound_sentinel", "water"]]:
		var e = world.spawn_enemy(str(pair[1]), str(pair[0]), 400.0, 300.0, 0, false)
		e._set_def_anim()
		var d0: String = str(e.sprite.texture.resource_path).get_file() if e.sprite.texture != null else ""
		e.anim_t = 0.0
		e._advance(200.0)
		var d1: String = str(e.sprite.texture.resource_path).get_file() if e.sprite.texture != null else ""
		var pre := Data.boss_prefix(str(pair[0])) if e.boss else ("bs" if str(pair[0]) == "bramble_sentinel" else "ts")
		if not d0.contains(str(pre) + "_") or not d0.contains("_def_"):
			dbad += "%s:first(%s) " % [str(pair[0]), d0]
		if d0 == d1 or not d1.contains("_def_"):
			dbad += "%s:stuck(%s->%s) " % [str(pair[0]), d0, d1]
	ok(dbad == "", "bosses: every boss and sentinel plays its own defeat animation and advances through the frames", dbad)

# ------------------------------------------------------------------ 10 equipment in world
func _gear_ids(kind: String) -> Array:
	var out: Array = []
	for id in Data.items.keys():
		if str(Data.items[id].get("t", "")) == kind:
			out.append(str(id))
	out.sort()
	return out

func _t_equipment_world() -> void:
	print("\n-- equipment: live held weapon and worn gear for every combination --")
	await _fresh("yard")
	for id in Data.items.keys():
		var t := str(Data.items[id].get("t", ""))
		if t in ["weapon", "armor", "helmet", "accessory"]:
			State.give_item(str(id))
	var armors := _gear_ids("armor")
	var weapons := _gear_ids("weapon")
	var helmets := _gear_ids("helmet")
	var accs := _gear_ids("accessory")
	var bad := ""
	var combos := 0
	for armor in armors:
		State.equip(str(armor))
		for wid in weapons:
			State.equip(str(wid))
			player.refresh_gear()
			await _frames(1)
			combos += 1
			var tag := "%s+%s:" % [armor, wid]
			var wk: String = player.weapon_kind()
			var skinp: String = str(player.sprite.texture.resource_path) if player.sprite.texture != null else ""
			if not skinp.contains("/skins/" + str(armor) + "/"):
				bad += tag + "skin(%s) " % skinp
			if wk == "sword":
				if player.held_weapon.visible:
					bad += tag + "sword-overlay-visible "
				if skinp.contains("noweapon"):
					bad += tag + "sword-noweapon-frames "
			else:
				if not player.held_weapon.visible:
					bad += tag + "no-overlay "
				else:
					var hp: String = str(player.held_weapon.texture.resource_path) if player.held_weapon.texture != null else ""
					if not hp.contains("/wp_" + wk):
						bad += tag + "overlay-tex(%s) " % hp
					if player.held_weapon.position.distance_to(player._grip_local()) > 0.01:
						bad += tag + "not-in-hand "
					var auc: float = float(player._pose_at(player.anim, player.anim_dir, player.anim_frame).get("a", 0.0))
					if abs(player.held_weapon.rotation - auc) > 0.001:
						bad += tag + "angle "
				if not skinp.contains("noweapon"):
					bad += tag + "no-noweapon-frames "
		# every helmet and accessory on this armor
		for hid in helmets:
			if State.data["eq"].get("helmet", "") != "":
				State.equip(str(State.data["eq"]["helmet"]))
			State.equip(str(hid))
			player.refresh_gear()
			await _frames(1)
			combos += 1
			var hn: Sprite2D = player.helmet_node
			if not hn.visible or hn.texture == null:
				bad += "%s+%s:helmet-hidden " % [armor, hid]
			elif hn.position.y > -6.0 or hn.position.y < -28.0:
				bad += "%s+%s:helmet-pos(%s) " % [armor, hid, str(hn.position)]
		for aid in accs:
			if State.data["eq"].get("accessory", "") != "":
				State.equip(str(State.data["eq"]["accessory"]))
			State.equip(str(aid))
			player.refresh_gear()
			await _frames(1)
			combos += 1
			var an: Sprite2D = player.accessory_node
			if not an.visible or an.texture == null:
				bad += "%s+%s:accessory-hidden " % [armor, aid]
			elif an.position.y > 8.0 or an.position.y < -28.0 or absf(an.position.x) > 12.0:
				bad += "%s+%s:accessory-pos(%s) " % [armor, aid, str(an.position)]
	# the held weapon goes behind the hero when facing up and in front otherwise
	State.equip("gale_spear")
	player.refresh_gear()
	await _frames(1)
	player.anim_dir = "up"
	player._update_held_weapon()
	var z_up: int = player.held_weapon.z_index
	player.anim_dir = "down"
	player._update_held_weapon()
	var z_down: int = player.held_weapon.z_index
	ok(z_up == -1 and z_down == 3, "equipment: a held spear is drawn behind Ayla when she faces up and in front when she faces down", "up=%d down=%d" % [z_up, z_down])
	# unequip falls back to the resting sword frames and an empty head / neck
	State.data["eq"]["weapon"] = ""
	State.data["eq"]["helmet"] = ""
	State.data["eq"]["accessory"] = ""
	player.refresh_gear()
	await _frames(1)
	var skin_home: String = str(player.sprite.texture.resource_path) if player.sprite.texture != null else ""
	ok(not player.held_weapon.visible and player.weapon_kind() == "sword" and not skin_home.contains("noweapon") and not player.helmet_node.visible and not player.accessory_node.visible,
		"equipment: leaving the weapon, helmet and accessory slots empty draws the resting sword, hides the overlay and hides both worn layers")
	ok(bad == "" and combos >= 40, "equipment: all %d live world combinations (armor x weapon, armor x helmet, armor x accessory) show the right skin, held weapon in the hand at the pose angle, and worn helmet/accessory over the head and neck" % combos, bad.substr(0, 600))

# ------------------------------------------------------------------ 11 doors
func _t_doors() -> void:
	print("\n-- doors: data matrix and live teleport for every door --")
	await _fresh("village")
	var data_bad := ""
	var n_doors := 0
	for aid in Data.areas.keys():
		var ar: Dictionary = Data.areas[aid]
		for d in ar.get("doors", []):
			n_doors += 1
			var to := str(d["to"])
			var sp: Array = d["sp"]
			if not Data.areas.has(to):
				data_bad += "%s->%s:missing " % [aid, to]
				continue
			var t: Dictionary = Data.areas[to]
			var tsz: Array = t.get("size", [640, 360])
			var tw: float = float(tsz[0])
			var th: float = float(tsz[1])
			if float(sp[0]) < 0.0 or float(sp[0]) > tw or float(sp[1]) < 0.0 or float(sp[1]) > th:
				data_bad += "%s->%s:sp-outside(%s) " % [aid, to, str(sp)]
			var back := false
			for r in t.get("doors", []):
				if str(r["to"]) == str(aid):
					back = true
			if not back:
				data_bad += "%s->%s:no-return-door " % [aid, to]
	ok(data_bad == "" and n_doors >= 20, "doors: every one of the %d doors points at an existing area, arrives inside the target area, and the target has a door back" % n_doors, data_bad)

	var live_bad := ""
	var tested := 0
	var bounced := 0
	for aid in Data.areas.keys():
		await _fresh(str(aid), null, true)
		var ar: Dictionary = Data.areas[aid]
		for d in ar.get("doors", []):
			var to := str(d["to"])
			var sp: Array = d["sp"]
			var ty := float(d.get("ty", d["y"]))
			var th := float(d.get("th", d["h"]))
			if world._is_interior_exit(d):
				ty = world._interior_exit_y() + 6.0
				th = 44.0
			world.changing = false
			player.position = Vector2(float(d["x"]), ty)
			player.velocity = Vector2.ZERO
			world.check_world()
			await _frames(2)
			tested += 1
			var tag := "%s->%s: " % [aid, to]
			if world.area_id != to:
				live_bad += tag + "not-arrived(%s) " % world.area_id
				continue
			var np = world.player
			var want := Vector2(float(sp[0]), float(sp[1]))
			if np.position.distance_to(want) > 0.6:
				live_bad += tag + "spawn(%s want %s) " % [str(np.position), str(want)]
			if world._solid_hit(np.position + Vector2(0, 9.0), 5.0):
				live_bad += tag + "spawn-in-solid "
			if menu.is_open() or np.dead:
				live_bad += tag + "ui-or-dead "
			# arriving must not immediately fire another door
			var after: String = world.area_id
			world.changing = false
			world.check_world()
			await _frames(2)
			if world.area_id != after:
				bounced += 1
				live_bad += tag + "bounce(%s) " % world.area_id
			# go back to the source area for the next door
			world.load_area(str(aid), null)
			world.intro_shown_this_session = true
			world.timers.clear()
			await _frames(2)
			player = world.player
			player.velocity = Vector2.ZERO
	await _fresh("village")
	ok(live_bad == "" and tested >= 20, "doors: all %d doors teleport live to their target at the listed arrival point, the arrival is on free ground, and arriving never triggers a door straight back (no ping-pong)" % tested, live_bad.substr(0, 600))

# ------------------------------------------------------------------ 12 prompt
func _t_prompt() -> void:
	print("\n-- interaction prompt: radius, text, debounce and no double fire from touch --")
	await _fresh("village", null, false, false)
	var sign_poi = null
	for o in world.pois:
		if str(o.get("kind", "")) == "sign":
			sign_poi = o
			break
	ok(sign_poi != null, "prompt: the village has a readable sign")
	if sign_poi == null:
		return
	var pos := Vector2(float(sign_poi["x"]), float(sign_poi["y"]))
	var centre := Vector2(world.area_w * 0.5, world.area_h * 0.5)
	var dir := (centre - pos).normalized()
	if dir.length() < 0.5:
		dir = Vector2(0, 1)
	var near_pt := Vector2.ZERO
	var far_pt := Vector2.ZERO
	var found := false
	for off in [dir, Vector2(dir.y, -dir.x), Vector2(-dir.y, dir.x), -dir]:
		var np: Vector2 = pos + (off as Vector2) * 26.0
		var fp: Vector2 = pos + (off as Vector2) * 70.0
		world.load_area("village", [np.x, np.y])
		world.intro_shown_this_session = true
		world.timers.clear()
		await _frames(2)
		player = world.player
		for e in world.enemies.duplicate():
			world.remove_enemy(e)
		player.position = np
		world.check_world()
		var ok_near: bool = world.area_id == "village" and world.near == sign_poi
		if not ok_near:
			continue
		player.position = fp
		world.changing = false
		world.check_world()
		if world.area_id == "village" and world.near != sign_poi:
			near_pt = np
			far_pt = fp
			found = true
			break
	var pbad := ""
	if not found:
		pbad += "no-clear-spot "
	else:
		player.position = near_pt
		player.velocity = Vector2.ZERO
		world.changing = false
		world.check_world()
		await _frames(1)
		if world.near != sign_poi:
			pbad += "near-lost "
		if hud.prompt_label.text != "F / USE: " + str(sign_poi["label"]):
			pbad += "prompt-text(%s) " % hud.prompt_label.text
		# debounce: a second press inside 350 ms does not fire again
		world.last_interact_ms = world.now_ms - 1000.0
		world.interact_near()
		await _frames(1)
		var opened1: bool = menu.is_open() and world.ui_open
		menu.close()
		await _frames(1)
		player.position = far_pt
		world.changing = false
		world.check_world()
		await _frames(1)
		if world.near == sign_poi or hud.prompt_label.text != "":
			pbad += "far-still-prompt(%s) " % hud.prompt_label.text
		player.position = near_pt
		player.velocity = Vector2.ZERO
		world.changing = false
		world.check_world()
		await _frames(1)
		hud.set_prompt("F / USE: " + str(sign_poi["label"]))
		world.last_interact_ms = world.now_ms
		world.interact_near()
		await _frames(1)
		var opened2: bool = menu.is_open()
		if opened2:
			pbad += "debounce-fail "
		# touch USE while a menu is open never interacts
		world.ui_open = true
		world.last_interact_ms = world.now_ms - 1000.0
		touch._press_action("use")
		await _frames(1)
		var opened3: bool = menu.is_open()
		world.ui_open = false
		if opened3:
			pbad += "use-through-ui "
		# after the debounce window the same prompt works again
		world.last_interact_ms = world.now_ms - 400.0
		world.interact_near()
		await _frames(1)
		var opened4: bool = menu.is_open()
		menu.close()
		await _frames(1)
		if not opened1 or not opened4:
			pbad += "interact(%s,%s) " % [str(opened1), str(opened4)]
	ok(pbad == "", "prompt: it appears within the 42 px radius with the F / USE text, clears when Ayla walks away, ignores a second press inside 350 ms, and the touch USE button never fires through an open menu", pbad)
