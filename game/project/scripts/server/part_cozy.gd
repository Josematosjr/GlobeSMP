extends ServerPart
## Furniture that moves for a while: chairs that swing with whoever sits in them, a tub that bubbles, fish that come up to
## eat, plush animals that squeak. Nothing of it changes a block or is saved. The server only tells everybody near what is
## going on, client/part_cozy.gd shows it. Sitting itself is in part_home.gd.

const HEAR := 48.0 ## blocks
const EVERY := 2.0 ## seconds between two reminders for people who come by later
const PAUSE := {"fish": 6000, "plush": 350} ## milliseconds until the same person can do it again

var busy := {} ## key of a seat in part_home -> [body, place]: somebody rests in it
var last := {} ## player id -> {"fish" or "plush": when they last did it}
var wait := 0.0

func left(p: Dictionary) -> void: last.erase(p.id)

## Somebody sits down here. k: the key of the piece in part_home.seats
func rest(b: int, at: Vector3i, k: String) -> void:
	busy[k] = [b, at]
	_tell(b, at, 1)

func slow(dt: float) -> void:
	if busy.is_empty(): return
	wait -= dt
	var remind := wait <= 0.0
	if remind: wait = EVERY
	var seats: Dictionary = s.part("home").seats
	for k in busy.keys():
		if seats.has(k): if remind: _tell(busy[k][0], busy[k][1], 1)
		if not seats.has(k):
			_tell(busy[k][0], busy[k][1], 0)
			busy.erase(k)

func use(p: Dictionary, x: int, y: int, z: int, id: int) -> bool:
	var d := Pieces.of(id)
	var what: String = d.get("use", "")
	if not PAUSE.has(what): return false
	var now := Time.get_ticks_msec()
	if not last.has(p.id): last[p.id] = {}
	if now - int(last[p.id].get(what, -99999)) >= PAUSE[what]:
		last[p.id][what] = now
		_tell(p.b, Pieces.root(Vector3i(x, y, z), id), 1)
	return true

func _tell(b: int, at: Vector3i, on: int) -> void:
	for q in s.players.values(): if q.ready and q.b == b and Vector3(Space.wrap_dx(Data.planets[b], q.pos[0] - at.x), q.pos[1] - at.y, q.pos[2] - at.z).length() < HEAR: s.send(q, "cozy", [b, at.x, at.y, at.z, on])
