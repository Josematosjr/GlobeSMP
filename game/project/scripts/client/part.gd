class_name ClientPart
extends Node3D
## One feature of the game in its own file: client/part_<name>.gd, "extends ClientPart". It is found by its name
## in ServerPart.NAMES. Every function here may be left out.

var c ## the client
var tag := "" ## its name in the cost meter

static func all(client) -> Array:
	var out := []
	for n in ServerPart.NAMES:
		var path := "res://scripts/client/part_%s.gd" % n
		if not ResourceLoader.exists(path): continue
		var p: ClientPart = load(path).new()
		p.c = client
		p.name = "part_" + n
		p.tag = "part " + n
		client.add_child(p)
		p.setup()
		out.append(p)
	return out

func setup() -> void: pass ## screen parts go into c.ui.hud, things in the world are placed with c.view.loc([x, y, z])
func reset() -> void: pass ## back in the menu, or before joining again
func step(_dt: float) -> void: pass ## every frame while playing
func msg(_kind: String, _data: Variant) -> bool: return false ## a message of the server that nobody else knows. True: it was yours.
func key(_k: Key) -> bool: return false ## a key while no screen is open, before anybody else gets it. True: done.
func use(_target: Dictionary, _item: Dictionary) -> bool: return false ## right click on foot, before anything else happens. target is {} in the air. True: done.
func says(_target: Dictionary, _item: Dictionary) -> String: return "" ## on foot: what the right button or a key does now, such as "[key:F] Talk", two or three words, three spaces between two things. It stands in the corner (PadHints); "!" in front puts it in the middle, for what can't wait. Goes before every other hint; "": no opinion, " ": no hint at all. Asked every frame, keep it fast.
func allow(_target: Dictionary) -> bool: return false ## the hand may start to break this, although the place is protected. The server decides.
func wind(_at: Vector3) -> Vector3: return Vector3.ZERO ## how the air moves here, in blocks per second (view position). Asked a few times a second while the player is under a glider, parachute or jetpack: updrafts, storms.
func attack(_animal: Dictionary, _item: Dictionary) -> void: pass ## the player strikes at an animal
func push(_p: Player, _dt: float) -> void: pass ## on foot, every frame just before the player moves: wind and the like change _p.vel. Set _p.peak = _p.l.y where a fall should not hurt.
func deck(_p: Player) -> Dictionary: return {} ## on foot: something that moves and can be stood on, under these feet: {"y", "move": how far it went since the last frame, "turn"}
func service(_stand: Trade.Stand, _what: String) -> bool: return false ## the player chose a service of a shop: open your screen for it. True: it was yours.
func ask(_who: Dictionary) -> Array: return [] ## lines the player can choose while they talk to somebody: [[text, Callable, stands out], ...]. A text the Callable returns is said by the person. who: {"id", "name", "title", "job", "where", "b", "pos"}
func over(_who: Dictionary) -> String: return "" ## a sign over the head of somebody one can talk to, such as "!". Asked twice a second.
func marks() -> Array: return [] ## signs in the world and on the compass: [{"name", "at": Vector3, "dist", "color", "main"}]. Asked every frame, keep it fast. What a player is busy with goes through part_news.gd instead.
func pages() -> Array: return [] ## collections of this part under Quests, Discoveries (key O): [[id, title, Callable that returns the page as a Control, how many were found, of how many (0: no end)], ...]. Its picture is pictures/<id>.jpg, its sentence stands in part_quests.gd (ART). After a change: c.part("quests")._changed()
func screens() -> Dictionary: return {} ## screens of this part, opened with c.ui.open(name): {name: {"draw": Callable, "key": Key or 0, "tab": [glyph, title, letter] or left out}}. The key opens and closes it, a tab stands beside Inventory, Map and Nation. Draw into c.ui.center(panel), like Ui._nation().
