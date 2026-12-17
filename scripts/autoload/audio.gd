extends Node
## Chiptune synth. Every sound effect and music loop is generated from
## square, triangle, saw and noise waves when first needed, then cached.
## Also runs the beat clock that the rhythm games read.

const RATE := 16000
const SFX_VOICES := 14

var _sfx := {}
var _notes := {}
var _songs := {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0
var music: AudioStreamPlayer
var music_name := ""
var music_bpm := 120.0
var _last_pos := 0.0
var _loops := 0
var _loop_len := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in SFX_VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_players.append(p)
	music = AudioStreamPlayer.new()
	add_child(music)
	for i in LAYERS.size():
		var lp := AudioStreamPlayer.new()
		add_child(lp)
		_layer_players.append(lp)
	# The synth mixes quietly (about -23 dB average). Push the master bus up 6 dB
	# and catch the peaks with a limiter so nothing clips.
	var lim := AudioEffectHardLimiter.new()
	lim.pre_gain_db = 6.0
	lim.ceiling_db = -0.5
	AudioServer.add_bus_effect(0, lim)
	apply_volumes()


func apply_volumes() -> void:
	var g = get_node_or_null("/root/Game")
	var mv := 0.7
	var sv := 0.8
	if g:
		mv = float(g.opts.music)
		sv = float(g.opts.sfx)
	if music:
		music.volume_db = linear_to_db(maxf(mv, 0.0001)) - 6.0
	for p in _players:
		p.volume_db = linear_to_db(maxf(sv, 0.0001)) - 4.0


# ------------------------------------------------------------------ synthesis

static func _freq(midi: float) -> float:
	return 440.0 * pow(2.0, (midi - 69.0) / 12.0)


## Renders one tone into a float array.
## wave: square, pulse, tri, saw, noise, sine. slide: semitones over the tone.
func _tone(freq: float, dur: float, wave := "square", vol := 0.5, attack := 0.005, decay := 1.0, slide := 0.0, rng: RandomNumberGenerator = null) -> PackedFloat32Array:
	if rng == null:
		rng = _rng
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	var noise_v := 0.0
	var noise_t := 0.0
	for i in n:
		var t := float(i) / RATE
		var k := t / dur
		var f := freq * pow(2.0, slide * k / 12.0)
		phase = fmod(phase + f / RATE, 1.0)
		var s := 0.0
		match wave:
			"square":
				s = 1.0 if phase < 0.5 else -1.0
			"pulse":
				s = 1.0 if phase < 0.25 else -1.0
			"tri":
				s = 4.0 * absf(phase - 0.5) - 1.0
			"saw":
				s = 2.0 * phase - 1.0
			"sine":
				s = sin(phase * TAU)
			"noise":
				noise_t += f / RATE
				if noise_t >= 1.0:
					noise_t -= 1.0
					noise_v = rng.randf_range(-1.0, 1.0)
				s = noise_v
		var env := minf(1.0, t / attack) if attack > 0.0 else 1.0
		env *= pow(1.0 - k, decay) if decay > 0.0 else 1.0
		out[i] = s * vol * env
	return out


func _to_wav(buf: PackedFloat32Array, loop := false) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(buf.size() * 2)
	for i in buf.size():
		bytes.encode_s16(i * 2, int(clampf(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


func _cat(parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for p in parts:
		out.append_array(p)
	return out


func _mix_into(dst: PackedFloat32Array, src: PackedFloat32Array, at: int) -> void:
	var n := mini(src.size(), dst.size() - at)
	for i in n:
		dst[at + i] += src[i]


func _make_sfx(name: String) -> AudioStreamWAV:
	_rng.seed = hash(name)
	var b := PackedFloat32Array()
	match name:
		"swing": b = _tone(900, 0.07, "noise", 0.25, 0.002, 2.0, -12)
		"swing2": b = _tone(1100, 0.07, "noise", 0.25, 0.002, 2.0, -12)
		"swing3": b = _tone(700, 0.12, "noise", 0.3, 0.002, 1.5, -18)
		"hit": b = _cat([_tone(180, 0.03, "square", 0.5, 0.001, 0.5, -6), _tone(1600, 0.06, "noise", 0.4, 0.001, 2.0, -24)])
		"hit2": b = _cat([_tone(220, 0.03, "square", 0.5, 0.001, 0.5, -6), _tone(1300, 0.07, "noise", 0.4, 0.001, 2.0, -24)])
		"finisher": b = _cat([_tone(110, 0.05, "square", 0.6, 0.001, 0.3, -12), _tone(900, 0.18, "noise", 0.5, 0.001, 1.5, -24)])
		"hurt": b = _tone(300, 0.18, "square", 0.45, 0.001, 1.0, -14)
		"enemy_hurt": b = _tone(500, 0.08, "pulse", 0.35, 0.001, 1.0, -10)
		"burst": b = _tone(2400, 0.3, "noise", 0.35, 0.001, 1.2, -30)
		"dodge": b = _tone(400, 0.1, "tri", 0.4, 0.002, 1.0, 12)
		"coin": b = _cat([_tone(1319, 0.04, "square", 0.25), _tone(1760, 0.09, "square", 0.25)])
		"select": b = _cat([_tone(880, 0.04, "pulse", 0.3), _tone(1320, 0.07, "pulse", 0.3)])
		"move": b = _tone(660, 0.035, "pulse", 0.25)
		"back": b = _tone(440, 0.07, "pulse", 0.25, 0.002, 1.0, -5)
		"buy": b = _cat([_tone(784, 0.05, "square", 0.3), _tone(1047, 0.05, "square", 0.3), _tone(1568, 0.1, "square", 0.3)])
		"right": b = _cat([_tone(1047, 0.07, "square", 0.3), _tone(1568, 0.14, "square", 0.3)])
		"wrong": b = _cat([_tone(220, 0.1, "saw", 0.4, 0.002, 0.2), _tone(165, 0.2, "saw", 0.4, 0.002, 1.0)])
		"miss": b = _tone(200, 0.12, "saw", 0.3, 0.002, 1.0, -7)
		"perfect": b = _tone(1760, 0.08, "pulse", 0.25, 0.001, 1.5, 7)
		"good": b = _tone(1320, 0.07, "pulse", 0.22, 0.001, 1.5)
		"stamp": b = _cat([_tone(90, 0.06, "square", 0.7, 0.001, 0.4, -12), _tone(600, 0.12, "noise", 0.4, 0.001, 2.0)])
		"bleep": b = _tone(1000, 0.35, "sine", 0.45, 0.005, 0.05)
		"crash": b = _cat([_tone(120, 0.08, "square", 0.6, 0.001, 0.4, -10), _tone(3000, 0.6, "noise", 0.5, 0.001, 1.5, -20)])
		"door": b = _cat([_tone(200, 0.05, "tri", 0.5), _tone(150, 0.08, "tri", 0.5)])
		"tele": b = _tone(1200, 0.06, "pulse", 0.2)
		"sting": b = _cat([_tone(392, 0.08, "square", 0.3), _tone(523, 0.08, "square", 0.3), _tone(784, 0.3, "square", 0.3, 0.002, 1.0)])
		"semup": b = _cat([_tone(523, 0.08, "square", 0.3), _tone(659, 0.08, "square", 0.3), _tone(784, 0.08, "square", 0.3), _tone(1047, 0.35, "square", 0.3)])
		"detained": b = _cat([_tone(392, 0.2, "square", 0.3), _tone(370, 0.2, "square", 0.3), _tone(349, 0.2, "square", 0.3), _tone(330, 0.6, "square", 0.3)])
		"chime": b = _cat([_tone(523, 0.06, "tri", 0.4), _tone(784, 0.06, "tri", 0.4), _tone(1047, 0.2, "tri", 0.4)])
		"squash": b = _cat([_tone(150, 0.04, "square", 0.5, 0.001, 0.5, -12), _tone(800, 0.08, "noise", 0.35)])
		"shutter": b = _cat([_tone(4000, 0.03, "noise", 0.4), _tone(2000, 0.05, "noise", 0.35)])
		"card": b = _cat([_tone(1047, 0.06, "tri", 0.4), _tone(1319, 0.06, "tri", 0.4), _tone(1568, 0.06, "tri", 0.4), _tone(2093, 0.25, "tri", 0.4)])
		"throw": b = _tone(600, 0.08, "noise", 0.2, 0.002, 1.0, 12)
		"zap": b = _tone(1500, 0.2, "saw", 0.3, 0.001, 1.0, -24)
		"whistle": b = _tone(2200, 0.4, "sine", 0.4, 0.01, 0.2, 2)
		"tick": b = _tone(2000, 0.02, "pulse", 0.2)
		"special": b = _tone(200, 0.4, "saw", 0.4, 0.002, 1.0, 24)
		"shatter": b = _tone(5000, 0.8, "noise", 0.45, 0.001, 1.0, -36)
		"objection": b = _cat([_tone(330, 0.1, "square", 0.45), _tone(440, 0.25, "square", 0.45)])
		"type": b = _tone(1800, 0.015, "noise", 0.2)
		"heart": b = _cat([_tone(80, 0.09, "tri", 0.7, 0.002, 1.2, -6), _tone(1, 0.07, "sine", 0.0), _tone(70, 0.12, "tri", 0.55, 0.002, 1.4, -6)])
		_: b = _tone(440, 0.1)
	return _to_wav(b)


func play(name: String, pitch_var := 0.05, vol_db := 0.0, pitch := 1.0) -> void:
	if not _sfx.has(name):
		_sfx[name] = _make_sfx(name)
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _sfx[name]
	p.pitch_scale = pitch + randf_range(-pitch_var, pitch_var)
	var sv := 0.8
	var g = get_node_or_null("/root/Game")
	if g:
		sv = float(g.opts.sfx)
	p.volume_db = linear_to_db(maxf(sv, 0.0001)) - 4.0 + vol_db
	p.play()


var _coin_chain := 0
var _coin_last := 0.0


## The pixel pickup sound. Its pitch rises along a chain of quick pickups.
func coin() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	_coin_chain = _coin_chain + 1 if now - _coin_last < 0.6 else 0
	_coin_last = now
	play("coin", 0.0)
	_players[(_next - 1 + _players.size()) % _players.size()].pitch_scale = minf(1.0 + 0.06 * _coin_chain, 1.8)


## Plays a melodic note (a MIDI number), used by the piano tiles.
func note(midi: int, dur := 0.35, wave := "tri") -> void:
	var key := "%d:%s:%f" % [midi, wave, dur]
	if not _notes.has(key):
		var a := _tone(_freq(midi), dur, wave, 0.45, 0.003, 1.2)
		var b := _tone(_freq(midi + 12), dur, "pulse", 0.08, 0.003, 2.0)
		for i in a.size():
			a[i] += b[i]
		_notes[key] = _to_wav(a)
	var p := _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = _notes[key]
	p.pitch_scale = 1.0
	p.play()


# ------------------------------------------------------------------ music

## Songs: bpm, chord roots per bar (MIDI), chord type per bar, a style.
const SONGS := {
	"title": {"bpm": 124, "roots": [48, 45, 41, 43], "minor": [false, true, false, false], "lead": 2, "drums": "rock", "seed": 11},
	"hub": {"bpm": 104, "roots": [43, 40, 36, 38], "minor": [false, true, false, false], "lead": 1, "drums": "soft", "seed": 7},
	"fight": {"bpm": 144, "roots": [45, 41, 43, 40], "minor": [true, false, false, true], "lead": 2, "drums": "drive", "seed": 3},
	"boss": {"bpm": 152, "roots": [40, 40, 36, 38], "minor": [true, true, false, false], "lead": 3, "drums": "drive", "seed": 21},
	"dance": {"bpm": 120, "roots": [41, 43, 45, 45], "minor": [false, false, true, true], "lead": 1, "drums": "four", "seed": 5},
	"admin": {"bpm": 132, "roots": [38, 39, 38, 36], "minor": [true, false, true, true], "lead": 3, "drums": "drive", "seed": 404},
	"minigame": {"bpm": 116, "roots": [48, 43, 45, 41], "minor": [false, false, true, false], "lead": 1, "drums": "soft", "seed": 13},
	"ending": {"bpm": 96, "roots": [41, 43, 48, 45], "minor": [false, false, false, true], "lead": 1, "drums": "soft", "seed": 17},
}


## A song's settings: one of SONGS, or "theme_<id>" for a character's theme.
func song_def(name: String) -> Dictionary:
	if SONGS.has(name):
		return SONGS[name]
	if name.begins_with("theme_") and Roster.DATA.has(name.substr(6)):
		return Roster.theme(name.substr(6))
	return {}


## Renders a song loop. Uses its own random generator so it can run on a worker thread.
func _render_song(name: String) -> AudioStreamWAV:
	var s: Dictionary = song_def(name)
	var rng := RandomNumberGenerator.new()
	rng.seed = s.seed
	var beat := 60.0 / float(s.bpm)
	var sixteenth := beat / 4.0
	var bars := 8
	var total := int(beat * 4 * bars * RATE)
	var buf := PackedFloat32Array()
	buf.resize(total)
	var cache := {}
	var roots: Array = s.roots
	var minors: Array = s.minor
	var melody_note := 72
	for bar in bars:
		var root: int = roots[bar % roots.size()]
		var minor: bool = minors[bar % minors.size()]
		var chord := [0, 3 if minor else 4, 7, 12]
		var bar_t := bar * beat * 4.0
		# Bass: root and fifth on eighths.
		for e in 8:
			var m: int = root + (7 if e % 4 == 2 else 0) - 12 + 12
			var k := "b%d" % m
			if not cache.has(k):
				cache[k] = _tone(_freq(m), sixteenth * 1.8, "tri", 0.32, 0.003, 0.6)
			_mix_into(buf, cache[k], int((bar_t + e * beat / 2.0) * RATE))
		# Arpeggio on sixteenths.
		for q in 16:
			var m2: int = root + 24 + chord[q % 4]
			var k2 := "a%d" % m2
			if not cache.has(k2):
				cache[k2] = _tone(_freq(m2), sixteenth * 0.9, "pulse", 0.07, 0.002, 1.5)
			_mix_into(buf, cache[k2], int((bar_t + q * sixteenth) * RATE))
		# Lead: chord tones on strong beats, steps between.
		var lead_level: int = s.lead
		var step_len := 2 if lead_level >= 2 else 4
		var q2 := 0
		while q2 < 16:
			var target: int = root + 36 + chord[rng.randi() % 3]
			if q2 % 8 == 0:
				melody_note = target
			else:
				melody_note += [-2, -1, 1, 2, 0][rng.randi() % 5]
				melody_note = clampi(melody_note, root + 31, root + 46)
			var dur := step_len * sixteenth
			if rng.randf() < 0.25 and q2 % 4 == 0:
				dur *= 2.0
			var rest := rng.randf() < 0.15
			if not rest:
				var k3 := "l%d:%f" % [melody_note, dur]
				if not cache.has(k3):
					cache[k3] = _tone(_freq(melody_note), dur * 0.95, "square", 0.11, 0.004, 0.7)
				_mix_into(buf, cache[k3], int((bar_t + q2 * sixteenth) * RATE))
			q2 += int(round(dur / sixteenth))
		# Drums.
		if not cache.has("kick"):
			cache["kick"] = _tone(150, 0.12, "sine", 0.6, 0.001, 1.5, -24)
			cache["snare"] = _tone(3000, 0.12, "noise", 0.28, 0.001, 1.8, 0.0, rng)
			cache["hat"] = _tone(8000, 0.03, "noise", 0.1, 0.001, 2.0, 0.0, rng)
		for q3 in 16:
			var at := int((bar_t + q3 * sixteenth) * RATE)
			match s.drums:
				"four":
					if q3 % 4 == 0: _mix_into(buf, cache["kick"], at)
					if q3 % 8 == 4: _mix_into(buf, cache["snare"], at)
					if q3 % 2 == 1: _mix_into(buf, cache["hat"], at)
				"rock":
					if q3 == 0 or q3 == 6 or q3 == 10: _mix_into(buf, cache["kick"], at)
					if q3 % 8 == 4: _mix_into(buf, cache["snare"], at)
					if q3 % 2 == 0: _mix_into(buf, cache["hat"], at)
				"drive":
					if q3 % 4 == 0 or q3 == 14: _mix_into(buf, cache["kick"], at)
					if q3 % 8 == 4: _mix_into(buf, cache["snare"], at)
					_mix_into(buf, cache["hat"], at)
				"soft":
					if q3 == 0 or q3 == 8: _mix_into(buf, cache["kick"], at)
					if q3 == 12: _mix_into(buf, cache["snare"], at)
					if q3 % 4 == 2: _mix_into(buf, cache["hat"], at)
	# Normalise so stacked voices never clip.
	var peak := 0.0
	for i in buf.size():
		peak = maxf(peak, absf(buf[i]))
	if peak > 0.85:
		var k := 0.85 / peak
		for i in buf.size():
			buf[i] *= k
	return _to_wav(buf, true)


# ------------------------------------------------------------------ adaptive layers
# Three stems that play in sync on top of a song and fade in with danger:
# DRIVE (a kick on every beat, busier hats), BASS (a saw bass pulse) and BOSS
# (a fast saw arpeggio and snare fills, boss fights only). Each character gets
# their own rhythm and figure for every stem, so each run has its own score.

const LAYERS := ["drive", "bass", "boss"]
const LAYER_GAIN := [0.45, 0.4, 0.33]          # peak level of each stem
const BASS_RHYTHMS := ["x.x.x.x.x.x.x.x.", "xx.xx.xx.xx.x.x.", "x..x..x.x..x..x.", "x.xxx.xxx.xxx.xx"]
var _layer_players: Array[AudioStreamPlayer] = []
var _layer_streams := {}   # "song|character" -> [drive, bass, boss]
var _layer_tasks := {}     # same key -> WorkerThreadPool task id
var _layer_done := {}
var _layer_key := ""       # key of the stems now loaded into the players
var _layer_vol := [0.0, 0.0, 0.0]
## Songs that carry adaptive stems: the ones that play in hub, club and opening,
## the only screens where stems are heard. Rhythm games keep their own tempo and mix.
const LAYERED := ["fight", "boss", "admin", "hub", "minigame"]


## Target level (0..1) of each stem for the run state. Calm at 60%+ Attendance;
## DRIVE comes in first, BASS below about 45%; two SDC warnings count as danger
## on their own. BOSS is on only in a boss fight.
static func layer_mix(att: float, sdc: int, boss: bool) -> Array:
	var danger := clampf((60.0 - att) / 40.0, 0.0, 1.0)
	if sdc >= 2:
		danger = maxf(danger, 0.75)
	return [clampf(danger * 2.0, 0.0, 1.0), clampf((danger - 0.4) / 0.4, 0.0, 1.0), 1.0 if boss else 0.0]


static func layered(name: String) -> bool:
	return name in LAYERED


## Renders the three stems for a song and a character. Same length as the song
## loop, so they stay in step with it. Thread-safe: its own random generator.
func _render_layers(name: String, who: String) -> Array:
	var s: Dictionary = song_def(name)
	var v := absi(hash(who))
	var rng := RandomNumberGenerator.new()
	rng.seed = v
	var beat := 60.0 / float(s.bpm)
	var six := beat / 4.0
	var bars := 8
	var total := int(beat * 4 * bars * RATE)
	var bufs := [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	for b in bufs:
		b.resize(total)
	var kick := _tone(150, 0.12, "sine", 0.6, 0.001, 1.5, -24)
	var hat := _tone(9000, 0.025, "noise", 0.12, 0.001, 2.0, 0.0, rng)
	var snare := _tone(2600, 0.1, "noise", 0.25, 0.001, 1.8, 0.0, rng)
	var rhythm: String = BASS_RHYTHMS[v % BASS_RHYTHMS.size()]
	var climb := (v / 4) % 2 == 0       # arpeggio runs up or down
	var octave_step := 2 + (v / 8) % 3   # which steps jump the bass up an octave
	var cache := {}
	var roots: Array = s.roots
	var minors: Array = s.minor
	for bar in bars:
		var root: int = roots[bar % roots.size()]
		var chord := [0, 3 if minors[bar % minors.size()] else 4, 7, 12]
		var bar_t := bar * beat * 4.0
		for q in 16:
			var at := int((bar_t + q * six) * RATE)
			# DRIVE: four on the floor, sixteenth hats, the character's extra hit.
			if q % 4 == 0:
				_mix_into(bufs[0], kick, at)
			_mix_into(bufs[0], hat, at)
			match v % 3:
				0: if q == 14: _mix_into(bufs[0], kick, at)
				1: if q == 7 or q == 15: _mix_into(bufs[0], snare, at)
				2: if q % 8 == 6: _mix_into(bufs[0], kick, at)
			# BASS: the character's rhythm on the bar's root, octave jumps.
			if rhythm[q] == "x":
				var m: int = root - 12 + (12 if q % 4 == octave_step % 4 else 0)
				var k := "b%d" % m
				if not cache.has(k):
					cache[k] = _tone(_freq(m), six * 0.85, "saw", 0.4, 0.002, 0.8)
				_mix_into(bufs[1], cache[k], at)
			# BOSS: a fast arpeggio an octave over the lead, snare fills every 4th bar.
			var step: int = q % 4 if climb else 3 - q % 4
			var m2: int = root + 36 + chord[step]
			var k2 := "x%d" % m2
			if not cache.has(k2):
				cache[k2] = _tone(_freq(m2), six * 0.7, "saw", 0.18, 0.001, 1.6)
			_mix_into(bufs[2], cache[k2], at)
			if bar % 4 == 3 and q >= 8:
				_mix_into(bufs[2], snare, at)
	var out := []
	for i in 3:
		var b: PackedFloat32Array = bufs[i]
		var peak := 0.0
		for j in b.size():
			peak = maxf(peak, absf(b[j]))
		if peak > 0.0:
			var k3: float = LAYER_GAIN[i] / peak
			for j in b.size():
				b[j] *= k3
		out.append(_to_wav(b, true))
	return out


## Loads the stems for the song now playing, rendering them first if needed.
func _start_layers(name: String) -> void:
	for p in _layer_players:
		p.stop()
	_layer_key = ""
	if not layered(name):
		return
	var g = get_node_or_null("/root/Game")
	var who: String = g.character if g else ""
	var key := name + "|" + who
	if _layer_streams.has(key):
		_play_layers(key)
	elif OS.has_feature("threads"):
		if not _layer_tasks.has(key):
			_layer_tasks[key] = WorkerThreadPool.add_task(func():
				var st := _render_layers(name, who)
				_done_lock.lock()
				_layer_done[key] = st
				_done_lock.unlock())
	elif not _prewarm.has(key):
		_prewarm.push_front(key)   # rendered next frame, so the song itself starts on time


func _play_layers(key: String) -> void:
	if not music.playing or not key.begins_with(music_name + "|"):
		return
	_layer_key = key
	var at := music.get_playback_position()
	for i in 3:
		var p := _layer_players[i]
		p.stream = _layer_streams[key][i]
		p.pitch_scale = music.pitch_scale
		p.volume_db = linear_to_db(maxf(_layer_vol[i], 0.0001)) + music.volume_db
		p.play(at)


## Fades each stem toward its target and keeps it at the song's pitch.
func _mix_layers(delta: float) -> void:
	var g = get_node_or_null("/root/Game")
	var target := [0.0, 0.0, 0.0]
	var live: bool = g != null and _layer_key != "" and not tempo_lock and g.main != null and g.main.screen_name in ["hub", "club", "opening"]
	if live:
		target = layer_mix(g.attendance, g.sdc, music_name in ["boss", "admin"])
		urge(maxf(target[0], target[1]) * 0.35)   # a little faster as danger builds
	for i in 3:
		_layer_vol[i] = move_toward(_layer_vol[i], target[i], delta * 0.8)   # about a 1.2 s crossfade
		var p := _layer_players[i]
		p.stream_paused = music.stream_paused   # the pause menu pauses the song
		p.volume_db = linear_to_db(maxf(_layer_vol[i], 0.0001)) + music.volume_db
		p.pitch_scale = music.pitch_scale


func play_music(name: String) -> void:
	_want = ""
	if name == music_name and music.playing:
		return
	if song_def(name).is_empty():
		stop_music()
		return
	var track: String = Px.pack.get("music", {}).get(name, "")
	if track != "":   # a recorded track from the art pack replaces the composed song
		if not _songs.has(name):
			var st: AudioStream = load("res://art/" + track)
			if "loop" in st:
				st.loop = true
			_songs[name] = st
		music_name = name
		music.stream = _songs[name]
		music.pitch_scale = 1.0
		music.play()
		_start_layers("")
		return
	if not _songs.has(name):
		_songs[name] = _render_song(name)
	music_name = name
	music_bpm = float(song_def(name).bpm)
	music.stream = _songs[name]
	_loop_len = 60.0 / music_bpm * 4.0 * 8.0
	_loops = 0
	_last_pos = 0.0
	music.pitch_scale = 1.0 + 0.14 * _urge
	music.play()
	_start_layers(name)


func stop_music() -> void:
	_want = ""
	music.stop()
	music_name = ""
	_start_layers("")


var _want := ""           # song to start when its background render is done
var _tasks := {}          # song name -> WorkerThreadPool task id
var _done := {}           # song name -> rendered stream, filled by worker threads
var _done_lock := Mutex.new()


## Like play_music, but renders a new song on a worker thread first, so
## browsing the roster never stalls a frame. The old song plays meanwhile.
func play_music_soon(name: String) -> void:
	if _songs.has(name) or not OS.has_feature("threads") or Px.pack.get("music", {}).has(name):
		play_music(name)
		return
	_want = name
	if not _tasks.has(name):
		_tasks[name] = WorkerThreadPool.add_task(func():
			var w := _render_song(name)
			_done_lock.lock()
			_done[name] = w
			_done_lock.unlock())


## Music to render ahead, one item per frame, while the loading screen is up,
## so screen changes and the music itself never stall: song names, and
## "song|character" keys for a song's stems.
var _prewarm: Array = []


func prewarm() -> void:
	for s in SONGS:
		if not _songs.has(s) and not _prewarm.has(s):
			_prewarm.append(s)


## Queues the stems of every layered song for one character.
func prewarm_layers(who: String) -> void:
	for s in LAYERED:
		var key: String = s + "|" + who
		if not _layer_streams.has(key) and not _layer_tasks.has(key) and not _prewarm.has(key):
			_prewarm.append(key)


func prewarm_left() -> int:
	return _prewarm.size()


## Urgency this frame, 0 to 1: low attendance, a timer running out, a guard
## giving chase. The music speeds up (and climbs in pitch) with it.
var _urge := 0.0
var _urge_now := 0.0
var tempo_lock := false   # rhythm games read the beat clock; keep their tempo steady


func urge(level: float) -> void:
	_urge_now = maxf(_urge_now, clampf(level, 0.0, 1.0))


func _process(_d: float) -> void:
	_mix_layers(_d)
	_urge = move_toward(_urge, 0.0 if tempo_lock else _urge_now, _d * 1.5)
	_urge_now = 0.0
	if music.playing:
		# Gathik's SLOWMO drags the music down with the enemies.
		music.pitch_scale = (1.0 + 0.14 * _urge) * (1.0 - 0.3 * Fx.foe_amount())
	for k in _layer_tasks.keys():
		if WorkerThreadPool.is_task_completed(_layer_tasks[k]):
			WorkerThreadPool.wait_for_task_completion(_layer_tasks[k])
			_layer_tasks.erase(k)
			_done_lock.lock()
			_layer_streams[k] = _layer_done[k]
			_layer_done.erase(k)
			_done_lock.unlock()
			_play_layers(k)
	for n in _tasks.keys():
		if WorkerThreadPool.is_task_completed(_tasks[n]):
			WorkerThreadPool.wait_for_task_completion(_tasks[n])
			_tasks.erase(n)
			_done_lock.lock()
			_songs[n] = _done[n]
			_done.erase(n)
			_done_lock.unlock()
			if n == _want:
				play_music(n)
	if not _prewarm.is_empty():
		var s: String = _prewarm.pop_front()
		if "|" in s:
			if not _layer_streams.has(s):
				_layer_streams[s] = _render_layers(s.get_slice("|", 0), s.get_slice("|", 1))
			_play_layers(s)   # does nothing unless that song is the one playing
		elif not _songs.has(s):
			_songs[s] = _render_song(s)
	if music.playing:
		var p := music.get_playback_position()
		if p + 0.5 < _last_pos:
			_loops += 1
		_last_pos = p


## Song time in seconds, read from the audio clock (Godot's audio sync method),
## counting loops, minus output latency and the player's rhythm offset.
func song_time() -> float:
	if not music.playing:
		return 0.0
	var t := music.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
	var g = get_node_or_null("/root/Game")
	if g:
		t -= float(g.opts.rhythm_offset) / 1000.0
	return (_loops * _loop_len + t) / music.pitch_scale * music.pitch_scale


func beat_len() -> float:
	return 60.0 / music_bpm


## Lets go of recorded art-pack tracks at shutdown. shortcut: Godot may still report the
## last playing track "still in use at exit" (the audio thread frees it late); harmless.
func _exit_tree() -> void:
	music.stop()
	music.stream = null
	_songs.clear()
