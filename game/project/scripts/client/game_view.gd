class_name GameView
extends Control
## What a player sees of one group game while it runs. A game is scripts/client/game_<id>.gd, "extends GameView".
## It lies over the HUD, and part_games.gd makes it when a game starts and takes it away at the end. As long as it is there
## the screen shows nothing that isn't part of the game, except chat and urgent alerts (AlertQueue.urgent()).
## Games that are played on a screen draw it in table(); games in the world only add to the HUD here.

var c ## the client
var part ## part_games.gd
var round_ := {} ## how the game stands: seats, options, phase... see Round.card()
var watching := false
var d := {} ## what facts() of the server's Round said

func setup() -> void: pass ## it starts, or this player came in the middle. d and round_ are there.
func news(_k: String, _d: Dictionary) -> void: pass ## what the server's Round tells: tell() and say()
func changed() -> void: pass ## round_ is new: somebody left, came back, the countdown is over
func step(_dt: float) -> void: pass ## every frame
func camera(_dt: float) -> void: pass ## every frame before the land is drawn: a game in the world may move c.view.cam, for a flight or a last picture
func key(_k: Key) -> bool: return false ## a key while no screen is open. True: it was used.
func says(_target: Dictionary, _item: Dictionary) -> String: return "" ## a hint for the right button or a key
func use(_target: Dictionary, _item: Dictionary) -> bool: return false ## right click. True: done.
func table() -> GameTable: return null ## the screen of a game that is played on one, new every time it is opened
func on_screen() -> bool: return false ## is there something to show in table() now? Then c.ui.open("games") opens it
func guard(_target: Dictionary) -> Variant: return null ## why this block can't be broken in the game, "" when it can, null: as everywhere
func offers(_item: String) -> bool: return true ## may this be taken from the list of all things, in a game that lends them?
func done() -> void: pass ## the game is over or this player left: take away what stands in the world
func marks() -> Array: return [] ## signs in the world, as in ClientPart; the only ones there are while the game runs. The compass is there only with them

func bag() -> bool: return true ## are the hotbar, health and food of any use in this game?
func bare() -> bool: return false ## does the world itself show the game now, without compass, signs and darkness over it?
func driving(keys: Array) -> Array: return keys ## the keys shown to somebody at the controls: [[keys, what they do], ...]
func place() -> Array: return [] ## what stands in the corner instead of the world and the land: up to four lines, nothing without any

func do(what: String, a := []) -> void: Net.act("game", ["do", what] + a)
func seat(i: int) -> Dictionary: return round_.seats[i] if i >= 0 and i < round_.get("seats", []).size() else {}
func my_seat() -> int:
	for i in round_.get("seats", []).size(): if round_.seats[i].id == c.my_id: return i
	return -1
func playing() -> bool: return int(round_.get("phase", 0)) == Games.PLAY
## Seconds until a moment on the server's clock.
func left(until: float) -> float: return maxf(0.0, until - c.view.time)

static var _faces := {}
## The face of somebody in a seat, from their character picture. Those who are run by the server get one by their name.
static func face(client, q: Dictionary) -> Texture2D:
	var png := PackedByteArray()
	if q.get("id", "") == client.my_id: return _cut("me", client.skin_image())
	var p: Dictionary = client.ents.people.get(int(q.get("peer", 0)), {})
	if p.has("card"): png = client.ents.skin_of(int(q.peer))
	if png.size() > 0:
		var k := "%s:%d" % [q.id, png.size()]
		if _faces.has(k): return _faces[k]
		var im := Image.new()
		if im.load_png_from_buffer(png) == OK: return _cut(k, im)
	var bot := "bot:" + str(q.get("name", ""))
	return _faces[bot] if _faces.has(bot) else _cut(bot, SkinArt.paint(look_of(q)))

## How somebody looks who is run by the server: always the same for the same name.
static func look_of(q: Dictionary) -> Dictionary: return Look.random(hash("bot:" + str(q.get("name", ""))))

static func _cut(k: String, im: Image) -> Texture2D:
	if _faces.has(k): return _faces[k]
	var u := im.get_width() / (128 if im.get_width() == SkinArt.W else 64)
	var r := SkinArt.side("head", "front")
	_faces[k] = ImageTexture.create_from_image(im.get_region(Rect2i(r.position * u, r.size * u)))
	return _faces[k]
