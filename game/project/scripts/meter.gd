class_name Meter
## What each part of the game costs. Always on: one entry is two looks at the clock.
##   var t := Meter.now()
##   ...
##   Meter.add("part farm", t)
## Server: "/cost" for admins and in the server window, or `--cost 10` to print it every ten seconds.
## Game: `--cost 10`. Limits: LIMITS.md, checked by tools/test_speed.sh.

const WHOLE := "= the whole frame"
static var print_it := "--cost" in OS.get_cmdline_user_args()
static var window := 1000 * maxi(1, int(preload("res://scripts/main.gd").arg("--cost", "10"))) ## ms that are counted together
static var use := {} ## name -> [microseconds, calls, longest]
static var sent := {} ## kind of message -> [bytes, messages], only while `bytes` is on
static var bytes := print_it ## weighing messages costs time itself
static var last := {} ## the finished window: {"ms": length, "use": , "sent": }
static var since := 0

static func now() -> int: return Time.get_ticks_usec()

static func add(name: String, from: int) -> void:
	var n := Time.get_ticks_usec() - from
	var e = use.get(name)
	if e == null: use[name] = [n, 1, n]
	else:
		e[0] += n
		e[1] += 1
		if n > e[2]: e[2] = n

static func weigh(kind: String, data: Variant) -> void: if bytes: count(kind, var_to_bytes(data).size())
static func count(kind: String, n: int, to := 1) -> void: ## n: bytes of one message
	if not bytes: return
	n *= to
	if not sent.has(kind): sent[kind] = [0, 0]
	sent[kind][0] += n
	sent[kind][1] += to

## Once a frame. True when a window has just ended.
static func turn() -> bool:
	var t := Time.get_ticks_msec()
	if since == 0: since = t
	if t - since < window: return false
	last = {"ms": t - since, "use": use, "sent": sent, "paces": paces}
	paces = []
	use = {}
	sent = {}
	since = t
	return true

## name -> [milliseconds in each second, calls in each second, longest in ms], the most expensive first.
static func rows(w := last) -> Array:
	var out := []
	for k in w.get("use", {}): out.append([k, w.use[k][0] / float(w.ms), w.use[k][1] * 1000.0 / w.ms, w.use[k][2] / 1000.0])
	out.sort_custom(func(a, b): return a[1] > b[1])
	return out

## One line that tools can read.
static func line() -> String:
	var u := {}
	for r in rows(): u[r[0]] = [snappedf(r[1], 0.001), snappedf(r[2], 0.1), snappedf(r[3], 0.01)]
	var b := {}
	for k in last.sent: b[k] = roundi(last.sent[k][0] * 1000.0 / last.ms)
	return "COST " + JSON.stringify({"ms": last.ms, "fps": Engine.get_frames_per_second(), "use": u, "sent": b, "paces": last.paces})

static func text() -> String:
	if last.is_empty(): return "Ask again in %d seconds, it is still counting." % ceili((window - Time.get_ticks_msec() + since) / 1000.0)
	var o := "%-28s %9s %8s %9s" % ["ms in each second", "ms", "calls", "longest"]
	for r in rows(): if r[1] >= 0.005 or r[3] >= 1.0: o += "\n%-28s %9.2f %8.1f %9.2f" % r
	if not last.sent.is_empty():
		var k: Array = last.sent.keys()
		k.sort_custom(func(a, b): return last.sent[a][0] > last.sent[b][0])
		for i in mini(12, k.size()): o += "\nsent %-23s %9.1f KB in each second" % [k[i], last.sent[k[i]][0] * 1000.0 / last.ms / 1024.0]
	return o

## How fast this computer runs scripts: 1.0 is the cloud machine the limits were written on. Costs are divided by it, so a busy or slow machine doesn't fail a test.
static func pace(times := 5) -> float:
	var best := 1 << 40
	for k in times:
		var t := Time.get_ticks_usec()
		var d := {}
		var s := 0.0
		for i in 20000:
			d[i & 255] = s
			s += sin(float(i)) * d.get(i & 127, 0.0) * 0.001 + 1.0
		best = mini(best, Time.get_ticks_usec() - t)
	return best / REFERENCE
const REFERENCE := 4100.0
static var paces: Array = [] ## with --cost: once a second, because a computer that does other things too gets slower in between
