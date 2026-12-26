class_name AlienMusic
extends AudioStreamPlayer
## The Low Orbit play on the promenade: a small tune of eight bars at 100 beats a minute, the speed of the dance moves.
## Made in another thread the first time somebody comes close, like all sounds of this game without any audio file.

const BEAT := 0.6
const RATE := 22050
const HEAR := 46.0 ## blocks
func _ready() -> void: bus = Sfx.music()

const LEAD := [0, -1, 7, 9, -1, 7, 4, -1, 2, -1, 4, 7, -1, 4, 2, -1, 0, -1, 7, 9, 12, -1, 9, 7, 4, 7, -1, 4, 2, -1, 0, -1] ## half beats, in steps above C
const BASS := [0, 0, -3, -3, -7, -7, -5, -5] ## one for each two beats
var _task := -1
var _made := PackedByteArray()

func near(blocks: float) -> void:
	if blocks > HEAR:
		if playing: stop()
		return
	if stream == null:
		if _task < 0: _task = WorkerThreadPool.add_task(_make)
		if not WorkerThreadPool.is_task_completed(_task): return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = RATE
		w.data = _made
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = _made.size() / 2
		stream = w
		_made = PackedByteArray()
	var k := 1.0 - blocks / HEAR
	volume_db = linear_to_db(maxf(0.0001, k * k * 0.34))
	if not playing: play()

func _exit_tree() -> void: if _task >= 0: WorkerThreadPool.wait_for_task_completion(_task)

func _make() -> void:
	var n := int(BEAT * 16 * RATE)
	var mix := PackedFloat32Array()
	mix.resize(n)
	var note := func(at: float, step: int, long: float, loud: float, soft: bool) -> void:
		var hz := 261.6 * pow(2.0, step / 12.0)
		var from := int(at * RATE)
		for i in int(long * RATE):
			var t := float(i) / RATE
			var env := minf(1.0, t * 160.0) * exp(-t * (3.2 if soft else 5.5)) * minf(1.0, (long - t) * 30.0)
			var x := sin(t * TAU * hz) + (0.5 * sin(t * TAU * hz * 2.0) + 0.22 * sin(t * TAU * hz * 3.0) * exp(-t * 9.0) if not soft else 0.35 * sin(t * TAU * hz * 2.0))
			mix[(from + i) % n] += x * env * loud
	for i in 32: if LEAD[i] >= 0: note.call(i * BEAT * 0.5, LEAD[i], 0.75, 0.17, false)
	for i in 8:
		for j in 2: note.call((i * 2 + j * 1.5) * BEAT, BASS[i] - 12, 0.8, 0.26, true)
		for j in [0, 4, 7]: note.call((i * 2 + 1) * BEAT, BASS[i] + j, 0.4, 0.06, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 32: # a soft drum on the beat, a shaker in between
		var from := int(i * BEAT * 0.5 * RATE)
		for q in int(0.16 * RATE):
			var t := float(q) / RATE
			mix[(from + q) % n] += sin(TAU * 58.0 * t + 5.0 * (1.0 - exp(-t * 32.0))) * exp(-t * 20.0) * 0.4 if i % 2 == 0 else rng.randf_range(-1, 1) * exp(-t * 55.0) * 0.07
	_made.resize(n * 2)
	for i in n: _made.encode_s16(i * 2, int(clampf(mix[i], -1, 1) * 30000))
