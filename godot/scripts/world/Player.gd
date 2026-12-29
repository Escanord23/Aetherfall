extends CharacterBody2D
## Player: Ayla. Ported from the Phaser `Game` scene (build/base.html) plus the
## Aetherflow expansion (build/upgrade.js: jump, Surge, element specials).

const CFG_MOVE_SPEED := 150.0
const JUMP_DUR := 410.0
const JUMP_H := 28.0
# Held weapon art, ported from the reference WEAPON_ART table.
# grip = the point of the weapon texture (in texture pixels) that sits in Ayla's hand.
const WEAPON_ART := {
	"spear": {"key": "wp_spear", "grip": Vector2(16, 5)},
	"scythe": {"key": "wp_scythe", "grip": Vector2(15, 18)},
}
# Stage 40: blade angles (degrees, y down) of the sword baked into the hero art
# for each facing and attack frame 0..3 (same table as the hero frame generator).
# The left-facing frames are mirrored, so their angle is PI - a.
const SWORD_SWING_DEG := {
	"down": [-112.0, -25.0, 38.0, 88.0],
	"up": [-68.0, -155.0, 142.0, 92.0],
	"right": [-122.0, -12.0, 48.0, 28.0],
	"left": [-122.0, -12.0, 48.0, 28.0],
}
# Distance in world pixels from the hand to the blade tip (sword art: guard at
# +2.2, blade 9.8 long).
const BLADE_LEN := 12.0

var world = null
var sprite: Sprite2D
var shadow: Sprite2D
var hp := 100.0
var energy := 100.0
var max_hp := 100
var stat: Dictionary = {}
var dead := false
var face := 0.0
var move_input := Vector2.ZERO
var joystick_override := Vector2.ZERO

# combat timers (ms, world clock)
var atk_ready := 0.0
var atk_total := 350.0
var invul_until := 0.0
var hit_stun := 0.0
var lunge_until := 0.0
var attack_anim_until := 0.0
var hurt_anim_until := 0.0
var combo := 0
var combo_at := -99999.0
var energy_at := 0.0
var dodge_until := 0.0
var dodge_ready := 0.0
var dodge_at := 0.0
var dodge_dir := Vector2.RIGHT
var dodge_anim_dir := "right"
var trail_at := 0.0
var deny_at := 0.0
var dust_at := 0.0
var el_idx := 0
var el := "fire"
var switch_ready := 0.0
var sp_ready: Dictionary = {"fire": 0.0, "water": 0.0, "earth": 0.0, "wind": 0.0}
var shield_hp := 0.0
var shield_until := 0.0
var surge_done := true
var surge_until := 0.0
var slow_until := 0.0
var gale_until := 0.0
var gale_id := 0
var trail_col := 0x6ec6ff
var queued := {"attack": false, "dodge": false, "special": false, "jump": false, "heal": false, "use": false, "switch": -1}
var fwd := Vector2.RIGHT   # last move direction for Gale Dash / dodge

# jump
var jump_until := 0.0
var jump_at := 0.0
var jump_v := Vector2.RIGHT
var jump_lift := 0.0
var next_jump_at := 0.0
var air_atk := false
var air_atk_until := 0.0

# animation
var anim := "idle"
var anim_dir := "down"
var anim_t := 0.0
var anim_frame := 0
var _frames: Dictionary = {}
var _skin_key := ""
var run_mode := false
var move_dir := "down"
var held_weapon: Sprite2D
var helmet_node: Sprite2D
var accessory_node: Sprite2D
var helmet_item := ""
var accessory_item := ""
var _helmet_meta: Dictionary = {}
var _accessory_meta: Dictionary = {}
var _helmet_base := Vector2.ZERO
var _accessory_base := Vector2.ZERO
var _tex_cache_local: Dictionary = {}

func _ready() -> void:
	collision_layer = 1
	collision_mask = 2 | 4 | 8
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(14, 12)
	cs.shape = rs
	cs.position = Vector2(0, 9)
	add_child(cs)
	shadow = Sprite2D.new()
	shadow.texture = Data.tex("lf_soft")
	shadow.position = Vector2(0, 15)
	shadow.scale = Vector2(0.36, 0.22)
	shadow.modulate = Color(0.03, 0.07, 0.05, 0.55)
	shadow.z_index = -1
	add_child(shadow)
	held_weapon = Sprite2D.new()
	held_weapon.visible = false
	held_weapon.centered = false
	held_weapon.z_index = 3
	add_child(held_weapon)
	sprite = Sprite2D.new()
	sprite.scale = Vector2(0.25, 0.25)
	add_child(sprite)
	# Helmet and accessory art (Stage 23): per-frame overlay sprites drawn from
	# baked atlases (see Data.gear_frame). Same 128x160 frame space and 0.25
	# scale as the body sprite; the node position places the cropped overlay
	# back on its source pixel of the hero frame (no global offset).
	helmet_node = Sprite2D.new()
	helmet_node.visible = false
	helmet_node.z_index = 2
	helmet_node.centered = false
	helmet_node.scale = Vector2(0.25, 0.25)
	add_child(helmet_node)
	accessory_node = Sprite2D.new()
	accessory_node.visible = false
	accessory_node.z_index = 1
	accessory_node.centered = false
	accessory_node.scale = Vector2(0.25, 0.25)
	add_child(accessory_node)
	refresh_gear()
	hp = min(float(max_hp), float(State.data.get("carry", 0)) if int(State.data.get("carry", 0)) > 0 else float(max_hp))
	State.data["carry"] = 0
	energy = float(Data.cfg.get("energyMax", 100))
	_sync_depth()

func refresh_gear() -> void:
	stat = State.stats()
	max_hp = State.max_hp()
	hp = min(hp, float(max_hp))
	var armor := str(State.data["eq"].get("armor", "tunic"))
	_frames.clear()
	_skin_key = armor
	# held weapon art (spear / scythe); sword is baked into the hero frames
	var wk := weapon_kind()
	if wk == "sword":
		held_weapon.visible = false
	else:
		var art: Dictionary = WEAPON_ART.get(wk, {})
		var t := Data.tex(str(art.get("key", "wp_" + wk)))
		if t != null:
			held_weapon.texture = t
			var grip: Vector2 = art.get("grip", Vector2(t.get_width() * 0.33, t.get_height() * 0.5))
			# Draw from the top-left corner so the grip pixel lands exactly on the
			# sprite origin. Rotation and scale then pivot around the hand grip.
			held_weapon.centered = false
			held_weapon.offset = -grip
			held_weapon.scale = Vector2(0.8, 0.8)
			held_weapon.visible = true
		else:
			held_weapon.visible = false
	# helmet and accessory overlays (baked frames, per armor)
	_setup_gear_slot("helmet", str(State.data["eq"].get("helmet", "")))
	_setup_gear_slot("accessory", str(State.data["eq"].get("accessory", "")))
	_apply_frame()

func _setup_gear_slot(slot: String, item: String) -> void:
	var node: Sprite2D = helmet_node if slot == "helmet" else accessory_node
	var valid: bool = item != "" and Data.items.has(item)
	var meta: Dictionary = Data.gear_meta(_skin_key, item) if valid else {}
	# cropped overlay pixel (0,0) sits at source pixel (ox, oy) of the 128x160 hero
	# frame; the hero frame centre (64, 80) is the player origin.
	var base := Vector2(float(meta.get("ox", 0)) - 64.0, float(meta.get("oy", 0)) - 80.0) * 0.25
	if slot == "helmet":
		helmet_item = item if valid else ""
		_helmet_meta = meta
		_helmet_base = base
	else:
		accessory_item = item if valid else ""
		_accessory_meta = meta
		_accessory_base = base
	if not valid:
		node.visible = false
		node.texture = null
		return
	if not meta.is_empty():
		node.centered = false
		node.offset = Vector2.ZERO
		node.scale = Vector2(0.25, 0.25)
		node.position = base
		node.visible = true
	else:
		# Fallback for an item without baked art: a small coloured marker keeps it
		# visible instead of silently vanishing.
		var it: Dictionary = Data.items[item]
		var col := Data.color_of(int(it.get("col", 0x888888)))
		node.centered = true
		node.offset = Vector2.ZERO
		node.scale = Vector2(0.5, 0.5) if slot == "helmet" else Vector2(0.35, 0.35)
		node.texture = _make_circle_tex(col, 10 if slot == "helmet" else 6, slot == "helmet")
		node.visible = true
	_update_gear_frames()

func weapon_kind() -> String:
	var it: Dictionary = Data.items.get(str(State.data["eq"].get("weapon", "blade")), {})
	return str(it.get("k", "sword"))

func frames_for(anim_name: String, dir: String) -> Array:
	var nosword := weapon_kind() != "sword"
	var key := anim_name + "|" + dir + ("|held" if nosword else "")
	if not _frames.has(key):
		_frames[key] = Data.hero_frame_list(_skin_key, dir, anim_name, nosword)
	return _frames[key]

func set_anim(anim_name: String, dir: String, restart: bool = false) -> void:
	if anim != anim_name or anim_dir != dir or restart:
		anim = anim_name
		anim_dir = dir
		if restart:
			anim_t = 0.0
			anim_frame = 0
			_apply_frame()

func _rate_for(anim_name: String) -> float:
	match anim_name:
		"walk": return 11.0
		"run": return 15.0
		"idle": return 6.0
		"attack": return 18.0
		"dodge": return 18.0
		"jump": return 12.0
		"hurt": return 9.0
	return 10.0

func _apply_frame() -> void:
	var arr := frames_for(anim, anim_dir)
	if arr.is_empty():
		return
	sprite.texture = arr[clampi(anim_frame, 0, arr.size() - 1)]
	_update_gear_frames()

func _gear_frame_key() -> String:
	var arr := frames_for(anim, anim_dir)
	var idx := clampi(anim_frame, 0, max(0, arr.size() - 1))
	return Data.hero_frame_key(anim, anim_dir, idx)

# Keeps the helmet/accessory overlay textures on the same animation frame as the
# body. Called from _apply_frame() for every frame change (including death).
func _update_gear_frames() -> void:
	var key := _gear_frame_key()
	if helmet_node.visible and not _helmet_meta.is_empty():
		helmet_node.texture = Data.gear_frame(_skin_key, helmet_item, key)
	if accessory_node.visible and not _accessory_meta.is_empty():
		accessory_node.texture = Data.gear_frame(_skin_key, accessory_item, key)

func _advance_anim(delta_ms: float, speed: float = 1.0) -> void:
	var arr := frames_for(anim, anim_dir)
	if arr.is_empty():
		return
	anim_t += delta_ms * _rate_for(anim) * speed / 1000.0
	var n := arr.size()
	if anim in ["attack", "dodge", "hurt"]:
		if anim_t >= 1.0:
			anim_frame = int(min(float(n - 1), floor(anim_t)))
		anim_frame = clampi(anim_frame, 0, n - 1)
	else:
		anim_frame = int(floor(anim_t)) % n
	_apply_frame()

func _now() -> float:
	return world.now_ms

func _sync_depth() -> void:
	# Stage 39 correction: sort with the world by Ayla's foot line. World sprites
	# use the same 500 offset (see World._sort_z), so she draws behind trunks,
	# roofs, stalls and wells while standing above them, and in front below them.
	z_index = 500 + int(clamp(position.y, -3900.0, 3500.0))

# ------------------------------------------------------------------ actions
func try_jump() -> void:
	var t := _now()
	if dead or t < next_jump_at or t < dodge_until or t < jump_until or t < hit_stun:
		return
	var m := move_input.length()
	var dirv := (move_input / m) if m > 0.2 else Vector2(cos(face), sin(face))
	jump_at = t
	jump_until = t + JUMP_DUR
	next_jump_at = t + 730.0
	jump_v = dirv.normalized() * 155.0
	jump_lift = 0.0
	air_atk = false
	air_atk_until = 0.0
	world.sparks(position.x, position.y + 12, 0xd8c8a0, 5, 22)
	Sfx.play("jump")

func _update_jump(delta_ms: float) -> void:
	var t := _now()
	if jump_until <= 0.0:
		return
	if t >= jump_until:
		_land_jump()
		return
	var k: float = clamp((t - jump_at) / JUMP_DUR, 0.0, 1.0)
	jump_lift = sin(PI * k) * JUMP_H
	if not air_atk and queued["attack"]:
		air_atk = true
		air_atk_until = t + 2000.0
		queued["attack"] = false
		world.sparks(position.x, position.y + 4, Data.el[el]["col"], 6, 26)
		Sfx.play("swing")

func _land_jump() -> void:
	var t := _now()
	var plunge := t < air_atk_until and not dead
	jump_until = 0.0
	jump_lift = 0.0
	air_atk = false
	next_jump_at = max(next_jump_at, t + 160.0)
	world.sparks(position.x, position.y + 12, 0xd8c8a0, 8, 26)
	Sfx.play("land")
	if not plunge:
		return
	air_atk_until = 0.0
	var R := 64.0
	var dmg := 7.0 * float(stat.get("mul", 1.0))
	world.ring_fx(position.x, position.y + 4, Data.el[el]["col"], int(R), true)
	world.sparks(position.x, position.y + 4, Data.el[el]["col"], 12, 44)
	world.shake(95.0, 0.0045)
	world.player_area_hit(position.x, position.y, R, dmg, el, 280.0, false)

func attack() -> void:
	var t := _now()
	if dead or t < atk_ready or t < dodge_until or t < hit_stun or t < lunge_until:
		return
	var E: Dictionary = Data.el[el]
	combo = ((combo % 3) + 1) if (t - combo_at < float(Data.cfg.get("comboWindow", 700))) else 1
	combo_at = t
	var big := combo == 3
	var dir := 1 if combo % 2 == 1 else -1
	var shard := 1.1 if State.data["items"].has("shard") else 1.0
	var dmg := float(Data.cfg.get("attackDamage", 10)) * float(E["dmg"]) * (2.0 if big else 1.0) * shard
	var rng := float(E["range"]) * (1.3 if big else 1.0)
	atk_total = float(E["cd"]) + (150.0 if big else 0.0)
	atk_ready = t + atk_total
	attack_anim_until = t + 235.0
	hurt_anim_until = 0.0
	anim_frame = 0
	set_anim("attack", Data.dir_name(face), true)
	var step := 220.0 if el == "wind" else (100.0 if el == "earth" else 150.0)
	lunge_until = t + 90.0
	velocity = Vector2(cos(face), sin(face)) * step
	Sfx.elem(el)
	sprite.scale = Vector2(0.2875, 0.225)
	world.swing_fx(el, face, big, dir)
	world.slash_fx(el, face, rng, big, dir)
	if el == "earth":
		world.shake(60.0, 0.002)
	world.player_attack_hit(position, face, rng, dmg, big, el)
	# tiny squash pulse
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(0.25, 0.25), 0.09)

func switch_el(idx: int) -> void:
	var t := _now()
	if idx == el_idx or idx < 0 or idx > 3:
		return
	if t < switch_ready:
		if t > deny_at:
			Sfx.play("deny")
			deny_at = t + 300.0
		return
	el_idx = idx
	el = str(Data.order[idx])
	switch_ready = t + Data.switch_cd
	combo = 0
	Sfx.play("swap")
	Sfx.elem(el)
	world.element_switch_fx(el)
	world.popup(position.x, position.y - 34, str(Data.el[el]["name"]), Data.el[el]["css"], 14)
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2(0.3125, 0.3125), 0.1)
	tw.tween_property(sprite, "scale", Vector2(0.25, 0.25), 0.1)

# Stage 43: the Tidecaller Crest adds one extra water cone (crest) to Tidal Wave.
func water_cone_specs() -> Array:
	var out := [[130.0, 0.6, 12.0, 380.0, 2500.0]]
	if Data.has_water_crest():
		out.append([160.0, 0.72, 12.0, 420.0, 2500.0])
	return out

func special() -> void:
	var t := _now()
	if dead or t < dodge_until:
		return
	var E: Dictionary = Data.el[el]
	var cost := float(E["cost"])
	if t < float(sp_ready[el]) or energy < cost:
		if t > deny_at:
			Sfx.play("deny")
			deny_at = t + 300.0
		return
	energy -= cost
	energy_at = t + float(Data.cfg.get("regenDelay", 600))
	sp_ready[el] = t + float(E["spCd"])
	Sfx.elem(el)
	# Stage 40: set up the Gale Dash direction before the effect is created, so
	# the wind currents and trail ribbon run along the real dash direction.
	if el == "wind":
		var dirv := move_input.normalized() if move_input.length() > 0.05 else Vector2(cos(face), sin(face))
		dodge_dir = dirv
		dodge_at = t
		dodge_until = t + 260.0
		gale_until = dodge_until
		dodge_ready = dodge_until + 100.0
		gale_id += 1
		trail_col = int(Data.el["wind"]["col"])
		surge_done = true
	world.special_fx(el, face)
	match el:
		"fire":
			world.shake(150.0, 0.007)
			world.player_area_hit(position.x, position.y, 90.0, 22.0, "fire", 300.0, true)
		"water":
			for sp in water_cone_specs():
				world.player_cone_hit(position, face, float(sp[0]), float(sp[1]), float(sp[2]), "water", float(sp[3]), float(sp[4]))
			if Data.has_water_crest():
				world.popup(position.x, position.y - 34.0, "TIDECALLER", Data.el["water"]["css"], 13)
		"earth":
			shield_hp = 30.0
			shield_until = t + 4000.0
			world.popup(position.x, position.y - 34, "GUARD", Data.el["earth"]["css"], 13)
			world.player_area_hit(position.x, position.y, 55.0, 8.0, "earth", 260.0, false)
		"wind":
			pass

func dodge() -> void:
	var t := _now()
	if dead or t < dodge_ready or t < dodge_until:
		return
	var cost := float(Data.cfg.get("dodgeCost", 25))
	if energy < cost:
		if t > deny_at:
			Sfx.play("deny")
			deny_at = t + 300.0
		return
	energy -= cost
	energy_at = t + float(Data.cfg.get("regenDelay", 600))
	dodge_at = t
	dodge_until = t + float(Data.cfg.get("dodgeMs", 200))
	dodge_ready = t + float(Data.cfg.get("dodgeCd", 450))
	surge_done = false
	var m := move_input.length()
	dodge_dir = (move_input / m).normalized() if m > 0.05 else Vector2(cos(face), sin(face))
	dodge_anim_dir = Data.dir_name(atan2(dodge_dir.y, dodge_dir.x))
	attack_anim_until = 0.0
	hurt_anim_until = 0.0
	anim_frame = 0
	set_anim("dodge", dodge_anim_dir, true)
	world.sparks(position.x, position.y + 14, 0xd9cfae, 4, 14)
	Sfx.play("dodge")
	trail_col = 0x6ec6ff
	surge_done = false

func check_surge() -> void:
	var t := _now()
	if t >= dodge_until or t < dodge_at or surge_done or dead:
		return
	if t - dodge_at < 55.0:
		return
	var close: bool = world.enemy_near(position, 34.0) or world.shot_near(position, 26.0)
	if not close:
		return
	surge_done = true
	surge_until = t + 1300.0
	energy = min(float(Data.cfg.get("energyMax", 100)), energy + 18.0)
	world.surge_stun(position, 82.0, t + 420.0)
	world.ring_fx(position.x, position.y + 6, 0xaee8ff, 60, true)
	world.sparks(position.x, position.y, 0xaee8ff, 12, 40)
	world.popup(position.x, position.y - 34, "AETHER SURGE!", "#bff4ff", 14)
	Sfx.play("surge")

func use_tonic() -> bool:
	if dead:
		return false
	if int(State.data["items"].get("tonic", 0)) <= 0:
		world.toast("No Aether Tonics.")
		return false
	var max_en := float(Data.cfg.get("energyMax", 100))
	if energy >= max_en - 0.5:
		world.toast("Energy is already full.")
		return false
	State.data["items"]["tonic"] = int(State.data["items"]["tonic"]) - 1
	if int(State.data["items"]["tonic"]) <= 0:
		State.data["items"].erase("tonic")
	energy = max_en
	energy_at = 0.0
	world.popup(position.x, position.y - 34, "ENERGY FULL", "#8fd8ff", 14)
	world.ring_fx(position.x, position.y + 4, 0x6ec6ff, 30, true)
	Sfx.play("swap")
	State.commit()
	return true

func use_potion() -> bool:
	if dead:
		return false
	if int(State.data["items"].get("potion", 0)) <= 0:
		world.toast("No potions. Tobin sells them.")
		return false
	State.data["items"]["potion"] = int(State.data["items"]["potion"]) - 1
	if int(State.data["items"]["potion"]) <= 0:
		State.data["items"].erase("potion")
	hp = min(float(max_hp), hp + 40.0)
	world.popup(position.x, position.y - 30, "+40", "#8fffb0", 14)
	world.ring_fx(position.x, position.y + 4, 0x7fe8ff, 26, true)
	State.commit()
	return true

func hurt(raw_dmg: float, from_pos: Vector2) -> void:
	var t := _now()
	if dead or t < invul_until or t < dodge_until:
		return
	if jump_until > 0.0 and jump_lift > 8.0:
		return
	var dmg: float = max(1.0, round(raw_dmg * (1.0 - min(0.6, float(stat.get("def", 0)) * 0.04))))
	if shield_hp > 0.0 and t < shield_until:
		var ab: float = min(dmg, shield_hp)
		shield_hp -= ab
		dmg -= ab
		world.popup(position.x, position.y - 30, "BLOCK", Data.el["earth"]["css"], 12)
		world.sparks(position.x, position.y, int(Data.el["earth"]["col"]), 6, 24)
		Sfx.play("hit")
		invul_until = t + 300.0
		if dmg <= 0.0:
			return
	invul_until = t + float(Data.cfg.get("invulMs", 800))
	hp = max(0.0, hp - dmg)
	var a := (position - from_pos).angle()
	velocity = Vector2(cos(a), sin(a)) * 260.0
	hit_stun = t + 150.0
	attack_anim_until = 0.0
	hurt_anim_until = t + 240.0
	sprite.modulate = Color(1.0, 0.6, 0.6)
	var tw := create_tween()
	tw.tween_callback(func(): if is_instance_valid(sprite): sprite.modulate = Color.WHITE).set_delay(0.15)
	world.popup(position.x, position.y - 20, "-" + str(int(dmg)), "#ff7a7a", 16)
	world.sparks(position.x, position.y, 0xff5a5a, 8, 28)
	world.shake(120.0, 0.006)
	Sfx.play("hurt")
	if hp <= 0.0:
		dead = true
		velocity = Vector2.ZERO
		jump_until = 0.0
		jump_lift = 0.0
		air_atk = false
		hit_stun = 0.0
		# fall to the last hurt frame and keep weapon and gear attached to it
		set_anim("hurt", Data.dir_name(face), true)
		anim_frame = 1
		sprite.position = Vector2.ZERO
		_apply_frame()
		_update_held_weapon()
		_update_gear()
		Sfx.play("die")
		world.on_player_died()

func take_projectile(s: Dictionary) -> void:
	hurt(float(s["dmg"]), Vector2(s["x"], s["y"]))
	if s.get("el", "") == "water":
		slow_until = _now() + 1200.0
		world.end_shot(s, "hit")

# ------------------------------------------------------------------ per-frame
func step(delta_ms: float) -> void:
	if joystick_override.length() > 0.1:
		move_input = joystick_override
	if dead:
		velocity = Vector2.ZERO
		_advance_anim(delta_ms)
		# keep gear attached to the fallen pose
		sprite.position = Vector2(0, -jump_lift)
		_update_held_weapon()
		_update_gear()
		_sync_depth()
		return
	var t := _now()
	# energy regeneration
	if t > energy_at:
		energy = min(float(Data.cfg.get("energyMax", 100)), energy + float(Data.cfg.get("energyRegen", 22)) * float(stat.get("regen", 1.0)) * delta_ms / 1000.0)
	# queued actions (touch / UI)
	if queued["switch"] >= 0:
		var idx: int = queued["switch"]
		queued["switch"] = -1
		switch_el(idx)
	if queued["special"]:
		queued["special"] = false
		special()
	if queued["dodge"]:
		queued["dodge"] = false
		dodge()
	if queued["jump"]:
		queued["jump"] = false
		try_jump()
	_update_jump(delta_ms)
	var dodging := t < dodge_until
	var gale := t < gale_until
	if t < hit_stun and not dodging:
		velocity = velocity.move_toward(Vector2.ZERO, 1400.0 * delta_ms / 1000.0)
	elif t < lunge_until and not dodging:
		velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta_ms / 1000.0)
	elif dodging:
		var sp := float(Data.cfg.get("dodgeSpeed", 350.0))
		velocity = dodge_dir * sp
		if gale:
			world.gale_hit(self, gale_id, 30.0, 14.0, t)
		if t > trail_at:
			trail_at = t + 35.0
			world.spawn_afterimage(position, sprite.texture, trail_col, 0.55)
		sprite.modulate.a = 0.55
		# Stage 22 fix: the dodge-through Aether Surge check was never called.
		check_surge()
	else:
		var m := move_input.length()
		if m > 0.05:
			var strength: float = min(m, 1.0)
			var n := move_input / m
			var speed: float = CFG_MOVE_SPEED * (1.0 + 0.1 * strength if m > 0.9 else 1.0) * (0.6 if t < slow_until else 1.0)
			var target: Vector2 = n * speed * min(m, 1.0)
			var ea := 1.0 - exp(-delta_ms / 14.0)
			velocity = velocity.lerp(target, ea)
			face = atan2(n.y, n.x)
			fwd = n
		else:
			var ed := 1.0 - exp(-delta_ms / 26.0)
			velocity = velocity * (1.0 - ed)
			if velocity.length() < 5.0:
				velocity = Vector2.ZERO
		if queued["attack"] and t >= atk_ready:
			queued["attack"] = false
			attack()
		else:
			queued["attack"] = false
		sprite.modulate.a = (0.4 if int(t / 80.0) % 2 == 0 else 1.0) if t < invul_until else 1.0
	move_and_slide()
	# walk dust
	if not dodging and jump_until <= 0.0 and t > dust_at and velocity.length() > 40.0:
		dust_at = t + 110.0
		world.sparks(position.x, position.y + 12, 0xc9b89a, 2, 14)
	var pb: Rect2 = world.play_bounds
	position.x = clamp(position.x, pb.position.x + 8.0, pb.end.x - 8.0)
	position.y = clamp(position.y, pb.position.y + 10.0, pb.end.y - 6.0)
	if not dodging:
		var jx := 0.0
		if world.joystick_vec.length() > 0.1:
			var jm: float = world.joystick_vec.length()
			if jm > 0: jx = 1.0
		if jx > 0.5 or move_input.length() > 0.2:
			face = atan2(move_input.y, move_input.x)
	# animation
	_update_anim(delta_ms, dodging)
	# jump render
	sprite.position = Vector2(0, -jump_lift)
	_update_held_weapon()
	_update_gear()
	# depth and shadow
	_sync_depth()
	shadow.position = Vector2(0, 15)
	shadow.scale = Vector2(0.36 - 0.14 * clamp(jump_lift / JUMP_H, 0.0, 1.0), 0.22)
	shadow.modulate.a = 0.55 - 0.24 * clamp(jump_lift / JUMP_H, 0.0, 1.0)

func _make_circle_tex(col: Color, r: int, helmet: bool) -> Texture2D:
	var size := r * 2 + 4
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := size / 2.0
	var cy := size / 2.0
	for y in range(size):
		for x in range(size):
			var dx := float(x) - cx
			var dy := float(y) - cy
			var rr := sqrt(dx * dx + dy * dy)
			if rr <= float(r):
				img.set_pixel(x, y, col)
			elif rr <= float(r) + 1.0:
				img.set_pixel(x, y, Color(col.r * 0.6, col.g * 0.6, col.b * 0.6, 1.0))
	# helmet: slightly darker band across middle
	if helmet:
		for y in range(size):
			for x in range(size):
				var dy2 := float(y) - cy
				if abs(dy2) < 1.5:
					var rr2 := sqrt(pow(float(x) - cx, 2) + dy2 * dy2)
					if rr2 <= float(r) - 1.0:
						img.set_pixel(x, y, Color(col.r * 0.4, col.g * 0.4, col.b * 0.4, 1.0))
	return ImageTexture.create_from_image(img)

# Helmet and accessory layers are positioned per frame by _update_gear_frames()
# (texture) and _update_gear() (offset + jump lift). Layering: body (0) <
# accessory (1) < helmet (2) < held weapon (3, or -1 behind the body when facing
# up), which matches the reference draw order.
func _update_gear() -> void:
	if helmet_node.visible:
		if not _helmet_meta.is_empty():
			helmet_node.position = _helmet_base + Vector2(0, -jump_lift)
		else:
			helmet_node.position = Vector2(0, -jump_lift - 10)
	if accessory_node.visible:
		if not _accessory_meta.is_empty():
			accessory_node.position = _accessory_base + Vector2(0, -jump_lift)
		else:
			accessory_node.position = Vector2(0, -jump_lift + 3)

func _pose_at(action: String, dir: String, frame: int) -> Dictionary:
	if not Data.poses.has(action):
		return {}
	var dir_poses: Dictionary = Data.poses[action]
	if not dir_poses.has(dir):
		return {}
	var arr: Array = dir_poses[dir]
	if arr.is_empty():
		return {}
	return arr[clampi(frame, 0, arr.size() - 1)]

# Local offset of the weapon grip for the current animation frame (hand anchor).
# Uses the same pose data and squash scaling as the held weapon, so effects that
# use grip_point() sit exactly where the weapon is held.
func _grip_local() -> Vector2:
	var action := anim
	if not Data.poses.has(action):
		action = "idle"
	var p := _pose_at(action, anim_dir, anim_frame)
	if p.is_empty():
		return Vector2(0.0, -6.0 - jump_lift)
	var bx: float = sprite.scale.x / 0.25
	var by: float = sprite.scale.y / 0.25
	return Vector2((float(p.get("x", 16.0)) - 16.0) * bx, (float(p.get("y", 20.0)) - 20.0) * by - jump_lift)

func grip_point() -> Vector2:
	return position + _grip_local()

# Stage 40: direction the sword blade points in for the current facing and
# attack frame. Uses the baked sword angles so effects follow the real weapon.
func blade_angle() -> float:
	if not SWORD_SWING_DEG.has(anim_dir):
		return face
	var arr: Array = SWORD_SWING_DEG[anim_dir]
	var fr: int = clampi(anim_frame, 0, arr.size() - 1)
	var a: float = deg_to_rad(float(arr[fr]))
	if anim_dir == "left":
		a = PI - a
	return a

func blade_tip() -> Vector2:
	var a := blade_angle()
	return grip_point() + Vector2(cos(a), sin(a)) * BLADE_LEN

func _update_held_weapon() -> void:
	var wk := weapon_kind()
	if wk == "sword":
		held_weapon.visible = false
		return
	held_weapon.visible = true
	# keep weapon attached during jump (it lifts with the hero art)
	# z: behind body when facing away
	if anim_dir == "up":
		held_weapon.z_index = -1
	else:
		held_weapon.z_index = 3
	# pose lookup
	var action := anim
	if not (action in ["walk", "run", "idle", "attack", "dodge", "hurt", "jump"]):
		action = "idle"
	if not Data.poses.has(action):
		held_weapon.visible = false
		return
	var dir_poses: Dictionary = Data.poses[action]
	if not dir_poses.has(anim_dir):
		held_weapon.visible = false
		return
	var arr: Array = dir_poses[anim_dir]
	if arr.is_empty():
		held_weapon.visible = false
		return
	var step := clampi(anim_frame, 0, arr.size() - 1)
	var p: Dictionary = arr[step]
	var wAng: float = float(p.get("a", 0.0))
	# attach to the per-frame hand grip; lift with the hero art during a jump
	held_weapon.position = _grip_local()
	held_weapon.rotation = wAng

func _update_anim(delta_ms: float, dodging: bool) -> void:
	var t := _now()
	var mv := velocity.length()
	var moving := mv > 8.0
	var facing_dir := Data.dir_name(face)
	if dodging:
		set_anim("dodge", dodge_anim_dir)
		_advance_anim(delta_ms)
	elif t < hurt_anim_until:
		set_anim("hurt", facing_dir)
		_advance_anim(delta_ms)
	elif t < attack_anim_until:
		set_anim("attack", facing_dir)
		_advance_anim(delta_ms)
	elif jump_until > 0.0:
		set_anim("jump", Data.dir_name(face))
		_advance_anim(delta_ms, 2.0)
	elif moving:
		var ax: float = abs(velocity.x)
		var ay: float = abs(velocity.y)
		var vert := move_dir == "up" or move_dir == "down"
		var use_vert: bool = (not (ax > ay * 0.9)) if vert else (ay > ax * 1.2)
		var dir := ("up" if velocity.y < 0 else "down") if use_vert else ("left" if velocity.x < 0 else "right")
		move_dir = dir
		if run_mode:
			if mv < 92.0: run_mode = false
		elif mv > 118.0:
			run_mode = true
		set_anim("run" if run_mode else "walk", dir)
		_advance_anim(delta_ms, clamp(mv / (150.0 if run_mode else 95.0), 0.55, 1.2))
	else:
		set_anim("idle", facing_dir)
		_advance_anim(delta_ms)
