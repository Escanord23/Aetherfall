extends Node
## Timeline: Stage 19 choice records, events, world state and the four-ending
## timeline architecture (ported from build/stage19.js). Endings stay API-only:
## nothing in play calls begin_timeline or reveals an ending.

const SCHEMA := "aetherfall-timeline-v1"
const EVENT_DEFS := ["guardian_gloomroot_cleansed", "guardian_ashenwarden_quelled", "guardian_veilwarden_vanquished", "grotto_opened", "well_blessing",
	"veilgate_opened", "ending_earth", "ending_water", "ending_fire", "ending_wind",
	"quest_done_flicker", "quest_done_glow", "quest_done_secret", "quest_done_trial", "quest_done_pearls", "quest_done_embers",
	"seal_solved_rootseal", "seal_solved_tideseal", "seal_solved_emberseal",
	"quest_done_promises", "quest_done_nooks", "quest_done_garden", "miniboss_bramble_vanquished",
	"quest_done_waterheart", "quest_done_tidewatch", "quest_done_locket", "quest_done_bells",
	"miniboss_tidebound_vanquished", "guardian_drowned_bell_quelled",
	"miniboss_slagwarden_vanquished", "miniboss_cinder_alpha_vanquished", "emberheart_siphon_broken",
	"miniboss_coral_warden_vanquished", "miniboss_abyssal_gatekeeper_vanquished", "guardian_tideking_quelled",
	"miniboss_hollow_treant_vanquished", "miniboss_emerald_sentinel_vanquished", "guardian_verdant_warden_quelled",
	"world_tree_awakened",
	"quest_done_watchfire", "quest_done_fireheart", "quest_done_siphon", "quest_done_miners",
	"quest_done_vk_main", "quest_done_vk_politics", "quest_done_vk_grove", "quest_done_vk_catacombs", "quest_done_vk_thorn", "quest_done_vk_moss", "quest_done_vk_briar", "quest_done_vk_citadel"]
const QUEST_CHOICE := {"flicker": "quest_flicker", "glow": "quest_glow", "secret": "quest_secret", "trial": "quest_trial", "pearls": "quest_pearls", "embers": "quest_embers",
	"promises": "quest_promises", "nooks": "quest_nooks", "garden": "quest_garden",
	"waterheart": "quest_waterheart", "tidewatch": "quest_tidewatch", "locket": "quest_locket", "bells": "quest_bells",
	"watchfire": "quest_watchfire", "fireheart": "quest_fireheart", "siphon": "quest_siphon", "miners": "quest_miners",
	"vk_main": "quest_vk_main", "vk_politics": "quest_vk_politics", "vk_grove": "quest_vk_grove", "vk_catacombs": "quest_vk_catacombs", "vk_thorn": "quest_vk_thorn", "vk_moss": "quest_vk_moss", "vk_briar": "quest_vk_briar", "vk_citadel": "quest_vk_citadel"}

func fresh_store() -> Dictionary:
	return {"v": 1, "started": false, "choices": {}, "events": {}, "order": [], "timelines": [], "activeTimeline": null, "ending": null}

func store() -> Dictionary:
	var g: Dictionary = State.data
	if not g.has("tl") or not (g["tl"] is Dictionary) or int(g["tl"].get("v", 0)) != 1 or not (g["tl"].get("choices", null) is Dictionary) or not (g["tl"].get("events", null) is Dictionary) or not (g["tl"].get("order", null) is Array) or not (g["tl"].get("timelines", null) is Array):
		g["tl"] = fresh_store()
	return g["tl"]

func _is_obj(v) -> bool:
	return v is Dictionary

func _valid_choice(cid: String, val: String) -> bool:
	return Data.choice_defs.has(cid) and Data.choice_defs[cid].get("options", []).has(val)

func normalize(raw = null) -> Dictionary:
	var out := fresh_store()
	if not (raw is Dictionary):
		return out
	var rc = raw.get("choices", {})
	if rc is Dictionary:
		for cid in rc.keys():
			var r = rc[cid]
			if not Data.choice_defs.has(cid) or not (r is Dictionary):
				continue
			var v := str(r.get("v", ""))
			if not _valid_choice(cid, v):
				continue
			var rec := {"v": v, "t": float(r.get("t", 0.0)), "area": str(r.get("area", ""))}
			if r.get("late", false):
				rec["late"] = true
			if r.has("was"):
				rec["was"] = str(r["was"])
			if r.get("legacy", false):
				rec["legacy"] = true
			out["choices"][cid] = rec
	var ro = raw.get("order", [])
	if ro is Array:
		for cid in ro:
			if out["choices"].has(cid) and not out["order"].has(cid):
				out["order"].append(cid)
	for cid in out["choices"].keys():
		if not out["order"].has(cid):
			out["order"].append(cid)
	var re = raw.get("events", {})
	if re is Dictionary:
		for eid in re.keys():
			var r = re[eid]
			if not (eid in EVENT_DEFS) or not (r is Dictionary):
				continue
			out["events"][eid] = {"n": int(r.get("n", 1)), "t": float(r.get("t", 0.0))}
	var rt = raw.get("timelines", [])
	if rt is Array:
		for r in rt:
			if not (r is Dictionary) or not Data.endings.has(str(r.get("ending", ""))) or not r.has("timelineId"):
				continue
			var dup := false
			for x in out["timelines"]:
				if x["timelineId"] == r["timelineId"] or x["ending"] == r["ending"]:
					dup = true
			if dup:
				continue
			out["timelines"].append(r.duplicate(true))
	var at = raw.get("activeTimeline", null)
	if at is String:
		for r in out["timelines"]:
			if r["timelineId"] == at:
				out["activeTimeline"] = at
				out["ending"] = r["ending"]
	if out["timelines"].size() > 0 and out["activeTimeline"] == null:
		out["activeTimeline"] = out["timelines"][0]["timelineId"]
		out["ending"] = out["timelines"][0]["ending"]
	out["started"] = true
	return out

func ensure() -> Dictionary:
	var s := store()
	var fixed := normalize(s)
	State.data["tl"] = fixed
	return fixed

func record_choice(cid: String, val: String, opts: Dictionary = {}) -> bool:
	if not _valid_choice(cid, val):
		return false
	var tl := ensure()
	var t := float(opts.get("t", Time.get_unix_time_from_system()))
	if tl["choices"].has(cid):
		var cur: Dictionary = tl["choices"][cid]
		if cur["v"] == val:
			return false
		# only the quest deferred -> accepted upgrade may change a first value
		var is_quest := cid.begins_with("quest_")
		if is_quest and cur["v"] == "deferred" and val == "accepted":
			cur["v"] = "accepted"
			cur["was"] = "deferred"
			cur["late"] = true
			cur["t"] = t
			if opts.has("area"):
				cur["area"] = str(opts["area"])
			State.commit()
			return true
		return false
	var rec := {"v": val, "t": t, "area": str(opts.get("area", ""))}
	if opts.get("legacy", false):
		rec["legacy"] = true
	tl["choices"][cid] = rec
	if not tl["order"].has(cid):
		tl["order"].append(cid)
	State.commit()
	return true

func record_event(eid: String, opts: Dictionary = {}) -> bool:
	if not (eid in EVENT_DEFS):
		return false
	var tl := ensure()
	if tl["events"].has(eid):
		return false
	tl["events"][eid] = {"n": 1, "t": float(opts.get("t", Time.get_unix_time_from_system()))}
	State.commit()
	return true

func get_choice(cid: String) -> String:
	var tl := ensure()
	if tl["choices"].has(cid):
		return str(tl["choices"][cid]["v"])
	return ""

func get_choice_record(cid: String):
	return ensure()["choices"].get(cid, null)

func choices_map() -> Dictionary:
	var out := {}
	var tl := ensure()
	for cid in tl["choices"].keys():
		out[cid] = tl["choices"][cid]["v"]
	return out

func events_map() -> Dictionary:
	return ensure()["events"].duplicate(true)

func sync() -> void:
	# derive events and accepted quest choices from existing progress (old saves)
	var tl := ensure()
	var g: Dictionary = State.data
	var fl: Dictionary = g["flags"]
	if fl.get("boss1", false):
		_record_silent(tl, "guardian_gloomroot_cleansed")
	if fl.get("boss2", false):
		_record_silent(tl, "guardian_ashenwarden_quelled")
	# Stage 25: Veil Gate progress and the ending the player gave at the Wellheart
	if fl.get("veilgate_open", false):
		_record_silent(tl, "veilgate_opened")
	if fl.get("boss3", false):
		_record_silent(tl, "guardian_veilwarden_vanquished")
	# Stage 43: Region 2 mini-boss and the Drowned Bell
	if fl.get("bramble_down", false):
		_record_silent(tl, "miniboss_bramble_vanquished")
	if fl.get("tidebound_down", false):
		_record_silent(tl, "miniboss_tidebound_vanquished")
	if fl.get("tide_heart", false):
		_record_silent(tl, "guardian_drowned_bell_quelled")
	# Stage 46: Emberdeep mini-bosses and the Emberheart siphon
	if fl.get("slagwarden_down", false):
		_record_silent(tl, "miniboss_slagwarden_vanquished")
	if fl.get("cinder_alpha_down", false):
		_record_silent(tl, "miniboss_cinder_alpha_vanquished")
	if fl.get("ed_heart_siphon", false):
		_record_silent(tl, "emberheart_siphon_broken")
	if fl.get("coral_warden_down", false):
		_record_silent(tl, "miniboss_coral_warden_vanquished")
	if fl.get("abyssal_gatekeeper_down", false):
		_record_silent(tl, "miniboss_abyssal_gatekeeper_vanquished")
	if fl.get("tideking_down", false):
		_record_silent(tl, "guardian_tideking_quelled")
	if fl.get("hollow_treant_down", false):
		_record_silent(tl, "miniboss_hollow_treant_vanquished")
	if fl.get("emerald_sentinel_down", false):
		_record_silent(tl, "miniboss_emerald_sentinel_vanquished")
	if fl.get("verdant_warden_down", false):
		_record_silent(tl, "guardian_verdant_warden_quelled")
	if fl.get("world_tree_awakened", false):
		_record_silent(tl, "world_tree_awakened")
	var end_flag := str(fl.get("ending", ""))
	if end_flag != "" and Data.endings.has(end_flag):
		_record_silent(tl, "ending_" + str(Data.endings[end_flag]["well"]))
	if fl.get("grotto", false):
		_record_silent(tl, "grotto_opened")
	if fl.get("wellBlessing", false):
		_record_silent(tl, "well_blessing")
	for q in Data.QUEST_IDS:
		if Data.quest_done(q):
			_record_silent(tl, "quest_done_" + q)
		var qs = g["quests"].get(q, null)
		if qs is Dictionary and not tl["choices"].has(QUEST_CHOICE[q]):
			tl["choices"][QUEST_CHOICE[q]] = {"v": "accepted", "t": 0.0, "area": "", "legacy": true}
			if not tl["order"].has(QUEST_CHOICE[q]):
				tl["order"].append(QUEST_CHOICE[q])
	for key in Data.seals.keys():
		var sd: Dictionary = Data.seals[key]
		if fl.get("s18_seal_" + str(sd["id"]), false):
			_record_silent(tl, "seal_solved_" + str(sd["id"]))
	tl["started"] = true

func _record_silent(tl: Dictionary, eid: String) -> void:
	if not tl["events"].has(eid):
		tl["events"][eid] = {"n": 1, "t": 0.0}

func _maren_wish_line(wish: String) -> String:
	match wish:
		"lanterns": return "You wished for the lanterns of the Hollow. The Well remembers small, kind wishes. So do I."
		"tide": return "You wished for the lost to be remembered. That is not a small thing to ask of the Well."
		"ember": return "You wished for the courage to begin again. The Well gives that to those who ask plainly."
		"wind": return "You wished for the open road. Keep your feet on it, Ayla, even when the path turns."
	return ""

func npc_extra_line(id: String) -> String:
	var wish := get_choice("well_wish")
	var st := get_choice("vane_stance")
	var late := func(cid: String) -> bool:
		var r = get_choice_record(cid)
		return r is Dictionary and bool(r.get("late", false))
	match id:
		"maren":
			if st != "": return str(Data.stances[st]["maren"])
			if wish != "": return _maren_wish_line(wish)
		"tobin":
			if late.call("quest_glow"): return "You said later, then came back with the leaves. The lanterns do not mind late help, and neither do I."
			if wish == "lanterns": return "Odd thing: the old Well's glow reaches further down the green now. Good for business."
		"pip":
			if late.call("quest_secret"): return "You went looking for the grotto after all! I knew you could not resist a secret."
			if wish == "wind": return "The wind at the old Well spins my pinwheel faster now. Did you do that?"
		"hask":
			if late.call("quest_trial"): return "You took your time with the Trial and still finished it. Slow steel is still steel."
			match st:
				"blade": return "You mean to meet Vane blade to blade. Good. Leave him no room to talk."
				"words": return "Words first, steel second. I hope you are right."
				"truth": return "Truth is a heavy plate. I hope you can carry it."
				"unsure": return "Not knowing yet is no shame. Freezing is."
		"sera":
			if late.call("quest_pearls"): return "You brought the pearls late, but you brought them. The Deep is patient."
			if wish == "tide": return "The old Well's light fell on the water in a way I have only read about. You wished for the lost, did you not?"
		"ashe":
			if late.call("quest_embers"): return "Late embers still catch. The forge does not complain."
			if wish == "ember": return "The old Well's flame-coloured glow reached my forge even from here. I think I know what you asked for."
	return ""

func affinity() -> Dictionary:
	var scores := {}
	for eid in Data.ending_ids:
		scores[eid] = 0
	var ch := choices_map()
	for cid in ch.keys():
		var rule: Dictionary = Data.affinity_rules.get(cid, {})
		var target := str(rule.get(ch[cid], ""))
		if target != "" and scores.has(target):
			scores[target] += 1
	var best := 0
	for eid in Data.ending_ids:
		best = max(best, int(scores[eid]))
	var leading: Array = []
	for eid in Data.ending_ids:
		if int(scores[eid]) == best:
			leading.append(eid)
	return {"scores": scores, "leading": leading, "tied": leading.size() > 1, "selects": null, "advisory": true}

func world_state() -> Dictionary:
	var g: Dictionary = State.data
	var fl: Dictionary = g["flags"]
	var ch := choices_map()
	var wish := str(ch.get("well_wish", ""))
	var stance := str(ch.get("vane_stance", ""))
	var tl := ensure()
	var quests := {}
	for q in Data.QUEST_IDS:
		var qs = g["quests"].get(q, null)
		quests[q] = {"state": (str(qs.get("s", "")) if qs is Dictionary else "none"), "choice": str(ch.get(QUEST_CHOICE[q], "")), "late": bool(ch.get(QUEST_CHOICE[q], "") != "" and get_choice_record(QUEST_CHOICE[q]).get("late", false))}
	var chars := {}
	for npc in ["maren", "tobin", "pip", "hask", "sera", "ashe"]:
		var cwish := ""
		var cstance := ""
		if npc == "tobin" and wish == "lanterns" or npc == "pip" and wish == "wind" or npc == "sera" and wish == "tide" or npc == "ashe" and wish == "ember":
			cwish = wish
		if npc == "maren" and stance != "" or npc == "hask" and stance != "":
			cstance = stance
		chars[npc] = {"quest": str(Data.dialogue.get(npc, {}).get("q", "")), "knowsWish": cwish, "knowsStance": cstance, "line": npc_extra_line(npc)}
	return {
		"village": {"lanternsLit": not fl.get("boss1", false) or fl.get("boss2", false), "wellBlessed": fl.get("wellBlessing", false), "wish": wish, "wishAccent": (Data.wishes[wish]["accent"] if wish != "" else null), "stance": stance, "blossoms": fl.get("boss1", false), "gardens": fl.get("boss1", false), "banners": fl.get("boss1", false)},
		"ending": tl["ending"],
		"veil": {"gateOpen": bool(fl.get("veilgate_open", false)), "magister": "defeated" if fl.get("boss3", false) else "standing", "templeOpen": bool(fl.get("boss3", false)), "secretUnlocked": Data.secret_unlocked()},
		"wells": {"earth": "cleansed" if fl.get("boss1", false) else "dark", "fire": "quelled" if fl.get("boss2", false) else "dark", "water": "awake" if str(fl.get("ending", "")) == "ending_water" else ("sleeping" if not fl.get("boss2", false) else "stirring"), "wind": "awake" if str(fl.get("ending", "")) != "" else "sleeping"},
		"guardians": {"gloomroot": "cleansed" if fl.get("boss1", false) else "corrupted", "ashenwarden": "quelled" if fl.get("boss2", false) else "burning", "veilwarden": "vanquished" if fl.get("boss3", false) else "standing"},
		"grottoOpened": bool(fl.get("grotto", false) or tl["events"].has("grotto_opened")),
		"quests": quests, "characters": chars, "affinity": affinity(),
		"locations": {"rests": int(fl.get("s18_rests", 0)), "seals": tl["events"].keys().filter(func(k): return str(k).begins_with("seal_solved_"))},
	}

func _fx(v) -> String:
	return JSON.stringify(v, "", true)

func _number(v) -> int:
	if v is float or v is int:
		return int(v)
	return 0

func timeline_id(ending_id: String) -> String:
	var e: Dictionary = Data.endings[ending_id]
	return "tl_" + ("%02d" % int(e["index"])) + "_" + str(e["sequelTag"])

func begin_timeline(ending_id: String) -> Dictionary:
	if not Data.endings.has(ending_id):
		return {}
	var tl := ensure()
	for r in tl["timelines"]:
		if r.get("ending", "") == ending_id:
			return r.duplicate(true)
	var e: Dictionary = Data.endings[ending_id]
	var ws := world_state()
	var now := Time.get_unix_time_from_system()
	var rec := {
		"timelineId": timeline_id(ending_id), "ending": ending_id, "endingTitle": e["title"], "endingIndex": int(e["index"]),
		"well": e["well"], "element": e["element"], "sequelTag": e["sequelTag"],
		"status": "begun", "isBeginning": true, "independent": true,
		"schema": SCHEMA, "saveVersion": 19, "createdAt": now,
		"choices": choices_map(), "choiceOrder": tl["order"].duplicate(), "events": events_map(),
		"worldState": ws.duplicate(true), "characters": ws["characters"].duplicate(true),
		"summary": {"ending": ending_id, "title": e["title"], "motto": e["motto"], "themes": e["themes"], "cast": e["cast"], "worldTone": e["worldTone"]},
		"signature": "aetherfall-tl:" + ending_id + ":" + ("%d" % tl["order"].size()) + ":" + ("%d" % tl["events"].size()),
	}
	# world_state() / choices_map() / events_map() call ensure(), which replaces State.data["tl"]
	# with a fresh normalized dictionary. Re-fetch the live store right before appending
	# (Stage 22 fix: begun timelines were appended to a stale dictionary and never saved).
	tl = ensure()
	tl["timelines"].append(rec.duplicate(true))
	# Stage 25: the newest timeline is the active one; every reached ending is kept
	# alongside the others (four independent timelines for Myravel II: Convergence).
	tl["activeTimeline"] = rec["timelineId"]
	tl["ending"] = ending_id
	State.commit()
	return rec.duplicate(true)

func timeline_for(ending_id: String):
	for r in ensure()["timelines"]:
		if r.get("ending", "") == ending_id:
			return r.duplicate(true)
	return null

func timelines() -> Array:
	return ensure()["timelines"].duplicate(true)

func export_for_sequel() -> Dictionary:
	sync()
	var tl := ensure()
	var ws := world_state()
	return {
		"schema": SCHEMA, "game": "Aetherfall", "version": "2.0", "stage": 20, "exportedAt": Time.get_unix_time_from_system(),
		"endingReached": tl["ending"], "activeTimeline": tl["activeTimeline"],
		"endings": Data.ending_ids.duplicate(), "endingsEqual": true,
		"timelines": tl["timelines"].duplicate(true),
		"choices": choices_map(), "choiceOrder": tl["order"].duplicate(), "events": events_map(), "worldState": ws,
	}
