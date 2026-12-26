extends ServerPart
## The people of the station. They follow a plan everybody can work out alone (AlienRound), so the server only passes on
## who is being talked to, remembers whom each player has met, and opens the Exchange at the traders' counters.

const NEAR := 9.0 ## blocks
const LONG := 120.0 ## seconds before somebody goes on although the talk was never ended
var busy := {} ## person -> {player id: until when}
var people: Array[AlienRound] = []
var said := {} ## player id -> when they last asked for something

func start() -> void: people = AlienRound.everybody()
func fresh() -> Dictionary: return {"met": []}
func acts() -> Dictionary: return {"aliens_talk": 2, "aliens_trade": 1}

func joined(p: Dictionary) -> void: s.send(p, "aliens_met", mine(p).met)
func left(p: Dictionary) -> void:
	for i in busy.keys(): _end(i, p.id)

func act(p: Dictionary, kind: String, a: Array) -> void:
	if not (a[0] is int) or a[0] < 0 or a[0] >= people.size() or p.b != Station.body(): return
	var i: int = a[0]
	match kind:
		"aliens_talk":
			if a[1] is bool and not a[1]: return _end(i, p.id)
			if not _near(p, i): return
			if not busy.has(i): busy[i] = {}
			busy[i][p.id] = Time.get_ticks_msec() / 1000.0 + LONG
			_news(i)
			var id := people[i].id
			if id != "" and id not in mine(p).met:
				mine(p).met.append(id)
				p.dirty = true
				s.send(p, "aliens_met", mine(p).met)
		"aliens_trade":
			if not _near(p, i): return
			var card: Dictionary = people[i].card
			var at := people[i].pos
			if card.get("does", "") == "shop": s.part("trade").open(p, card.shop, [p.b, at.x, at.y, at.z], card.name, "")
			elif card.get("does", "") == "trade": s.send(p, "exchange", {"sold": p.sold if p.day == s.today() else 0})

## A person who was stopped by a talk is a little behind the plan: walkers are given more room than those who stay.
func _near(p: Dictionary, i: int) -> bool:
	people[i].go(s.time)
	var at := people[i].pos
	return Vector3(p.pos[0] - at.x, p.pos[1] - at.y, p.pos[2] - at.z).length() < NEAR + (0.0 if people[i].acts[0][9].is_empty() else 40.0)

func _end(i: int, who: String) -> void:
	if not busy.has(i) or not busy[i].has(who): return
	busy[i].erase(who)
	if busy[i].is_empty(): busy.erase(i)
	_news(i)

func _news(i: int) -> void:
	for q in s.players.values(): if q.b == Station.body(): s.send(q, "aliens_busy", [i, busy.has(i)])

func slow(_dt: float) -> void:
	if busy.is_empty(): return
	var now := Time.get_ticks_msec() / 1000.0
	for i in busy.keys(): for who in busy.get(i, {}).keys(): if busy[i][who] < now: _end(i, who); break
