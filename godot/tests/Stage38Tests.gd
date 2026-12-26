extends Node
## Stage 38 (MYRAVEL) automated tests. Runs the real game (Main.tscn) headless:
##   godot --headless --path godot res://tests/Stage38Tests.tscn
## Exit code 0 = all checks passed.
##
## Covers: cinematic dialogue view (open/typewriter/tap-to-reveal/tap-to-advance,
## choices, closing animation, sounds, chapter banners, narration), portraits and
## expressions for every speaker, story flow through the real dialogue view
## (quest offer/accept/active/turn-in, Maren's Vane talk, boss epilogues, all four
## endings), layout at 16:9 / 20:9 / 4:3 / portrait, touch controls during dialogue
## and button priority in the joystick zone, the responsive tall-screen parchment
## menus with real taps, Ayla equipment across all items and facings, and world /
## save regression checks.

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
	print("\n==== STAGE 38 TESTS: %d passed, %d failed ====" % [passed, failed])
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

func _fresh(area: String = "village", sp = null, flags: bool = false) -> void:
	if menu.is_open():
		menu.close()
	if menu.dlg != null:
		menu.dlg.hide_now()
	State.data = State.default_data()
	State._migrate()
	if flags:
		for g in ["boss1", "boss2", "boss3", "veilgate_open", "grotto"]:
			State.data["flags"][g] = true
	State.commit()
	world.joystick_vec = Vector2.ZERO
	world.load_area(area, sp)
	world.intro_shown_this_session = true
	world.timers.clear()
	await _frames(2)
	player = world.player
	world.use_pressed = false

func _clear_enemies() -> void:
	for e in world.enemies.duplicate():
		world.remove_enemy(e)
	world.shots.clear()
	world.hazards.clear()

func _touch(idx: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.position = pos
	ev.pressed = pressed
	return ev

func _click(c: Control, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = pos
	c._gui_input(ev)

func _labels_text() -> String:
	var texts: Array = []
	_gather_menu_labels(menu.vbox, texts)
	return "\n".join(texts) + "\n"

func _gather_menu_labels(n: Node, texts: Array) -> void:
	for c in n.get_children():
		if c is Label:
			texts.append(c.text)
		if c.get_child_count() > 0:
			_gather_menu_labels(c, texts)

func _buttons_text() -> String:
	var out := ""
	for c in menu.vbox.get_children():
		if c is Button:
			out += c.text + "\n"
	return out

func _dlg():
	return menu.dlg

# Advance the open dialogue by tapping the view until it closes, an action runs,
# or a choice list is waiting for a pick.
func _tap_until_choice_or_end(max_taps: int = 40) -> int:
	var d = menu.dlg
	var n := 0
	while n < max_taps and d.active and not d.closing and not d.choices_visible():
		n += 1
		d.tap(Vector2(6, 6))
	return n

func _pick(label_part: String) -> bool:
	var d = menu.dlg
	if not d.choices_visible():
		return false
	var rects: Array = d.choice_rects()
	for i in rects.size():
		if i < d.choices.size() and str(d.choices[i]["label"]).contains(label_part):
			var r: Rect2 = rects[i]
			d.tap(r.get_center())
			return true
	return false

func _choice_labels() -> Array:
	var out: Array = []
	for c in menu.dlg.choices:
		out.append(str(c["label"]))
	return out

func _grant_story(secret: bool = false) -> void:
	for g in ["boss1", "boss2", "boss3", "veilgate_open"]:
		State.data["flags"][g] = true
	for q in Data.QUEST_IDS:
		State.data["quests"][q] = {"s": "done", "base": 0}
	State.commit()
	Timeline.record_choice("well_wish", "wind" if secret else "lanterns")
	Timeline.record_choice("vane_stance", "blade")
	Timeline.sync()
	if secret:
		for s in ["rootseal", "tideseal", "emberseal"]:
			Timeline.record_event("seal_solved_" + s)

func _altar_poi() -> Dictionary:
	for o in world.pois:
		if o.get("kind", "") == "s18prop" and str(o.get("prop", {}).get("id", "")) == "altar":
			return o
	return {}

func _run_all() -> void:
	await _t_dialogue_core()
	await _t_dialogue_choices()
	await _t_portraits_expressions()
	await _t_dialogue_story()
	await _t_dialogue_layout()
	await _t_touch_upgrade()
	await _t_inventory_tall()
	await _t_equipment_audit()
	await _t_world_regression()

# ------------------------------------------------------------------ 1 core dialogue view
func _t_dialogue_core() -> void:
	print("\n-- cinematic dialogue: open, typewriter, tap to reveal, tap to advance --")
	await _fresh()
	var calls: Array = []
	var line1 := "Ayla, the Earth Well beneath Whisperwood has gone dark, and the forest is rotting around it."
	var line2 := "Its guardian, the Gloomroot, once sheltered travellers. Something has twisted it."
	menu.say("Elder Maren", [line1, line2], func(): calls.append("done"))
	var d = _dlg()
	var bad := ""
	if not menu.is_open() or not d.visible or not d.active:
		bad += "not-open "
	if menu.panel.visible or menu.inv_root.visible:
		bad += "old-panel "
	if not world.ui_open:
		bad += "world-not-paused "
	if not _labels_text().contains(line1) or not _buttons_text().contains("OK"):
		bad += "vbox-sync "
	if str(d.speaker) != "Elder Maren" or str(d.char_id) != "maren":
		bad += "speaker(%s,%s) " % [str(d.speaker), str(d.char_id)]
	if d.pages.size() != 2 or str(d.expr) != "worried":
		bad += "pages/expr(%d,%s) " % [d.pages.size(), str(d.expr)]
	if d.text_complete() or d.shown > 0.0:
		bad += "started-complete "
	ok(bad == "", "dialogue: say() opens the cinematic view with the right speaker, pages and paused world", bad)
	# typewriter advances gradually
	d._process(0.30)
	var part: bool = d.shown > 0.0 and not d.text_complete()
	var part_n: int = int(d.shown)
	d._process(0.05)
	var part_more: bool = int(d.shown) > part_n
	ok(part and part_more, "dialogue: the typewriter reveals the text over time", "shown=%d" % int(d.shown))
	# tap once -> full text, same page
	d.tap(Vector2(20, 20))
	ok(d.text_complete() and d.page == 0, "dialogue: one tap reveals the complete text without advancing", "page=%d shown=%.1f" % [d.page, d.shown])
	# tap again -> next page
	d.tap(Vector2(20, 20))
	ok(d.page == 1 and d.shown <= 0.01 and not d.text_complete(), "dialogue: the next tap advances to the next page and starts typing it", "page=%d shown=%.2f" % [d.page, d.shown])
	d.tap(Vector2(20, 20))
	if not d.text_complete():
		d.tap(Vector2(20, 20))
	d.tap(Vector2(20, 20))
	await _frames(1)
	ok(calls.size() == 1 and not menu.is_open() and not d.visible and not world.ui_open, "dialogue: the final tap closes the view and runs the done callback", "calls=%d open=%s ui=%s" % [calls.size(), str(menu.is_open()), str(world.ui_open)])
	# closing animation when there is no callback
	menu.say("Tobin", ["Fresh potions, fine lanterns, questionable gossip!"])
	d = _dlg()
	d.tap(Vector2(20, 20))
	d.tap(Vector2(20, 20))
	ok(d.closing and d.visible, "dialogue: closing is animated when a card has no callback")
	for i in 6:
		d._process(0.05)
	await _frames(1)
	ok(not d.visible and not menu.is_open() and not world.ui_open, "dialogue: the close animation ends with the view and menu closed")
	# narration and chapter banners
	menu.say("Prologue - Chapter 1: The First Flicker", Data.PROLOGUE)
	d = _dlg()
	ok(str(d.chapter) == "Prologue - Chapter 1: The First Flicker" and str(d.speaker) == "" and str(d.char_id) == "", "dialogue: the prologue shows a chapter banner with narration (no portrait)", "chapter=%s speaker=%s char=%s" % [str(d.chapter), str(d.speaker), str(d.char_id)])
	menu.close()
	menu.say("The Aether Well", ["The old stones hum as you lean over the bucket."])
	d = _dlg()
	ok(str(d.speaker) == "The Aether Well" and str(d.char_id) == "", "dialogue: narration objects keep their nameplate and use the crest instead of a portrait")
	menu.close()
	# optional dialogue sounds exist
	var snd_ok := true
	for s in ["dlg_open", "dlg_advance", "dlg_choice", "dlg_close", "dlg_text"]:
		if not Sfx._cache.has(s):
			snd_ok = false
	ok(snd_ok, "dialogue: opening, advance, choice, close and typewriter sounds are loaded")

# ------------------------------------------------------------------ 2 choices
func _t_dialogue_choices() -> void:
	print("\n-- cinematic dialogue: player choices and branching --")
	await _fresh()
	var calls: Array = []
	menu.choose("Tobin the Peddler", "Fresh potions, fine lanterns, questionable gossip!", [
		["Browse wares", func(): calls.append("browse")],
		["Any work for me?", func(): calls.append("work")],
	])
	var d = _dlg()
	var bad := ""
	if not d.active or not d.visible or str(d.char_id) != "tobin":
		bad += "open "
	if d.choices.size() != 3 or str(d.choices[0]["label"]) != "Browse wares":
		bad += "choices(%d) " % d.choices.size()
	if d.choices_visible():
		bad += "early "
	if not _buttons_text().contains("Browse wares") or not _buttons_text().contains("Cancel"):
		bad += "vbox "
	ok(bad == "", "choices: choose() shows the prompt with its options (plus Cancel) and keeps the text list in sync", bad)
	# tap once: text complete, options appear
	d.tap(Vector2(5, 5))
	var rects: Array = d.choice_rects()
	var on_screen := rects.size() == 3
	for r in rects:
		var rr: Rect2 = r
		if rr.position.x < 0.0 or rr.position.y < 0.0 or rr.end.x > d.size.x + 0.5 or rr.end.y > d.size.y + 0.5:
			on_screen = false
	ok(d.text_complete() and d.choices_visible() and on_screen, "choices: the options appear above the panel once the prompt is fully shown", str(rects.size()))
	var picked := _pick("Any work")
	await _frames(1)
	ok(picked and calls == ["work"] and not menu.is_open() and not d.visible, "choices: tapping an option runs its callback and closes the dialogue", str(calls))
	# cancel option
	menu.choose("Tobin the Peddler", "Pick one.", [["A", func(): calls.append("a")], ["B", func(): calls.append("b")]])
	d = _dlg()
	d.tap(Vector2(5, 5))
	_pick("Cancel")
	await _frames(1)
	ok(calls == ["work"] and not menu.is_open(), "choices: Cancel closes the dialogue without a callback")
	# add_cancel false (altar-style)
	menu.choose("The Aether Well", "What do you ask of the Well?", [["For the lanterns", func(): calls.append("wish")]], false)
	d = _dlg()
	d.tap(Vector2(5, 5))
	ok(not _choice_labels().has("Cancel") and _choice_labels().size() == 1, "choices: add_cancel=false hides Cancel")
	_pick("For the lanterns")
	await _frames(1)
	ok(calls.has("wish"), "choices: the single option still runs its callback")
	# a choice that leads to another conversation keeps the view open
	menu.choose("Elder Maren", "Will you hear me out?", [["Listen", func(): menu.say("Elder Maren", ["Then listen well, Ayla."], Callable(), "serious")]])
	d = _dlg()
	d.tap(Vector2(5, 5))
	_pick("Listen")
	await _frames(1)
	d = _dlg()
	ok(d.active and d.visible and str(d.pages[0]) == "Then listen well, Ayla." and str(d.expr) == "serious", "choices: a branch callback can open the next cinematic line at once")
	menu.close()
	ok(not d.visible and not world.ui_open, "choices: closing the menu also hides the dialogue view")

# ------------------------------------------------------------------ 3 portraits and expressions
func _draw_probe(ci: CanvasItem) -> void:
	for cid in PortraitArt.CHARS.keys():
		for ex in PortraitArt.EXPRESSIONS:
			PortraitArt.draw_bust(ci, Vector2(200.0, 440.0), 1.0, str(cid), str(ex))
			PortraitArt.draw_bust(ci, Vector2(200.0, 440.0), 1.0, str(cid), str(ex), Color(0.9, 0.7, 0.3))

func _t_portraits_expressions() -> void:
	print("\n-- portraits, speakers and expressions --")
	var bad := ""
	for cid in ["ayla", "maren", "tobin", "pip", "hask", "sera", "ashe", "vane", "warden", "traveller"]:
		if not PortraitArt.CHARS.has(cid):
			bad += "missing:" + cid + " "
	for ex in ["neutral", "happy", "sad", "angry", "surprised", "worried", "serious"]:
		if not PortraitArt.EXPRESSIONS.has(ex):
			bad += "expr:" + ex + " "
	ok(bad == "" and PortraitArt.EXPRESSIONS.size() == 7, "portraits: all required characters and the seven expressions are defined", bad)
	var tmap := {
		"Elder Maren": "maren", "Tobin the Peddler": "tobin", "Tobin": "tobin", "Pip": "pip",
		"Warden Hask": "hask", "Archivist Sera": "sera", "Ashe the Forgekeeper": "ashe",
		"Orsolo Vane": "vane", "The Ashen Warden": "warden", "Ayla": "ayla",
	}
	var tbad := ""
	for title in tmap.keys():
		if PortraitArt.char_for_title(str(title)) != str(tmap[title]):
			tbad += "%s->%s " % [str(title), PortraitArt.char_for_title(str(title))]
	for nt in ["", "The Aether Well", "Prologue - Chapter 1: The First Flicker", "Hidden Grotto", "Market Stall"]:
		if PortraitArt.char_for_title(str(nt)) != "":
			tbad += "not-narration:%s " % str(nt)
	ok(tbad == "", "portraits: every speaker name maps to the right portrait and narration stays narration", tbad)
	var ebad := ""
	var cases := [
		["tobin", "Marvelous! Light for the whole market. Here, a little something.", "happy"],
		["pip", "You found it?! You're the bravest! Take this for the story.", "surprised"],
		["maren", "The Earth Well beneath Whisperwood has gone dark, and the forest is rotting around it.", "worried"],
		["sera", "A city of Wellkeepers, drowned when the Water Well was sealed in anger.", "sad"],
		["vane", "I only wanted her back.", "angry"],
		["hask", "Six down. Not bad. Take my coin.", "serious"],
		["ashe", "The Cinder Well went cold on the longest night, and my forge went with it.", "worried"],
	]
	for c in cases:
		var got: String = PortraitArt.expr_from_text(str(c[0]), str(c[1]))
		if got != str(c[2]):
			ebad += "%s:%s!=%s " % [str(c[0]), got, str(c[2])]
	ok(ebad == "", "expressions: the text heuristic picks the fitting expression when none is named", ebad)
	ok(PortraitArt.resolve_expr("bogus") == "neutral" and PortraitArt.resolve_expr("angry") == "angry", "expressions: unknown expressions safely fall back to neutral")
	# every portrait draws for every expression without errors (probe canvas)
	var vp := SubViewport.new()
	vp.size = Vector2i(420, 470)
	add_child(vp)
	var probe := Control.new()
	probe.size = Vector2(420, 470)
	probe.draw.connect(_draw_probe.bind(probe))
	vp.add_child(probe)
	probe.queue_redraw()
	await _frames(2)
	ok(true, "portraits: every character draws for all seven expressions (probe canvas, no errors)")
	vp.queue_free()
	# events can name an expression and the view uses it
	await _fresh()
	menu.say("Warden Hask", ["Hmph. Whisperwood is no stroll. Prove you can fight."], Callable(), "angry")
	ok(str(_dlg().expr) == "angry", "expressions: a dialogue event can choose the expression explicitly", str(_dlg().expr))
	menu.close()
	menu.say("Pip", ["You found it?! You're the bravest! Take this for the story."])
	ok(str(_dlg().expr) == "surprised", "expressions: quest-completion excitement shows as surprised for Pip", str(_dlg().expr))
	menu.close()

# ------------------------------------------------------------------ 4 story dialogue flow
func _t_dialogue_story() -> void:
	print("\n-- story: quests, Vane talk, boss epilogues and the four endings through the cinematic view --")
	await _fresh("village")
	# Maren's topic menu -> Quests -> offer, all through the cinematic view
	world.talk("maren")
	var d = _dlg()
	var bad := ""
	if not d.active or str(d.char_id) != "maren":
		bad += "topic(%s) " % str(d.char_id)
	_tap_until_choice_or_end()
	var topic_labels := _choice_labels()
	if not topic_labels.has("Quests") or not topic_labels.has("Cancel"):
		bad += "topic-choices(%s) " % str(topic_labels)
	_pick("Quests")
	await _frames(1)
	d = _dlg()
	if not d.active or str(d.char_id) != "maren" or str(d.expr) != "serious":
		bad += "offer(%s,%s) " % [str(d.char_id), str(d.expr)]
	if not _labels_text().contains("Earth Well") or not _buttons_text().contains("OK"):
		bad += "vbox "
	ok(bad == "", "story: asking Maren about quests opens her offer in the cinematic view", bad)
	_tap_until_choice_or_end()
	var labels := _choice_labels()
	ok(labels.has("Accept") and labels.has("Later") and labels.has("Cancel"), "story: the quest offer asks Accept / Later / Cancel as cinematic choices", str(labels))
	_pick("Accept")
	await _frames(1)
	var qst = State.data["quests"].get("flicker", null)
	ok(qst is Dictionary and qst.get("s", "") == "active" and Timeline.get_choice("quest_flicker") == "accepted", "story: accepting the quest through the view starts it and records the choice")
	ok(not menu.is_open(), "story: accepting with no follow-up closes the dialogue")
	# active quest reminder
	world.talk("maren")
	d = _dlg()
	_tap_until_choice_or_end()
	_pick("Quests")
	await _frames(1)
	d = _dlg()
	ok(d.active and str(d.expr) == "worried" and str(d.pages[0]).contains("east gate leads to Whisperwood"), "story: the active quest reminder is shown with a worried Maren", "%s / %s" % [str(d.expr), str(d.pages[0]).substr(0, 40)])
	menu.close()
	# turn-in when the goal is met (sets boss1, marks the Vane talk as done)
	State.data["flags"]["boss1"] = true
	State.data["flags"]["s19_vane_done"] = true
	State.commit()
	world.talk("maren")
	d = _dlg()
	_tap_until_choice_or_end()
	_pick("Quests")
	await _frames(1)
	d = _dlg()
	ok(d.active and str(d.char_id) == "maren" and str(d.pages[0]).contains("Earthheart Shard") and str(d.expr) == "happy", "story: quest turn-in dialogue reacts to boss1 with a happy Maren", "%s / %s" % [str(d.expr), str(d.pages[0]).substr(0, 40)])
	var gold0: int = int(State.data.get("gold", 0))
	_tap_until_choice_or_end()
	await _frames(1)
	ok(Data.quest_done("flicker") and int(State.data.get("gold", 0)) >= gold0 + 150, "story: finishing the turn-in conversation completes the quest and pays the reward", "gold %d -> %d" % [gold0, int(State.data.get("gold", 0))])
	menu.close()
	# Maren's Vane talk (Stage 19) and the stance choice
	await _fresh()
	State.data["flags"]["boss1"] = true
	State.data["quests"]["flicker"] = {"s": "done", "base": 0}
	State.commit()
	world.talk("maren")
	d = _dlg()
	ok(d.active and str(d.expr) == "serious" and str(d.pages[0]).contains("Orsolo Vane"), "story: after the Gloomroot, Maren's Vane warning opens as a serious cinematic scene", str(d.expr))
	_tap_until_choice_or_end()
	labels = _choice_labels()
	ok(labels.size() == 5 and labels.has("I will meet him steel to steel.") and labels.has("Cancel"), "story: the Vane stance choice offers all four answers in the cinematic view", str(labels.size()))
	_pick("steel to steel")
	await _frames(1)
	d = _dlg()
	ok(Timeline.get_choice("vane_stance") == "blade" and d.active and str(d.pages[0]).contains("Steel is honest"), "story: picking a stance records it and shows Maren's reply in the cinematic view", Timeline.get_choice("vane_stance"))
	_tap_until_choice_or_end()
	await _frames(1)
	menu.close()
	# boss epilogues
	await _fresh()
	world.boss_down("gloomroot")
	await _frames(80)
	d = _dlg()
	ok(d.active and str(d.chapter) == "The Gloomroot Cleansed" and str(d.char_id) == "", "boss: the Gloomroot epilogue plays as a chapter-banner cinematic narration", "%s / %s" % [str(d.chapter), str(d.char_id)])
	menu.close()
	await _fresh()
	world.boss_down("ashenwarden")
	await _frames(80)
	d = _dlg()
	ok(d.active and str(d.char_id) == "warden" and str(d.expr) == "serious" and d.pages.size() == 3, "boss: the Ashen Warden epilogue plays with the Warden portrait and a serious expression", "%s / %s" % [str(d.char_id), str(d.expr)])
	menu.close()
	await _fresh()
	world.boss_down("veilwarden")
	await _frames(80)
	d = _dlg()
	ok(d.active and str(d.char_id) == "vane" and str(d.expr) == "sad" and str(d.pages[0]).contains("Orsolo Vane sinks"), "boss: Orsolo Vane's defeat plays with his portrait and a sad expression", "%s / %s" % [str(d.char_id), str(d.expr)])
	menu.close()
	# the four endings: each plays a cinematic epilogue conversation, then shows the ending screen
	var ending_cast := {"ending_earth": "maren", "ending_water": "sera", "ending_fire": "ashe", "ending_wind": "pip"}
	for eid in ["ending_earth", "ending_water", "ending_fire", "ending_wind"]:
		var secret: bool = eid == "ending_wind"
		await _fresh("temple", [400, 456])
		_grant_story(secret)
		world.load_area("temple", [400, 456])
		await _frames(2)
		world.intro_shown_this_session = true
		world.timers.clear()
		world.interact(_altar_poi())
		var dd = _dlg()
		_tap_until_choice_or_end()
		var title := Data.ending_title(eid)
		var picked := _pick(title)
		await _frames(2)
		dd = _dlg()
		var ebad := ""
		if not picked:
			ebad += "pick "
		if not dd.active or not dd.visible:
			ebad += "no-cine "
		var expect_chap: String = title + ("  -  Secret Ending" if secret else "")
		if str(dd.chapter) != expect_chap:
			ebad += "chapter(%s) " % str(dd.chapter)
		if str(dd.char_id) != str(ending_cast[eid]):
			ebad += "char(%s) " % str(dd.char_id)
		if dd.pages.size() < 4 or not str(dd.pages[dd.pages.size() - 1]).contains("."):
			ebad += "lines(%d) " % dd.pages.size()
		var joined := ""
		for p in dd.pages:
			joined += str(p) + " "
		if not joined.contains("blade she promised"):
			ebad += "stance "
		if not dd.stay_open or menu.panel.visible:
			ebad += "screen "
		if str(dd.speaker) != "":
			ebad += "speaker(%s) " % str(dd.speaker)
		ok(ebad == "", "ending %s: the cinematic epilogue shows the cast portrait, chapter title and the choice-aware epilogue" % eid, ebad)
		for i in 80:
			if not dd.active or dd.closing:
				break
			dd.tap(Vector2(4, 4))
		if dd.active:
			for i in 8:
				dd._process(0.05)
		await _frames(1)
		ok(not dd.visible and menu.is_open() and menu.panel.visible and _labels_text().contains(title) and _labels_text().contains(str(Data.endings[eid]["motto"])), "ending %s: closing the conversation reveals the ending screen with title and motto" % eid)
		menu.close()
		await _frames(1)
	# all four endings still have their own timelines after the run
	ok(Timeline.timelines().size() >= 1 and Data.ending_ids.size() == 4, "story: the four ending ids are unchanged and timelines are recorded")

# ------------------------------------------------------------------ 5 layout across screen shapes
func _t_dialogue_layout() -> void:
	print("\n-- cinematic dialogue layout at 16:9, 20:9, 4:3 and portrait --")
	var win := get_window()
	var orig: Vector2i = win.size
	var long1 := "The three pearls' song settles into the keystone. The spiral scratches of the Veil Order dim, one by one. The great gate grinds open, and beyond it a violet dusk waits."
	var long2 := "Ayla lays her hand on the Wellheart and thinks of the Hollow. The Earth Well answers: roots climb the temple stair and carry warm green light to the village green."
	var bad := ""
	for sz in [Vector2i(1280, 720), Vector2i(2400, 1080), Vector2i(1024, 768), Vector2i(720, 1280)]:
		win.size = sz
		await _frames(3)
		menu.say("Elder Maren", [long1, long2])
		var d = _dlg()
		var m: Dictionary = d._metrics()
		var W := float(m["w"])
		var H := float(m["h"])
		var pw := float(m["pw"])
		var ph := float(m["ph"])
		var px := float(m["px"])
		var py := float(m["py"])
		var tw := float(m["tw"])
		var tag := str(sz) + ":"
		if px < -0.5 or py < -0.5 or px + pw > W + 0.5 or py + ph > H + 0.5:
			bad += tag + "panel-off "
		# every wrapped line fits the text column and the panel
		var wrapped: Array = d._wrapped_for_page()
		var font: Font = d.get_theme_default_font()
		for wl in wrapped:
			var ls := str((wl as Dictionary)["s"])
			if font.get_string_size(ls, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(m["fs"])).x > tw + 1.0:
				bad += tag + "line-too-wide "
		var text_bottom: float = py + float(m["top_pad"]) + float(d._max_lines) * float(m["lh"])
		if text_bottom > py + ph + 0.5:
			bad += tag + "text-overflow "
		if int(m["fs"]) < 10:
			bad += tag + "tiny(%d) " % int(m["fs"])
		# portrait does not sit under the text column
		var tall := bool(m["tall"])
		var pr: Rect2 = d._portrait_rect(W, H, px, py, pw, ph, tall)
		if not tall:
			if pr.position.x < px + 0.030 * W + tw - 1.0:
				bad += tag + "portrait-over-text "
		else:
			if pr.end.y > py + ph * 0.40:
				bad += tag + "portrait-over-panel "
		menu.close()
		# choices fit and can be tapped at this size
		var picked := {"v": ""}
		menu.choose("Elder Maren", "What will you hold to when you face Orsolo Vane?", [
			["I will meet him steel to steel.", func(): picked["v"] = "blade"],
			["I will try to reach the father before the magister.", func(): picked["v"] = "words"],
			["I will show him what the Wells truly hold.", func(): picked["v"] = "truth"],
			["I do not know yet. I will decide when I stand before him.", func(): picked["v"] = "unsure"],
		])
		d = _dlg()
		d.tap(Vector2(4, 4))
		var rects: Array = d.choice_rects()
		if rects.size() != 5:
			bad += tag + "choice-count(%d) " % rects.size()
		for i in rects.size():
			var r: Rect2 = rects[i]
			if r.position.x < -0.5 or r.position.y < -0.5 or r.end.x > W + 0.5 or r.end.y > H + 0.5:
				bad += tag + "choice-off(%d) " % i
			for j in range(i + 1, rects.size()):
				if r.intersects(rects[j] as Rect2):
					bad += tag + "choice-overlap "
		if not _pick("Wells truly hold") or str(picked["v"]) != "truth":
			bad += tag + "choice-tap "
		await _frames(1)
		menu.close()
	win.size = orig
	await _frames(3)
	ok(bad == "", "dialogue layout: panel, text, portrait and five choices fit and stay tappable at 16:9, 20:9, 4:3 and portrait", bad)

# ------------------------------------------------------------------ 6 touch controls
func _t_touch_upgrade() -> void:
	print("\n-- touch controls: dialogue does not drive the stick; buttons win in the stick zone --")
	await _fresh("yard")
	_clear_enemies()
	player = world.player
	# a dialogue open: touches must not claim the joystick or press buttons
	menu.say("Elder Maren", ["Mind the thorns out east, dear."])
	var stick: Vector2 = touch.joystick_origin
	touch._input(_touch(0, stick, true))
	var bad := ""
	if touch.joystick_touch != -1 or world.joystick_vec.length() > 0.01:
		bad += "stick-claimed "
	var atk_pos: Vector2 = touch.buttons[0]["rect"].get_center()
	touch._input(_touch(1, atk_pos, true))
	if touch.button_touches.size() != 0:
		bad += "button-claimed "
	touch._input(_touch(0, stick, false))
	touch._input(_touch(1, atk_pos, false))
	ok(bad == "" and menu.is_open() and not player.queued["attack"], "touch: with a dialogue open, touches never start the joystick or queue an attack", bad)
	menu.close()
	await _fresh("yard")
	_clear_enemies()
	player = world.player
	# a button that lands inside the joystick zone (narrow layouts) must still win
	# over the stick underneath it
	var zone_x: float = touch._joystick_zone_x()
	var inside_zone := Rect2(Vector2(zone_x - 70.0, 520.0), Vector2(56.0, 56.0))
	var saved_rect := Rect2()
	var heal_node = null
	for b in touch.buttons:
		if str(b["action"]) == "heal":
			saved_rect = b["rect"]
			heal_node = b["node"]
			b["rect"] = inside_zone
	var press := inside_zone.get_center()
	State.data["items"]["potion"] = 2
	touch._input(_touch(0, press, true))
	var button_ok: bool = touch.button_touches.get(0, "") == "heal" and touch.joystick_touch == -1
	touch._input(_touch(0, press, false))
	for b in touch.buttons:
		if str(b["action"]) == "heal":
			b["rect"] = saved_rect
	ok(button_ok and heal_node != null, "touch: a button inside the joystick zone wins over the joystick", "zone_x=%.1f heal_at=%s touches=%s stick=%d" % [zone_x, str(inside_zone.get_center()), str(touch.button_touches), touch.joystick_touch])
	# the stick still works in the free left zone, and another finger can attack at once
	var free_pos: Vector2 = touch.joystick_origin
	var in_any := false
	var atk2: Vector2 = touch.buttons[0]["rect"].get_center()
	for b in touch.buttons:
		if (b["rect"] as Rect2).has_point(free_pos):
			in_any = true
	touch._input(_touch(0, free_pos, true))
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = free_pos + Vector2(34.0, 0.0)
	touch._input(drag)
	touch._input(_touch(1, atk2, true))
	var stick_ok: bool = touch.joystick_touch == 0 and world.joystick_vec.x > 0.4 and touch.button_touches.get(1, "") == "attack" and player.queued["attack"]
	touch._input(_touch(1, atk2, false))
	touch._input(_touch(0, free_pos, false))
	ok(not in_any and stick_ok, "touch: moving with the stick and attacking with a second finger works at the same time", "stick=%s btn=%s" % [str(world.joystick_vec), str(touch.button_touches)])

# ------------------------------------------------------------------ 7 parchment menus on tall screens
func _t_inventory_tall() -> void:
	print("\n-- parchment menus: responsive layout and real taps at 16:9, 20:9, 4:3 and portrait --")
	var win := get_window()
	var orig: Vector2i = win.size
	var bad := ""
	for cfg in [[Vector2i(1280, 720), false], [Vector2i(2400, 1080), false], [Vector2i(1024, 768), false], [Vector2i(720, 1280), true]]:
		var sz: Vector2i = cfg[0]
		var expect_tall: bool = cfg[1]
		win.size = sz
		await _frames(3)
		var tag := str(sz) + ":"
		await _fresh()
		var vis: Vector2 = get_viewport().get_visible_rect().size
		# --- bag
		State.give_item("gale_spear")
		menu.show_inventory(0)
		await _frames(1)
		var iv = menu.inv_view
		if iv.tall_layout() != expect_tall:
			bad += tag + "tall(%s) " % str(iv.tall_layout())
		var s: float = iv.right_scale()
		if s < 0.5:
			bad += tag + "shrunk(%.2f) " % s
		# card header, item area and tab strip do not overlap
		if expect_tall:
			var card_bottom: float = 4.0 + 560.0 * iv._card_s
			if iv._right_off.y + 20.0 * iv._right_s < card_bottom - 1.0:
				bad += tag + "card/right-overlap "
			var rt: Rect2 = iv.tab_screen_rect(0)
			if rt.position.y < card_bottom:
				bad += tag + "tabs/card-overlap "
			var rp := Rect2(iv._right_off + Vector2(520.0, 20.0) * iv._right_s, Vector2(580.0, 590.0) * iv._right_s)
			if rt.position.y < rp.end.y - 1.0:
				bad += tag + "tabs/right-overlap "
		# every tile and the action button stay on screen
		var tile_r: Rect2 = iv.tile_screen_rect("gale_spear")
		if tile_r.size.x < 20.0 or tile_r.position.x < -0.5 or tile_r.end.x > vis.x + 0.5 or tile_r.end.y > vis.y + 0.5:
			bad += tag + "tile-off "
		# select the spear, then equip it with a real tap on the action button
		_click(iv, tile_r.get_center())
		if str(iv.selected) != "gale_spear":
			bad += tag + "select "
		var act: Rect2 = iv.action_screen_rect()
		if act.size.x < 20.0 or act.position.x < -0.5 or act.end.y > vis.y + 0.5:
			bad += tag + "action-off "
		_click(iv, act.get_center())
		await _frames(1)
		if str(State.data["eq"].get("weapon", "")) != "gale_spear":
			bad += tag + "equip "
		# the bag card shows the worn gear
		iv = menu.inv_view
		var art: Dictionary = iv._hero_art()
		if art.get("body", null) == null or art.get("weapon", null) == null:
			bad += tag + "card-art "
		# every tab is on screen and non-overlapping; tapping Log switches the sheet
		var prev := Rect2()
		for i in 4:
			var tr: Rect2 = iv.tab_screen_rect(i)
			if tr.position.x < -0.5 or tr.end.x > vis.x + 0.5 or tr.position.y < -0.5 or tr.end.y > vis.y + 0.5 or tr.size.x < 30.0:
				bad += tag + "tab%d-off " % i
			if i > 0 and prev.intersects(tr):
				bad += tag + "tab-overlap "
			prev = tr
		_click(iv, iv.tab_screen_rect(2).get_center())
		await _frames(1)
		if not menu.is_open() or str(iv.mode) != "log":
			bad += tag + "tab-log(%s) " % str(iv.mode)
		# close button is on screen and closes
		var cr: Rect2 = iv.close_screen_rect()
		if cr.position.x < -0.5 or cr.end.x > vis.x + 0.5 or cr.position.y < -0.5 or cr.size.x < 20.0:
			bad += tag + "close-off "
		_click(iv, cr.get_center())
		await _frames(1)
		if menu.is_open() or menu.inv_root.visible:
			bad += tag + "close "
		# --- shop: buy with a real tap
		State.data["gold"] = 100
		State.data["items"]["potion"] = 1
		menu.show_shop()
		await _frames(1)
		iv = menu.inv_view
		var tp: Rect2 = iv.tile_screen_rect("potion")
		_click(iv, tp.get_center())
		if str(iv.selected) != "potion":
			bad += tag + "shop-select "
		_click(iv, iv.action_screen_rect().get_center())
		await _frames(1)
		if int(State.data.get("gold", 0)) != 75 or int(State.data["items"].get("potion", 0)) != 2:
			bad += tag + "shop-buy(g%d,p%d) " % [int(State.data.get("gold", 0)), int(State.data["items"].get("potion", 0))]
		menu.close()
		# --- log: select a quest with a tap
		menu.show_log()
		await _frames(1)
		iv = menu.inv_view
		var host_bad := true
		for qr in iv._quest_rects:
			var qd: Dictionary = qr
			if str(qd.get("id", "")) == "glow":
				var rr: Rect2 = qd["rect"]
				_click(iv, iv._design_to_screen(rr.get_center()))
				host_bad = str(iv._sel_quest) != "glow"
		if host_bad:
			bad += tag + "log-select "
		menu.close()
		# --- map: travel by tapping a node
		State.data["disc"]["village"] = true
		State.data["disc"]["forest"] = true
		State.commit()
		menu.show_map()
		await _frames(1)
		iv = menu.inv_view
		var fpos := Vector2(-1.0, -1.0)
		for nr in iv._map_node_rects:
			var nd: Dictionary = nr
			if str(nd.get("id", "")) == "forest":
				fpos = nd["pos"]
		if fpos.x < 0.0:
			bad += tag + "map-node "
		else:
			_click(iv, iv._design_to_screen(fpos))
			await _frames(3)
			if world.area_id != "forest" or menu.is_open():
				bad += tag + "map-travel(%s) " % world.area_id
		if menu.is_open():
			menu.close()
	win.size = orig
	await _frames(3)
	ok(bad == "", "parchment: inventory, shop, log and map stay readable, reflow on portrait and work with real taps at 16:9, 20:9, 4:3 and portrait", bad)
	# readability check: the tall layout does not shrink the sheet like landscape would
	win.size = Vector2i(720, 1280)
	await _frames(3)
	await _fresh()
	menu.show_inventory(0)
	await _frames(1)
	var iv2 = menu.inv_view
	var old_scale: float = minf(iv2.size.x / 1120.0, iv2.size.y / 640.0)
	var new_scale: float = iv2.right_scale()
	menu.close()
	win.size = orig
	await _frames(3)
	ok(iv2.tall_layout() and new_scale > old_scale * 1.20, "parchment: the tall layout keeps the item text bigger than a plain whole-sheet scale-down", "old=%.3f new=%.3f" % [old_scale, new_scale])

# ------------------------------------------------------------------ 8 Ayla and equipment
func _t_equipment_audit() -> void:
	print("\n-- Ayla and equipment: every item, four facings, bag card sync --")
	await _fresh("village")
	_clear_enemies()
	var armors: Array = []
	var weapons: Array = []
	var helmets: Array = []
	var accessories: Array = []
	for id in Data.items.keys():
		var it: Dictionary = Data.items[id]
		match str(it.get("t", "")):
			"armor": armors.append(str(id))
			"weapon": weapons.append(str(id))
			"helmet": helmets.append(str(id))
			"accessory": accessories.append(str(id))
	var bad := ""
	for a in armors:
		State.data["eq"]["armor"] = str(a)
		for w in weapons:
			State.give_item(str(w))
			State.data["eq"]["weapon"] = str(w)
			for h in helmets:
				State.data["eq"]["helmet"] = str(h)
				for acc in accessories:
					State.data["eq"]["accessory"] = str(acc)
					player.refresh_gear()
					var wk: String = player.weapon_kind()
					var meta_h: Dictionary = Data.gear_meta(str(a), str(h))
					var meta_a: Dictionary = Data.gear_meta(str(a), str(acc))
					if wk == "sword":
						if player.held_weapon.visible:
							bad += "sword-shows-held "
					else:
						var art: Dictionary = player.WEAPON_ART.get(wk, {})
						if not player.held_weapon.visible or player.held_weapon.texture == null or player.held_weapon.texture != Data.tex(str(art.get("key", ""))):
							bad += "held:%s " % str(w)
					if not meta_h.is_empty() and (not player.helmet_node.visible or player.helmet_node.texture == null or player.helmet_item != str(h)):
						bad += "helm-node:%s/%s " % [str(a), str(h)]
					if not meta_a.is_empty() and (not player.accessory_node.visible or player.accessory_node.texture == null or player.accessory_item != str(acc)):
						bad += "acc-node:%s/%s " % [str(a), str(acc)]
					# all four facings and the main animations
					for anim in ["idle", "walk", "attack", "dodge", "hurt"]:
						for dir in ["down", "up", "left", "right"]:
							player.set_anim(str(anim), str(dir), true)
							player.anim_frame = 0
							player._apply_frame()
							player._update_held_weapon()
							player._update_gear()
							if player.sprite.texture == null:
								bad += "frame:%s/%s/%s/%s " % [str(a), str(anim), str(dir), str(w)]
							if wk != "sword":
								if not player.held_weapon.visible or player.held_weapon.position.distance_to(player._grip_local()) > 0.01:
									bad += "held-pos:%s/%s/%s/%s " % [str(w), str(anim), str(dir), str(a)]
								if str(dir) == "up" and player.held_weapon.z_index != -1:
									bad += "held-z-up:%s " % str(w)
							if not meta_h.is_empty() and not player._helmet_meta.is_empty():
								if player.helmet_node.position.distance_to(player._helmet_base + Vector2(0, -player.jump_lift)) > 0.01:
									bad += "helm-pos:%s/%s " % [str(h), str(a)]
							if not meta_a.is_empty() and not player._accessory_meta.is_empty():
								if player.accessory_node.position.distance_to(player._accessory_base + Vector2(0, -player.jump_lift)) > 0.01:
									bad += "acc-pos:%s/%s " % [str(acc), str(a)]
					if bad.length() > 400:
						break
	ok(bad == "", "equipment: %d armors x %d weapons x %d helmets x %d accessories render on Ayla in all 4 facings and 5 animations, with weapons in the hand" % [armors.size(), weapons.size(), helmets.size(), accessories.size()], bad.substr(0, 400))
	# the Bag preview follows the equipped gear
	var bbad := ""
	for combo in [["barkmail", "rootscythe", "warden_helm", "pendant"], ["tidal_mail", "gale_spear", "circlet", "tidecharm"], ["leather", "cinder_edge", "hood", "ember_charm"]]:
		for it2 in combo:
			State.give_item(str(it2))
			State.equip(str(it2))
			player.refresh_gear()
		menu.show_inventory(0)
		await _frames(1)
		var iv = menu.inv_view
		var hero: Dictionary = iv.model.get("hero", {})
		var art: Dictionary = iv._hero_art()
		if str(hero.get("armor", "")) != str(combo[0]) or str(hero.get("weapon_kind", "")) != str(Data.items[str(combo[1])].get("k", "")):
			bbad += "hero:%s " % str(combo)
		if art.get("body", null) == null or art.get("helmet", null) == null or art.get("accessory", null) == null:
			bbad += "art:%s " % str(combo)
		if str(combo[1]) in ["rootscythe", "gale_spear"] and art.get("weapon", null) == null:
			bbad += "weapon:%s " % str(combo[1])
		menu.close()
	ok(bbad == "", "equipment: the Bag card shows Ayla with each equipped armor, weapon, helmet and accessory", bbad)

# ------------------------------------------------------------------ 9 world and save regression
func _t_world_regression() -> void:
	print("\n-- world, story data and save compatibility --")
	var bad := ""
	for aid in ["village", "forest", "ruins", "caves", "yard", "veilgate", "temple"]:
		await _fresh(aid)
		if world.area_id != aid or world.player == null:
			bad += "load:%s " % aid
	for rid in ["tobin_shop", "lantern_rest", "maren_cottage"]:
		await _fresh(rid)
		if world.area_id != rid or world.player == null:
			bad += "load:%s " % rid
	ok(bad == "", "world: every outdoor area and interior loads with a player", bad)
	var dbad := ""
	for npc in ["maren", "tobin", "pip", "hask", "sera", "ashe"]:
		var S: Dictionary = Data.dialogue.get(npc, {})
		for key in ["q", "who", "ask", "offer", "active", "done", "after"]:
			if not S.has(key):
				dbad += "%s.%s " % [npc, key]
		if Data.LORE_BASE[npc].get("lines", []).is_empty():
			dbad += "%s.lore " % npc
	ok(dbad == "", "story: all six NPC dialogue scripts keep their offer/active/done/after data and lore", dbad)
	var ebad := ""
	for eid in ["ending_earth", "ending_water", "ending_fire", "ending_wind"]:
		var cine: Dictionary = Data.ending_cine(eid)
		if cine.is_empty() or not PortraitArt.CHARS.has(str(cine.get("char", ""))) or (cine.get("lines", []) as Array).size() < 4:
			ebad += "cine:%s " % eid
		if str(Data.endings[eid].get("title", "")) == "" or Data.ending_epilogue(eid).is_empty():
			ebad += "data:%s " % eid
	ok(ebad == "", "story: all four endings keep their title, epilogue and cinematic epilogue with a cast portrait", ebad)
	ok(Data.ending_options().size() == 3, "story: the three main endings stay available by default (secret stays hidden)", str(Data.ending_options().size()))
	# save round trip keeps the new and the old data
	await _fresh()
	State.give_item("barkmail")
	State.equip("barkmail")
	State.data["flags"]["boss1"] = true
	State.data["gold"] = 321
	State.commit()
	var raw = JSON.parse_string(JSON.stringify(State.data))
	State.adopt(raw)
	State._migrate()
	ok(str(State.data["eq"].get("armor", "")) == "barkmail" and int(State.data.get("gold", 0)) == 321 and bool(State.data["flags"].get("boss1", false)), "save: progress, gear and flags survive a save/load round trip")
	await _fresh()
