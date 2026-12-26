class_name Sfx
extends Node
## Small synthesised sounds, so the prototype has feedback without any audio files.

var lib := {}
var pool: Array[AudioStreamPlayer] = []
var engine: AudioStreamPlayer
var wind: AudioStreamPlayer
var rain: AudioStreamPlayer
var hearth: AudioStreamPlayer ## a fire that crackles
static var _muffle: AudioEffectLowPassFilter
var n := 0

func _ready() -> void:
	for i in 12:
		var a := AudioStreamPlayer.new()
		add_child(a)
		pool.append(a)
	lib.stone = make(0.11, func(t, r): return r * exp(-t * 42.0) * 0.7 + sin(t * 1400.0) * exp(-t * 70.0) * 0.3)
	lib.soft = make(0.13, func(t, r): return r * exp(-t * 30.0) * 0.5, 0.25)
	lib.wood = make(0.12, func(t, r): return sin(t * 1100.0 * (1.0 - t)) * exp(-t * 38.0) * 0.6 + r * exp(-t * 60.0) * 0.3)
	lib.glass = make(0.3, func(t, r): return (sin(t * 14000.0) + sin(t * 19300.0) + r) * exp(-t * 16.0) * 0.25)
	lib.place = make(0.09, func(t, r): return sin(t * 900.0) * exp(-t * 45.0) * 0.7 + r * exp(-t * 90.0) * 0.4)
	lib.pop = make(0.09, func(t, _r): return sin(t * (2600.0 + t * 26000.0)) * exp(-t * 32.0) * 0.35)
	lib.click = make(0.04, func(t, _r): return sin(t * 5200.0) * exp(-t * 90.0) * 0.4)
	lib.splash = make(0.6, func(t, r): return r * exp(-t * 7.0) * 0.6, 0.35)
	lib.hurt = make(0.22, func(t, r): return sin(t * 900.0 * exp(-t * 5.0)) * exp(-t * 12.0) * 0.7 + r * exp(-t * 30.0) * 0.2)
	lib.swish = make(0.16, func(t, r): return r * sin(minf(t / 0.16, 1.0) * PI) * 0.55, 0.45)
	lib.eat = make(0.3, func(t, r): return r * absf(sin(t * 42.0)) * exp(-t * 6.0) * 0.45, 0.4)
	lib.gulp = make(0.2, func(t, _r): return sin(t * (1500.0 - t * 4200.0)) * sin(minf(t / 0.2, 1.0) * PI) * 0.4)
	lib.chime = make(1.6, func(t, _r): return (sin(t * 3290.0) * exp(-t * 3.0) + sin(t * 4930.0) * exp(-maxf(0, t - 0.12) * 3.2) * float(t > 0.12) + sin(t * 6580.0) * exp(-maxf(0, t - 0.24) * 3.0) * float(t > 0.24)) * 0.2)
	lib.boom = make(2.2, func(t, r): return (r * exp(-t * 2.4) + sin(t * 260.0 * exp(-t)) * exp(-t * 2.0)) * 0.8, 0.12)
	# fighting
	lib.thud = make(0.18, func(t, r): return (sin(t * 520.0 * exp(-t * 9.0)) * 0.9 + r * exp(-t * 60.0) * 0.6) * exp(-t * 19.0) * 0.9, 0.5)
	lib.clang = make(0.4, func(t, r): return ((sin(t * 5200.0) + sin(t * 7930.0) * 0.7 + sin(t * 3310.0) * 0.5) * 0.3 + r * exp(-t * 80.0)) * exp(-t * 14.0) * 0.6)
	lib.ting = make(0.9, func(t, _r): return (sin(t * 9900.0) + sin(t * 14900.0) * 0.6 + sin(t * 6600.0) * 0.4) * exp(-t * 6.0) * 0.28)
	lib.zap = make(0.2, func(t, r): return (signf(sin(t * (9500.0 * exp(-t * 14.0) + 900.0))) * 0.35 + r * 0.12) * exp(-t * 17.0), 0.6)
	lib.beam = make(0.45, func(t, r): return (sin(t * (13000.0 * exp(-t * 9.0) + 700.0)) * 0.55 + r * exp(-t * 26.0) * 0.4) * exp(-t * 8.0), 0.7)
	lib.thump = make(0.5, func(t, r): return (sin(t * 420.0 * exp(-t * 4.0)) * 0.9 + r * exp(-t * 20.0) * 0.5) * exp(-t * 7.0), 0.25)
	lib.twang = make(0.35, func(t, r): return (sin(t * 1180.0 + sin(t * 190.0) * 1.4) * 0.5 + r * exp(-t * 70.0) * 0.6) * exp(-t * 13.0), 0.6)
	lib.creak = make(0.7, func(t, r): return r * absf(sin(t * (150.0 + t * 90.0))) * sin(minf(t / 0.7, 1.0) * PI) * 0.3, 0.3)
	# furniture
	lib.squeak = make(0.22, func(t, _r): return sin(t * 7200.0 + sin(t * 26.0) * 34.0) * sin(minf(t / 0.22, 1.0) * PI) * 0.16)
	lib.bubble = make(0.5, func(t, r): return (sin(t * (900.0 + sin(t * 61.0) * 260.0 + t * 700.0)) * absf(sin(t * 38.0)) * 0.24 + r * 0.16) * sin(minf(t / 0.5, 1.0) * PI), 0.2)
	lib.page = make(0.2, func(t, r): return r * sin(minf(t / 0.2, 1.0) * PI) * (0.5 + 0.5 * absf(sin(t * 90.0))) * 0.34, 0.75)
	# the arena
	lib.cheer = make(2.4, func(t, r): return r * (0.55 + 0.25 * sin(t * 31.0) * sin(t * 7.3)) * sin(minf(t / 2.4, 1.0) * PI) * (0.8 + 0.2 * sin(t * 900.0)), 0.22)
	lib.gong = make(2.6, func(t, r): return (sin(t * 610.0) * 0.5 + sin(t * 1013.0) * 0.32 * exp(-t * 1.2) + sin(t * 1687.0) * 0.2 * exp(-t * 2.5) + r * exp(-t * 50.0) * 0.4) * exp(-t * 1.7) * 0.8)
	engine = loop(make(1.0, func(t, r): return sin(t * TAU * 55.0) * 0.35 + sin(t * TAU * 110.0) * 0.2 + sin(t * TAU * 83.0) * 0.12 + r * 0.12, 0.3))
	wind = loop(make(2.0, func(t, r): return r * (0.5 + 0.2 * sin(t * TAU * 0.5)), 0.05))
	rain = loop(make(1.3, func(_t, r): return r * 0.6, 0.55))
	hearth = loop(make(3.0, _crackle, 0.6))
	if AudioServer.get_bus_index("Outside") < 0: # what is heard through walls: rain and thunder
		var i := AudioServer.bus_count
		AudioServer.add_bus(i)
		AudioServer.set_bus_name(i, "Outside")
		_muffle = AudioEffectLowPassFilter.new()
		_muffle.cutoff_hz = 20000.0
		AudioServer.add_bus_effect(i, _muffle)
	rain.bus = "Outside"

## Dry pops of different size, about four a second, over a soft low rush.
static func _crackle(t: float, r: float) -> float:
	var out := r * 0.05
	for k in 2:
		var n: float = t * (11.0 if k == 0 else 7.0)
		var h: float = fposmod(sin(floorf(n) * 127.1 + k * 311.7) * 43758.5453, 1.0)
		if h > 0.72: out += r * exp(-fposmod(n, 1.0) * lerpf(16.0, 5.0, h)) * (h - 0.6) * 2.2
	return out

## Everything that is music goes over a way of its own, so it has a volume of its own.
static func music() -> StringName:
	if AudioServer.get_bus_index("Music") < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
	return &"Music"
static func music_volume(k: float) -> void: AudioServer.set_bus_volume_db(AudioServer.get_bus_index(music()), linear_to_db(maxf(0.0001, k)))

## inside: 1 indoors. Rain and thunder lose their hiss and stay a soft drumming on the roof.
func muffle(inside: float) -> void:
	if _muffle: _muffle.cutoff_hz = 20000.0 * pow(0.045, inside)

func make(sec: float, f: Callable, smooth := 1.0) -> AudioStreamWAV:
	var rate := 22050
	var b := PackedByteArray()
	b.resize(int(sec * rate) * 2)
	var last := 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in b.size() / 2:
		last = lerpf(last, rng.randf_range(-1, 1), smooth)
		b.encode_s16(i * 2, int(clampf(f.call(float(i) / rate, last / maxf(0.35, sqrt(smooth))), -1, 1) * 30000))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = b
	return w
func loop(w: AudioStreamWAV) -> AudioStreamPlayer:
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = w.data.size() / 2
	var a := AudioStreamPlayer.new()
	a.stream = w
	a.volume_db = -80
	add_child(a)
	a.play()
	return a

func play(k: String, vol := 0.0, pitch := 1.0, bus := &"Master") -> void:
	if not lib.has(k): return
	n = (n + 1) % pool.size()
	pool[n].stream = lib[k]
	pool[n].bus = bus
	pool[n].volume_db = vol
	pool[n].pitch_scale = pitch * randf_range(0.93, 1.07)
	pool[n].play()

static func block_sound(b: Dictionary) -> String:
	match b.get("pattern", ""):
		"grass", "noise", "sand", "snow", "leaves", "wool", "plant": return "soft"
		"log", "planks", "table", "crate": return "wood"
		"glass", "ice", "crystal", "lamp": return "glass"
	return "stone"
