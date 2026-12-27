class_name Tunes
## Everything both sides know about music: stations, records, and which notes an instrument plays. data/music.json holds
## the songs; no sound file exists. client/tune.gd turns a song into sound, client/part_music.gd plays it.
##
## People who play together always fit: an instrument plays on the half beats of the song that is heard at that place (a radio,
## a record, or the quiet "campfire" when there is neither), and only notes of its chord or its scale. The player chooses how
## high by looking up and down (LEVELS) and when to play; the clock is the time of the world, which is the same for everybody.

const LEVELS := 8 ## how many heights an instrument has
const BARS := 16
const TICKS := BARS * 8 ## half beats of a song
const STEPS := [0, 2, 4, 5, 7, 9, 11]
const FIVE := [0, 1, 2, 4, 5] ## the steps that fit over every chord
const ARP := [0, 2, 3, 1, 4, 2, 3, 1]
const BEATS := ["k.......", "k...k...", "k...s...", "k..ks...", "k.t.s.t.", "k.tks.tt", "k.ktsktt", "ktkkstkt"] ## of the hand drum: low, slap, tap

static var _d := {}
static func d() -> Dictionary:
	if _d.is_empty(): _d = Data.read_json("music")
	return _d

static func stations() -> Array: return d().stations
static func tune(id: String) -> Dictionary: return d().tunes.get(id, d().campfire)
static func ids() -> Array: return d().tunes.keys()
static func record(item: String) -> String: ## the song on this record, or ""
	var id := item.trim_prefix("record_")
	return id if id != item and d().tunes.has(id) else ""
static func instrument(item: String) -> Dictionary: return d().instruments.get(item, {})

static func tick_time(id: String) -> float: return 30.0 / float(tune(id).bpm)
static func length(id: String) -> float: return TICKS * tick_time(id)

## What a station plays now: [song, seconds into it]. Every song comes twice, then the next.
static func on_air(station: int, time: float) -> Array:
	var l: Array = stations()[station].tunes
	var all := 0.0
	for id in l: all += length(id) * 2
	var t := fposmod(time, all)
	for id in l:
		if t < length(id) * 2: return [id, fposmod(t, length(id))]
		t -= length(id) * 2
	return [l[0], 0.0]

## A step of the scale, 0 is the root in the middle octave, in half tones.
static func semi(step: int) -> int: return STEPS[posmod(step, 7)] + 12 * floori(step / 7.0)
## The root of the chord in this bar, kept close to the middle.
static func root(t: Dictionary, bar: int) -> int:
	var r := int((t.chords if posmod(bar, BARS) < 8 else t.chords_b)[posmod(bar, 8)])
	return r - 7 if r > 3 else r

## What an instrument plays in this half beat: [[half tones from the middle C, how loud, seconds later]], or for the drum
## [["k", how loud, 0]]. since: half beats since the player began or changed the height.
static func plays(what: String, id: String, tick: int, level: int, since: int) -> Array:
	var t := tune(id)
	var key := int(t.key) - (12 if int(t.key) > 6 else 0)
	var r := root(t, posmod(tick, TICKS) / 8)
	level = clampi(level, 0, LEVELS - 1)
	match what:
		"guitar":
			var at := posmod(tick, 8)
			var tone := func(i: int) -> int: return key + semi(r + [0, 2, 4][posmod(i, 3)] + 7 * (i / 3)) - 12
			if at == 0: return range(3).map(func(i): return [tone.call(mini(level, 7) + i), 0.75, i * 0.018])
			return [[tone.call(mini(level + ARP[at], 9)), 0.6 if at % 2 else 0.7, 0.0]]
		"flute":
			if since % 4 != 0: return []
			return [[key + semi(FIVE[level % 5] + 7 * (level / 5)) + (0 if key > 0 else 12), 1.0, 0.0]]
		"hand_drum":
			var c: String = BEATS[level][posmod(tick, 8)]
			return [] if c == "." else [[c, 1.0 if posmod(tick, 8) == 0 else 0.75, 0.0]]
	return []
