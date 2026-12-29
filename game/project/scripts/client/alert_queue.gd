class_name AlertQueue
extends RefCounted
## Which alert is on the screen: one at a time, the others wait their turn. part_news.gd draws it.
##   Order: danger ("first"), questions that hurry, requests that can wait ("keep"), then news without answers.
##   Whatever is on the screen stays until it is answered or its time is over. Only danger takes its place, and then it
##   comes back. Nothing can be answered in the first moment, so a key meant for the last card never hits the next one.
##   The clock of a card starts when it is seen. A request nobody answered is put aside and can be opened again.

const GRACE := 0.45 ## seconds before a card takes an answer
const WAIT := 90.0 ## so long a question waits to be seen, see part_news.gd of the server
const STALE := 60.0 ## and so long news do

var on := {} ## the card on the screen, with "since" and "end"
var waiting: Array = []
var aside: Array = [] ## requests that were seen and not answered

static func asks(d: Dictionary) -> bool: return not d.get("answers", []).is_empty()
## Worth seeing in the middle of a group game: danger, and what another player asks and waits for.
static func urgent(d: Dictionary) -> bool: return d.get("urgent", false) or (d.get("first", false) and not asks(d)) or (asks(d) and d.has("keep") and not d.has("then"))
static func rank(d: Dictionary) -> int: return 0 if d.get("first", false) else (3 if not asks(d) else (2 if d.has("keep") else 1))

func reset() -> void:
	on = {}
	waiting.clear()
	aside.clear()

func add(d: Dictionary, now: float) -> void:
	d.came = now
	d.gone = now + float(d.get("keep", WAIT if asks(d) else d.get("stale", STALE)))
	if on.get("id", "") == d.id and asks(on) == asks(d): # the same again, with other words
		_put(d, now)
		return
	drop(d.id)
	if d.get("first", false) and not on.is_empty() and not on.get("first", false):
		on.left = maxf(6.0, on.end - now)
		waiting.push_front(on)
		on = {}
	waiting.append(d)

func drop(id: String) -> void:
	for l in [waiting, aside]: for d in l.duplicate(): if d.id == id: l.erase(d)
	if on.get("id", "") == id: on = {}

func _put(d: Dictionary, now: float) -> void:
	on = d
	d.since = now
	d.time = float(d.get("left", d.get("seconds", 7.0)))
	d.end = now + d.time
	d.erase("left")

## Every frame. may: can this card be shown now? True: another one has just come on the screen.
func step(now: float, may: Callable) -> bool:
	if not on.is_empty() and now >= on.end:
		if on.has("keep") and asks(on) and now < on.gone: aside.append(on)
		on = {}
	if on.has("keep") and not may.call(on): # a menu was opened over it: later, with the time it had left
		on.left = maxf(6.0, on.end - now)
		waiting.push_front(on)
		on = {}
	waiting = waiting.filter(func(d): return now < d.gone)
	aside = aside.filter(func(d): return now < d.gone)
	if not on.is_empty(): return false
	var best := {}
	for d in waiting: if may.call(d) and (best.is_empty() or rank(d) < rank(best) or rank(d) == rank(best) and d.came < best.came): best = d
	if best.is_empty(): return false
	waiting.erase(best)
	_put(best, now)
	return true

## The player chose answer n. {}: nothing to answer now.
func answer(n: int, now: float) -> Dictionary:
	if on.is_empty() or n >= on.get("answers", []).size() or now - on.since < GRACE: return {}
	var d := on
	on = {}
	return d

## Opens the oldest request that was put aside. True: there is one.
func again(now: float) -> bool:
	if not on.is_empty() or aside.is_empty(): return false
	_put(aside.pop_front(), now)
	return true

## How many more questions there are behind the card.
func more() -> int: return waiting.filter(asks).size() + aside.size()
