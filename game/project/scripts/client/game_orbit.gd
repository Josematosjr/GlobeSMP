extends GameView
## Orbit on the player's side. The table on the screen: orbit_table.gd. The rules: scripts/orbit.gd.

var now := {} ## how the table stands: counts, top, world, turn, hand...
var board: OrbitTable
var said: Array = [] ## the newest events, for the line in the middle
var pinged := 0.0

func setup() -> void: _take(d)
func news(k: String, x: Dictionary) -> void: if k == "now": _take(x)

func _take(x: Dictionary) -> void:
	if not x.has("turn"): return
	var was := now
	now = x
	now.me = d.get("me", -1)
	if board and is_instance_valid(board): board.told(was, now)
	else: _far()

func _far() -> void: # the screen is closed
	if now.turn == now.me and now.last.is_empty() and c.now - pinged > 4.0:
		pinged = c.now
		c.part("news").alert({"id": "orbit", "title": "Orbit", "text": "It is your turn.", "color": "#8B5CF6", "icon": "games", "seconds": left(now.ends), "answers": ["Play"], "then": func(_n): c.ui.open("games")})
		c.sfx.play("chime", -12, 1.5)

func table() -> Control:
	board = OrbitTable.new()
	board.view = self
	board.c = c
	c.part("news").drop("orbit")
	return c.ui.full(board)

func done() -> void: if c.part("news"): c.part("news").drop("orbit")

func step(_dt: float) -> void:
	if (board == null or not is_instance_valid(board)) and now.get("turn", -1) == now.get("me", -2) and c.part("news").shown == "" and c.now - pinged > 12.0: _far()
