class_name Tune
extends RefCounted
## Turns the songs of data/music.json into sound. Each voice is one note, made once; a song is mixed out of them in another
## thread (about a second) and kept while it is one of the last few. Instruments of players use the same voices.

const RATE := 22050
const KEEP := 4 ## songs in memory, about 2 MB each
const MID := 261.63
const LONG := {"pluck": 1.7, "strum": 1.5, "flute": 1.3, "keys": 1.8, "bell": 2.2, "pad": 4.2, "synth": 0.9, "stab": 0.5, "round": 1.3, "deep": 1.5}
const LOUD := {"pluck": 0.34, "flute": 0.24, "keys": 0.27, "bell": 0.24, "synth": 0.17}

static var _notes := {} ## voice -> PackedFloat32Array around the middle C, drums at their own pitch
static var _lock := Mutex.new()
static var _songs := {} ## song -> AudioStreamWAV, the newest last
static var _task := -1
static var _busy := ""
static var _out := PackedByteArray()
static var _live := {} ## voice -> AudioStreamWAV

## The song as something to play, or null: it is being made, ask again.
static func get_song(id: String) -> AudioStreamWAV:
	if _songs.has(id):
		var had: AudioStreamWAV = _songs[id]
		_songs.erase(id)
		_songs[id] = had
		return had
	if _task < 0:
		_busy = id
		_task = WorkerThreadPool.add_task(func(): _out = mix(id), false, "song")
	elif WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var w := _wav(_out)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = _out.size() / 2
		_songs[_busy] = w
		_out = PackedByteArray()
		while _songs.size() > KEEP: _songs.erase(_songs.keys()[0])
	return _songs.get(id)

## One note of an instrument, to be played with a pitch_scale.
static func voice(name: String) -> AudioStreamWAV:
	if not _live.has(name):
		var n := note(name)
		var b := PackedByteArray()
		b.resize(n.size() * 2)
		for i in n.size(): b.encode_s16(i * 2, int(clampf(n[i], -1, 1) * 30000))
		_live[name] = _wav(b)
	return _live[name]

static func clear() -> void:
	if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	_songs.clear()
	_live.clear()

static func _wav(b: PackedByteArray) -> AudioStreamWAV:
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.data = b
	return w

# ------------------------------------------------------------------ voices
static func note(name: String) -> PackedFloat32Array:
	_lock.lock()
	if not _notes.has(name): _notes[name] = _drum(name) if name.length() == 1 else _tone(name)
	var n: PackedFloat32Array = _notes[name]
	_lock.unlock()
	return n

static func _tone(name: String) -> PackedFloat32Array:
	var sec: float = LONG[name]
	var out := PackedFloat32Array()
	out.resize(int(sec * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var breath := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var p := t * TAU * MID
		var x := 0.0
		match name:
			"pluck", "strum": # a string: high tones fade first
				x = (sin(p) * exp(-t * 2.4) + 0.55 * sin(p * 2.001) * exp(-t * 3.6) + 0.32 * sin(p * 3.003) * exp(-t * 5.5) + 0.2 * sin(p * 4.007) * exp(-t * 8.0) + 0.12 * sin(p * 5.012) * exp(-t * 12.0)) * minf(1.0, t * 420.0) * 0.62
				if name == "strum": x *= exp(-t * 1.6)
			"flute":
				breath = lerpf(breath, rng.randf_range(-1, 1), 0.3)
				var v := p + 0.05 * minf(1.0, t * 2.0) * sin(t * TAU * 5.2) * MID / 40.0
				x = (sin(v) + 0.22 * sin(v * 2.0) + 0.07 * sin(v * 3.0) + breath * 0.1) * minf(1.0, t * 22.0) * 0.6
			"keys": # an electric piano
				x = (sin(p + 0.9 * exp(-t * 5.0) * sin(p * 2.0)) + 0.18 * sin(p * 7.0) * exp(-t * 22.0)) * exp(-t * 2.2) * minf(1.0, t * 300.0) * 0.66
			"bell":
				x = (sin(p * 2.0) + 0.5 * sin(p * 5.4) * exp(-t * 6.0) + 0.3 * sin(p * 4.0) * exp(-t * 3.0)) * exp(-t * 2.6) * minf(1.0, t * 500.0) * 0.5
			"pad": # three strings that are not quite in tune, coming slowly
				x = (sin(p) + 0.7 * sin(p * 1.004) + 0.7 * sin(p * 0.9965) + 0.25 * sin(p * 2.003)) * 0.3 * smoothstep(0.0, 0.7, t)
			"synth", "stab": for h in 5: x += sin(p * (h + 1) * 1.0015) / (h + 1) * exp(-t * h * (4.0 if name == "synth" else 11.0))
			"round": x = (sin(p) + 0.28 * sin(p * 2.0) * exp(-t * 6.0)) * exp(-t * 2.2) * minf(1.0, t * 130.0) * 0.8
			"deep": x = (sin(p) + 0.35 * sin(p * 2.0) + 0.16 * sin(p * 3.0) * exp(-t * 5.0)) * exp(-t * 1.5) * minf(1.0, t * 160.0) * 0.7
		if name == "synth": x *= exp(-t * 2.2) * minf(1.0, t * 220.0) * 0.6
		elif name == "stab": x *= exp(-t * 7.0) * minf(1.0, t * 300.0) * 0.6
		out[i] = x * minf(1.0, (sec - t) * (3.0 if name == "pad" else 14.0))
	return out

## k low, s slap or snare, t tap, h hat, b a brush
static func _drum(name: String) -> PackedFloat32Array:
	var sec: float = {"k": 0.34, "s": 0.2, "t": 0.12, "h": 0.07, "b": 0.16}[name]
	var out := PackedFloat32Array()
	out.resize(int(sec * RATE))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var soft := 0.0
	for i in out.size():
		var t := float(i) / RATE
		var r := rng.randf_range(-1, 1)
		soft = lerpf(soft, r, 0.35)
		var x := 0.0
		match name:
			"k": x = sin(TAU * 62.0 * t + 5.0 * (1.0 - exp(-t * 32.0))) * exp(-t * 11.0) + r * exp(-t * 160.0) * 0.2
			"s": x = sin(TAU * 215.0 * t) * exp(-t * 26.0) * 0.55 + soft * exp(-t * 24.0) * 0.8
			"t": x = sin(TAU * 390.0 * t) * exp(-t * 42.0) * 0.6 + soft * exp(-t * 70.0) * 0.35
			"h": x = (r - soft) * exp(-t * 75.0) * 0.5
			"b": x = soft * sin(minf(t / 0.16, 1.0) * PI) * 0.4
		out[i] = x * minf(1.0, (sec - t) * 60.0)
	return out

# ------------------------------------------------------------------ mixing
const DRUMS := { ## sixteen half beats
	"brush": {"k": "x.......x..x....", "b": "..x...x...x...x.", "h": "x.x.x.x.x.x.x.xx"},
	"dance": {"k": "x.x.x.x.x.x.x.x.", "s": "..x...x...x...x.", "h": ".x.x.x.x.x.x.xxx"},
	"tribal": {"k": "x..x....x.......", "t": "....x.xx..x.x.x."}}
const HITS := {"k": 0.5, "s": 0.3, "h": 0.16, "b": 0.3, "t": 0.26}

static func mix(id: String) -> PackedByteArray:
	var t := Tunes.tune(id)
	var tick := Tunes.tick_time(id)
	var n := int(Tunes.length(id) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var key := int(t.key) - (12 if int(t.key) > 6 else 0)
	for bar in Tunes.BARS:
		var second: bool = bar >= 8
		var r := Tunes.root(t, bar)
		var from := bar * 8
		# the melody: four bars, the same again, then the other four
		var line: String = (t.b if second else t.a)[bar % 4]
		if bar % 8 == 7: line = "0---....".replace("0", "0" if r in [0, -7] else "2") # it comes to rest
		for i in 8:
			var ch := line[i]
			if ch == "." or ch == "-": continue
			var held := 1
			while i + held < 8 and line[i + held] == "-": held += 1
			_add(out, t.lead, key + Tunes.semi(r + int(ch)) + (0 if t.lead == "bell" else 12 if key < 0 else 0), (from + i) * tick, held * tick + 0.12, LOUD[t.lead] * (1.0 if i == 0 else 0.86))
		# chords
		var three := [r, r + 2, r + 4]
		match t.back:
			"strum": for q in [[0, 0.11], [3, 0.07], [4, 0.09], [6, 0.08]]: for i in 3: _add(out, "strum", key + Tunes.semi(three[i]), (from + q[0]) * tick + i * 0.016, 3 * tick, q[1])
			"keys": for q in [[0, 0.1], [3, 0.07], [6, 0.06]]: for i in 3: _add(out, "keys", key + Tunes.semi(three[i]), (from + q[0]) * tick, 2.4 * tick, q[1])
			"pad": for s in three: _add(out, "pad", key + Tunes.semi(s), from * tick, minf(8 * tick + 0.3, 4.2), 0.1)
			"stab": for q in [1, 3, 6]: for s in three: _add(out, "stab", key + Tunes.semi(s), (from + q) * tick, 0.4, 0.1)
		# bass, two octaves down
		var low := key + Tunes.semi(r) - (24 if key + Tunes.semi(r) > -4 else 12)
		if t.drums == "dance": for i in 4: _add(out, t.bass, low + (12 if i % 2 else 0), (from + i * 2 + 1) * tick, tick * 0.95, 0.27)
		else: for q in [[0, 0, 3.5], [4, 7, 2.0], [6, 0, 1.8]] if t.drums != "" else [[0, 0, 7.0]]: _add(out, t.bass, low + q[1], (from + q[0]) * tick, q[2] * tick, 0.3)
		if t.drums != "" and bar > 0:
			for k in DRUMS[t.drums]:
				var hits: String = DRUMS[t.drums][k]
				for i in 8: if hits[(bar % 2) * 8 + i] == "x" and not (k == "k" and bar == 8): _add(out, k, 0, (from + i) * tick, 9.0, HITS[k] * (0.8 if t.drums == "brush" else 1.0))
	# a little of the room it is played in, then as loud as all others
	var far := int(tick * 1.5 * RATE)
	for i in n: out[i] += out[i - far] * 0.2
	var top := 0.001
	for x in out: top = maxf(top, absf(x))
	var k := 27000.0 / top
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n: b.encode_s16(i * 2, int(out[i] * k))
	return b

## Puts a note into the mix. What goes past the end comes in at the beginning, so a song has no seam.
static func _add(out: PackedFloat32Array, name: String, semis: int, at: float, long: float, loud: float) -> void:
	var s := note(name)
	var step := pow(2.0, semis / 12.0)
	var n := mini(int(long * RATE), int((s.size() - 2) / step))
	var from := int(at * RATE)
	var size := out.size()
	var off := maxi(1, int(0.03 * RATE))
	var pos := 0.0
	for i in n:
		var j := int(pos)
		var x := s[j] + (s[j + 1] - s[j]) * (pos - j)
		if n - i < off: x *= float(n - i) / off
		out[(from + i) % size] += x * loud
		pos += step
