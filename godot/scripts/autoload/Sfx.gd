extends Node
## Sfx: small synthesized sound effects (the reference uses WebAudio oscillators).
## Tones are generated once as AudioStreamWAV and played through a small player pool.

const RATE := 22050
var muted := false
var _cache: Dictionary = {}
var _players: Array = []
var _next := 0

func _ready() -> void:
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	_gen("swing", 500, 200, 0.12, "saw", 0.05)
	_gen("hit", 220, 60, 0.12, "square", 0.09)
	_gen("dodge", 300, 700, 0.12, "tri", 0.06)
	_gen("hurt", 160, 50, 0.25, "saw", 0.10)
	_gen("warn", 700, 700, 0.08, "square", 0.04)
	_gen("die", 300, 40, 0.35, "square", 0.08)
	_gen("deny", 120, 100, 0.08, "square", 0.04)
	_gen("swap", 400, 900, 0.15, "tri", 0.06)
	_gen("jump", 360, 720, 0.16, "tri", 0.05)
	_gen("land", 150, 70, 0.10, "tri", 0.055)
	_gen("surge", 880, 1320, 0.20, "sine", 0.065)
	_gen("react", 520, 1160, 0.18, "tri", 0.065)
	_gen("cast", 190, 95, 0.22, "saw", 0.05)
	_gen("elem_fire", 300, 120, 0.14, "saw", 0.06)
	_gen("elem_water", 600, 350, 0.14, "tri", 0.06)
	_gen("elem_earth", 140, 70, 0.14, "square", 0.06)
	_gen("elem_wind", 900, 500, 0.14, "sine", 0.06)
	# Stage 38: cinematic dialogue sounds (open, advance, choice, close, typewriter tick)
	_gen("dlg_open", 420, 660, 0.16, "tri", 0.05)
	_gen("dlg_advance", 640, 860, 0.07, "tri", 0.04)
	_gen("dlg_choice", 760, 1080, 0.12, "tri", 0.055)
	_gen("dlg_close", 560, 320, 0.12, "tri", 0.04)
	_gen("dlg_text", 880, 900, 0.028, "sine", 0.018)

func _gen(name: String, f1: float, f2: float, dur: float, wave: String, vol: float) -> void:
	var n := int(dur * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var k: float = float(i) / max(1, n - 1)
		var f := f1 * pow(max(f2, 1.0) / f1, k)
		var ph := fmod(t * f * TAU, TAU)
		var v := 0.0
		match wave:
			"saw": v = (ph / PI) - 1.0
			"square": v = 1.0 if ph < PI else -1.0
			"tri": v = 2.0 * abs((ph / PI) - 1.0) - 1.0
			_: v = sin(ph)
		var env := pow(1.0 - k, 1.6)
		var s := int(clamp(v * env * vol, -1.0, 1.0) * 32000.0)
		data.encode_s16(i * 2, s)
	var st := AudioStreamWAV.new()
	st.format = AudioStreamWAV.FORMAT_16_BITS
	st.mix_rate = RATE
	st.stereo = false
	st.data = data
	_cache[name] = st

func play(name: String) -> void:
	if muted or not _cache.has(name):
		return
	var p: AudioStreamPlayer = _players[_next % _players.size()]
	_next += 1
	p.stream = _cache[name]
	p.play()

func elem(elm: String) -> void:
	play("elem_" + elm)

func toggle_mute() -> bool:
	muted = not muted
	return muted
