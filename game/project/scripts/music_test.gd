## Songs, stations and what instruments play: `-- --selftest music [--save <folder>]` (writes the songs as WAV files).
static func run(ok: Callable) -> void:
	var d := Tunes.d()
	var on := []
	for st in d.stations: on.append_array(st.tunes)
	on.sort()
	var ids := Tunes.ids()
	ids.sort()
	ok.call("every song is on one station", on == ids, str(ids.size()))
	var bad := []
	for id in d.tunes:
		var t: Dictionary = d.tunes[id]
		for q in t.a + t.b: if q.length() != 8 or q[0] == "-": bad.append(id + " " + q)
		if t.chords.size() != 8 or t.chords_b.size() != 8 or t.a.size() != 4 or t.b.size() != 4 or not Tune.LOUD.has(t.lead) or not Tune.LONG.has(t.back) or not Tune.LONG.has(t.bass): bad.append(id)
	ok.call("every song is written as it should be", bad.is_empty(), str(bad))
	var a := Tunes.on_air(0, 1000.0)
	ok.call("a station plays on by the clock", Tunes.on_air(0, 1001.0)[1] - a[1] - 1.0 < 0.01 or Tunes.on_air(0, 1001.0)[0] != a[0], str(a))
	# whatever people play together, it fits
	var off := []
	for id in ids + ["campfire"]:
		var t := Tunes.tune(id)
		for tick in Tunes.TICKS: for lv in Tunes.LEVELS:
			for q in Tunes.plays("guitar", id, tick, lv, 0) + Tunes.plays("flute", id, tick, lv, 0):
				if posmod(int(q[0]) - int(t.key), 12) not in Tunes.STEPS or q[0] < -26 or q[0] > 34: off.append([id, tick, lv, q[0]])
	ok.call("instruments only play notes of the song", off.is_empty(), str(off.slice(0, 5)))
	ok.call("the drum has something for every height", range(Tunes.LEVELS).all(func(l): return range(8).any(func(i): return not Tunes.plays("hand_drum", "campfire", i, l, 0).is_empty())))
	var to: String = preload("res://scripts/main.gd").arg("--save")
	var slow := 0.0
	var quiet := []
	for id in ids if to else ["ember_road", "zero_gravity"]:
		var t0 := Time.get_ticks_msec()
		var b := Tune.mix(id)
		slow = maxf(slow, (Time.get_ticks_msec() - t0) / 1000.0)
		var sum := 0.0
		for i in range(0, b.size() / 2, 7): sum += pow(b.decode_s16(i * 2) / 32768.0, 2)
		var rms := sqrt(sum / (b.size() / 14))
		print("      %s: %.0f s of music, loudness %.3f, made in %.1f s" % [id, b.size() / 2.0 / Tune.RATE, rms, (Time.get_ticks_msec() - t0) / 1000.0])
		if rms < 0.05 or rms > 0.35: quiet.append(id)
		if to: Tune._wav(b).save_to_wav(to.path_join(id + ".wav"))
	ok.call("songs are as loud as each other", quiet.is_empty(), str(quiet))
	ok.call("a song is made quickly", slow < 8.0, "%.1f s" % slow)
