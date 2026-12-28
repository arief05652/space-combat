extends Node
## Retro SFX synthesized in code at startup. No audio files in the kit.

const RATE := 22050
const MAX := 32767
const POOL := 10

var _players: Array[AudioStreamPlayer] = []
var _idx := 0
var _sounds := {}
var _music_player: AudioStreamPlayer
var _music := {}
var _music_name := ""

const FX := {
	"shoot":   {"type": "square", "freq": 900.0, "slide": -500.0, "dur": 0.08, "vol": 0.3},
	"shoot2":  {"type": "square", "freq": 700.0, "slide": -350.0, "dur": 0.09, "vol": 0.28},
	"hit":     {"type": "noise",  "dur": 0.12, "vol": 0.5},
	"boom_s":  {"type": "noise",  "dur": 0.35, "vol": 0.6},
	"boom":    {"type": "noise",  "dur": 0.55, "vol": 0.75},
	"pickup":  {"type": "square", "freq": 520.0, "slide": 260.0, "dur": 0.16, "vol": 0.32},
	"powerup": {"type": "square", "freq": 400.0, "slide": 420.0, "dur": 0.35, "vol": 0.32},
	"warn":    {"type": "square", "freq": 180.0, "slide": 90.0, "dur": 0.5, "vol": 0.38},
	"gameover":{"type": "saw",    "freq": 220.0, "slide": -150.0, "dur": 0.9, "vol": 0.4},
	"win":     {"type": "square", "freq": 523.0, "slide": 392.0, "dur": 0.6, "vol": 0.4},
}

# BGM: chiptune loops in A natural minor, 32 sixteenth-steps. Bass + arpeggio +
# hi-hat + kick, all synthesized here so the project ships no audio files.
const MUSIC_ROOT := 110.0  # A2
const MUSIC := {
	"menu": {
		"step": 0.115,
		"bass": [0, 0, 0, 0, 0, 0, 0, 0, -2, -2, -2, -2, -4, -4, -4, -4,
			-5, -5, -5, -5, -5, -5, -5, -5, -4, -4, -4, -4, -2, -2, -2, -2],
		"arp": [12, 15, 19, 24, 19, 15, 12, 15, 10, 14, 17, 22, 17, 14, 10, 14,
			8, 12, 15, 20, 15, 12, 8, 12, 7, 11, 14, 19, 14, 11, 7, 11],
		"hat": 4,
		"kick": 8,
	},
	"game": {
		"step": 0.085,
		"bass": [0, 0, 0, -2, 0, 0, 0, -2, -2, -2, -2, -4, -2, -2, -2, -4,
			-4, -4, -4, -5, -4, -4, -4, -5, -5, -5, -5, -4, -5, -5, -5, -4],
		"arp": [12, 19, 15, 19, 12, 19, 15, 19, 10, 17, 14, 17, 10, 17, 14, 17,
			8, 15, 12, 15, 8, 15, 12, 15, 7, 14, 11, 14, 7, 14, 11, 14],
		"hat": 2,
		"kick": 4,
	},
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in POOL:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		_players.append(p)
	for name in FX:
		_sounds[name] = _make(FX[name])
	_music_player = AudioStreamPlayer.new()
	_music_player.volume_db = -12.0
	add_child(_music_player)
	for name in MUSIC:
		_music[name] = _make_loop(MUSIC[name])


func play_music(name: String) -> void:
	if _music_name == name or not _music.has(name):
		return
	_music_name = name
	_music_player.stream = _music[name]
	_music_player.play()


func play(name: String, pitch := 1.0) -> void:
	if not _sounds.has(name):
		return
	var p := _players[_idx]
	_idx = (_idx + 1) % POOL
	p.pitch_scale = pitch
	p.stream = _sounds[name]
	p.play()


func _make(param: Dictionary) -> AudioStreamWAV:
	var dur: float = param["dur"]
	var n := int(RATE * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	var f: float = param.get("freq", 0.0)
	var slide: float = param.get("slide", 0.0)
	var typ: String = param.get("type", "square")
	var vol: float = param.get("vol", 0.5)
	var phase := 0.0
	var noise_phase := 0.0
	for i in n:
		var t := float(i) / RATE
		var fr := maxf(30.0, f + slide * (t / dur))
		phase += fr / RATE
		var v := 0.0
		match typ:
			"square":
				v = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			"saw":
				v = 2.0 * fmod(phase, 1.0) - 1.0
			"noise":
				noise_phase = 0.0  # fresh value below
				v = randf_range(-1.0, 1.0)
		var env := exp(-4.0 * t / dur)
		var s := clampf(v * vol * env * MAX, -MAX, MAX)
		var b := int(s)
		data[i * 2] = b & 0xFF
		data[i * 2 + 1] = (b >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	return w


func _make_loop(cfg: Dictionary) -> AudioStreamWAV:
	var step: float = cfg["step"]
	var bass: Array = cfg["bass"]
	var arp: Array = cfg["arp"]
	var hat: int = cfg["hat"]
	var kick: int = cfg["kick"]
	var n_steps: int = bass.size()
	var per_step := int(step * RATE)
	# Two rounds, the second with the arpeggio an octave up, so the loop is
	# long enough not to feel repetitive.
	var total := per_step * n_steps * 2
	var buf := PackedFloat32Array()
	buf.resize(total)
	for i in n_steps * 2:
		var j := i % n_steps
		var start := i * per_step
		var end := mini(total, start + per_step)
		var bf: float = MUSIC_ROOT * pow(2.0, float(bass[j]) / 12.0)
		var af: float = MUSIC_ROOT * pow(2.0, float(arp[j] + (12 if i >= n_steps else 0)) / 12.0)
		var ph_b := 0.0
		var ph_a := 0.0
		var ph_k := 0.0
		for s in range(start, end):
			var t := float(s - start) / RATE
			var v := 0.0
			ph_b += bf / RATE
			v += (1.0 if fmod(ph_b, 1.0) < 0.5 else -1.0) * 0.30 * (1.0 - 0.35 * t / step)
			ph_a += af / RATE
			v += (1.0 if fmod(ph_a, 1.0) < 0.5 else -1.0) * 0.16 * exp(-9.0 * t)
			if i % hat == 0 and t < 0.03:
				v += randf_range(-1.0, 1.0) * 0.09 * (1.0 - t / 0.03)
			if i % kick == 0 and t < 0.1:
				ph_k += (130.0 - 900.0 * t) / RATE
				v += sin(ph_k * TAU) * 0.45 * (1.0 - t / 0.1)
			buf[s] = v
	var data := PackedByteArray()
	data.resize(total * 2)
	for i in total:
		var b := int(clampf(buf[i] * MAX, -MAX, MAX))
		data[i * 2] = b & 0xFF
		data[i * 2 + 1] = (b >> 8) & 0xFF
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = total
	return w