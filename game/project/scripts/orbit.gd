class_name Orbit
extends RefCounted
## The rules of Orbit, a card game about four worlds. Nothing here knows about players or screens, so the server, the
## players it runs and the tests all use the same rules. A card is a number: world * 16 + kind.

enum {ECLIPSE = 10, RETROGRADE = 11, GRAVITY = 12, METEOR = 13, WORMHOLE = 14, COLLAPSE = 15}
const NAMES := {ECLIPSE: "Eclipse", RETROGRADE: "Retrograde", GRAVITY: "Gravity", METEOR: "Meteor", WORMHOLE: "Wormhole", COLLAPSE: "Collapse"}
const DOES := {ECLIPSE: "The next one is skipped.", RETROGRADE: "The other way round from here.", GRAVITY: "The next one draws two and is skipped.", METEOR: "Everybody else draws one.",
	WORMHOLE: "Fits on everything. You choose the color.", COLLAPSE: "You choose the color, and the next one draws three and is skipped."}
const WORLDS := ["Earth", "Oruna", "Ashka", "Mirel"]
const HUES := ["green", "orange", "red", "blue"] ## the colours of their cards, for whoever doesn't know the worlds
const ANY := 4 ## the "world" of a card that fits on everything
const HAND := 7

var hands: Array = [] ## one list of cards for each seat
var deck: Array = []
var pile: Array = [] ## the last one is on top
var world := 0 ## that has to be matched now
var turn := 0
var dir := 1
var due := 0 ## cards the one whose turn it is has to draw, unless they pass it on
var drew := -1 ## the card just drawn: only this one may still be played this turn
var safe: Array = [] ## seats that called Last Light
var bare := -1 ## the seat that forgot to, until the next one has played
var out := {} ## seats that left
var stack := true
var rng: RandomNumberGenerator

static func kind(c: int) -> int: return c % 16
static func of(c: int) -> int: return c / 16
static func called(w: int) -> String: return "%s (%s)" % [WORLDS[w], HUES[w]]
static func title(c: int) -> String:
	var k := kind(c)
	if of(c) == ANY: return NAMES[k]
	return "%s %s" % [WORLDS[of(c)], str(k) if k < 10 else NAMES[k]]
static func worth(c: int) -> int: return kind(c) if kind(c) < 10 else (20 if of(c) < ANY else 40)
static func full() -> Array:
	var d := []
	for w in 4:
		for k in range(1, 14): for i in (1 if k == METEOR else 2): d.append(w * 16 + k)
	for i in 4: d.append_array([ANY * 16 + WORMHOLE, ANY * 16 + COLLAPSE])
	return d

func deal(n: int, first: int, dice: RandomNumberGenerator) -> void:
	rng = dice
	deck = full()
	_mix(deck)
	hands = []
	for i in n: hands.append(deck.slice(i * HAND, (i + 1) * HAND))
	deck = deck.slice(n * HAND)
	for i in deck.size(): if kind(deck[i]) < 10: # a plain number opens
		pile = [deck[i]]
		deck.remove_at(i)
		break
	world = of(pile[0])
	turn = first
	dir = 1
	due = 0
	drew = -1
	safe = []
	bare = -1

func _mix(l: Array) -> void:
	for i in range(l.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x = l[i]
		l[i] = l[j]
		l[j] = x

func top() -> int: return pile[-1]
func after(i: int, steps := 1) -> int:
	for s in steps:
		for t in hands.size():
			i = posmod(i + dir, hands.size())
			if not out.has(i): break
	return i

## May the one whose turn it is play this card?
func fits(c: int) -> bool:
	if drew >= 0 and c != drew: return false
	if due > 0: return stack and kind(c) in [GRAVITY, COLLAPSE] and (kind(c) == kind(top()) or kind(c) == COLLAPSE)
	return of(c) == ANY or of(c) == world or (of(top()) < ANY and kind(c) == kind(top()))

func _take(i: int, n: int) -> Array:
	var got := []
	for k in n:
		if deck.is_empty():
			if pile.size() < 2: break
			deck = pile.slice(0, -1)
			pile = [pile[-1]]
			_mix(deck)
		got.append(deck.pop_back())
	hands[i].append_array(got)
	safe.erase(i)
	return got

## Plays card c for the seat whose turn it is; w is the world wished for. Returns what happened, [] when it isn't allowed:
## [["play", seat, card], ["draw", seat, how many], ["skip", seat], ["turn"], ["win", seat]].
func play(c: int, w := 0) -> Array:
	var i := turn
	if c not in hands[i] or not fits(c) or (of(c) == ANY and (w < 0 or w > 3)): return []
	hands[i].erase(c)
	pile.append(c)
	world = w if of(c) == ANY else of(c)
	drew = -1
	bare = i if hands[i].size() == 1 and i not in safe else -1
	var ev := [["play", i, c]]
	if hands[i].is_empty():
		if kind(c) in [GRAVITY, COLLAPSE]:
			ev.append(["draw", after(i), due + (2 if kind(c) == GRAVITY else 3)])
			_take(after(i), ev[-1][2])
		ev.append(["win", i])
		return ev
	match kind(c):
		RETROGRADE:
			dir = -dir
			ev.append(["turn"])
			turn = after(i) if _left() > 2 else i
		ECLIPSE:
			ev.append(["skip", after(i)])
			turn = after(i, 2)
		METEOR:
			for k in range(1, hands.size()):
				var o := posmod(i + k * dir, hands.size())
				if not out.has(o):
					ev.append(["draw", o, 1])
					_take(o, 1)
			turn = after(i)
		GRAVITY, COLLAPSE:
			due += 2 if kind(c) == GRAVITY else 3
			turn = after(i)
			if not stack or not hands[turn].any(fits): ev.append_array(_pay())
		_: turn = after(i)
	return ev

func _pay() -> Array: # the one whose turn it is takes what is due and is skipped
	var i := turn
	var n := due
	due = 0
	_take(i, n)
	turn = after(i)
	return [["draw", i, n], ["skip", i]]

## The one whose turn it is draws. Once a turn, then they play that card or pass.
func draw() -> Array:
	if due > 0: return _pay()
	if drew >= 0: return pass_on()
	var i := turn
	var got := _take(i, 1)
	drew = got[0] if got else -1
	if drew < 0 or not fits(drew):
		drew = -1
		turn = after(i)
	return [["draw", i, got.size()]]

func pass_on() -> Array:
	if drew < 0: return []
	drew = -1
	turn = after(turn)
	return [["pass"]]

## "Last Light": said before playing the last card but one, or right after it.
func call_last(i: int) -> bool:
	if i in safe or hands[i].size() > 2: return false
	safe.append(i)
	if bare == i: bare = -1
	return true

## Somebody noticed that another one forgot to say it.
func catch(i: int) -> Array:
	if bare < 0 or bare == i: return []
	var o := bare
	bare = -1
	_take(o, 2)
	return [["caught", o, i], ["draw", o, 2]]

func leaves(i: int) -> void:
	out[i] = true
	deck = hands[i] + deck
	hands[i] = []
	if bare == i: bare = -1
	if turn == i:
		due = 0
		drew = -1
		turn = after(i)

func _left() -> int: return hands.size() - out.size()
func left() -> Array: return range(hands.size()).filter(func(i): return not out.has(i))
func points(winner: int) -> int:
	var n := 0
	for i in hands.size(): if i != winner: for c in hands[i]: n += worth(c)
	return n

## What a player run by the server does: [card, world], or [-1] to draw or pass.
func think() -> Array:
	var hand: Array = hands[turn]
	var may := hand.filter(fits)
	if may.is_empty(): return [-1]
	var many := [0, 0, 0, 0]
	for c in hand: if of(c) < ANY: many[of(c)] += 1
	var next: int = hands[after(turn)].size()
	var best := -1
	var bv := -INF
	for c in may:
		var v: float = kind(c) * 0.4 + (many[of(c)] * 0.8 if of(c) < ANY else -6.0) + rng.randf() * 2.0
		if next <= 2 and kind(c) in [ECLIPSE, GRAVITY, COLLAPSE, METEOR, RETROGRADE]: v += 9.0
		if v > bv:
			bv = v
			best = c
	return [best, many.find(many.max())]
