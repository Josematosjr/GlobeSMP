extends "res://scripts/hometest.gd"
## Clothes that belong to somebody, with two players: tools/test_wardrobe.sh. Ann made her look in the creator, Ben painted
## his by hand. Part two comes after the server died without warning.

var cards := {} ## name -> the card others see
const FACE := ["species", "gender", "hair", "hair_c", "tone", "body", "height", "eyes", "brows", "mouth", "ears", "marks", "beard", "lips"]

func _ready() -> void:
	Net.message.connect(func(k, d):
		if k == "who":
			if cards.get(d.name, {}).get("face", 0) != d.face: Net.act("skins", [[d.peer]])
			cards.get_or_add(d.name, {}).merge(d, true)
		elif k == "skin": for q in cards.values(): if q.get("peer") == d.peer: q.skin = d.png)
	await super()

func start_skin() -> PackedByteArray: # what the game of this player sends when it connects
	var o := Look.of(1, 1)
	if who == "Ann":
		Wear.put(o, ["outfit", 18, 13, 0, 9]) # a royal robe is for sale only
		return SkinArt.paint(o).save_png_to_buffer()
	var im := SkinArt.paint(Look.of(3))
	var f := SkinArt.side("head", "front").position * 2
	for q in [Vector2(3, 3), Vector2(4, 3), Vector2(3, 4)]: im.set_pixel(int(f.x + q.x), int(f.y + q.y), Color.RED) # a scar
	im.set_pixel(int(SkinArt.side("torso", "front").position.x * 2) + 5, int(SkinArt.side("torso", "front").position.y * 2) + 9, Color.GREEN)
	return im.save_png_to_buffer()

func before_start() -> void:
	if who != "Ann": return
	ok("nobody starts in a royal robe", got.welcome.skin.is_empty())
	Net.act("skin", [SkinArt.paint(Look.of(1, 1)).save_png_to_buffer()])
	await wait(func(): return cards.get("Ann", {}).has("skin"))

func seen(name_: String) -> Dictionary: return SkinArt.open(cards[name_].skin)[1] if cards.get(name_, {}).has("skin") else {}
func open(x: int, y: int, z: int) -> Array:
	got.erase("wardrobe")
	Net.act("wardrobe_open", [at.x + x, at.y + y, at.z + z])
	await wait(func(): return got.has("wardrobe"), 3)
	return got.wardrobe.own if got.has("wardrobe") else []
func put_on(list: Array) -> bool:
	var was: PackedByteArray = cards.get(who, {}).get("skin", PackedByteArray()) # a card without a skin: only gear or title changed
	Net.act("wardrobe_wear", [list])
	return await wait(func(): return cards.get(who, {}).get("skin", was) != was, 4)
func to_shop(kind: String) -> void:
	var q: Dictionary = Wear.counters().filter(func(k): return k.kind == kind)[0]
	var s: int = P.seq
	cmd("tp meridian")
	await wait(func(): return P.seq != s)
	s = P.seq
	cmd("tp %f %f %f" % [q.x - 2.0 * sin(q.yaw) * 1.2, q.y, q.z - 2.0 * cos(q.yaw) * 1.2])
	await wait(func(): return P.seq != s)
	await rest(0.25)
func home_again() -> void:
	var s: int = P.seq
	cmd("tp earth")
	await wait(func(): return P.seq != s)
	await go(0, 0, 3)

func one_ann() -> void:
	cmd("fill %d %d %d %d %d %d stone" % [at.x - 6, at.y - 1, at.z - 6, at.x + 6, at.y - 1, at.z + 6])
	await go(0, 0, 3)
	var me := Look.of(1, 1)
	Net.act("skin", [SkinArt.paint(Look.of(5)).save_png_to_buffer()])
	ok("after the start nobody sends a new character", await wait(func(): return cards.has("Ann"), 3) and seen("Ann") == me)
	await put("wardrobe", 0, 0, 0)
	var own: Array = await open(0, 1, 0)
	ok("one owns what one chose at the start", own == Wear.pieces(me), str(own))
	Net.act("wardrobe_wear", [[own[0], ["head", 14, 9]]])
	await rest(0.6)
	ok("a crown one doesn't own stays off", seen("Ann").head == 0)
	Net.act("wardrobe_buy", ["accessories", ["head", 11, 10]])
	await rest(0.3)
	ok("nothing is sold far from a shop", (await open(0, 0, 0)).size() == own.size())
	await to_shop("accessories")
	var had: int = stats.credits
	got.erase("wardrobe")
	Net.act("wardrobe_buy", ["accessories", ["head", 14, 9]])
	Net.act("wardrobe_buy", ["clothes", ["outfit", 0, 1, 2, 3]])
	Net.act("wardrobe_buy", ["accessories", ["head", 11, 99]])
	Net.act("wardrobe_buy", ["accessories", ["head", 11, 10]])
	Net.act("wardrobe_buy", ["accessories", ["head", 11, 10]])
	await wait(func(): return stats.credits < had, 3)
	await rest(0.3)
	ok("a beret costs what it says, once", stats.credits == had - Wear.price("head", 11), "%d %d" % [had, stats.credits])
	ok("and nothing else was sold: too dear, wrong shop, no such colour", got.has("wardrobe") and got.wardrobe.own.size() == own.size() + 1, str(got.get("wardrobe", {}).get("own", [])))
	cmd("credits Ann 1000")
	await to_shop("clothes")
	Net.act("wardrobe_buy", ["clothes", ["outfit", 16, 11, 11, 9]])
	ok("an evening gown is hers", await wait(func(): return got.wardrobe.own.size() == own.size() + 2, 3))
	Net.act("wardrobe_wear", [[["outfit", 16, 11, 11, 9]]])
	await rest(0.5)
	ok("one doesn't change at the counter", seen("Ann").outfit == me.outfit)
	var shop: Dictionary = Wear.counters().filter(func(k): return k.kind == "clothes")[0]
	var m := Wear.wardrobe(shop) - Vector3(sin(shop.yaw), 0, cos(shop.yaw)) * 2.1 # in front of its doors
	var s: int = P.seq
	cmd("tp %f %f %f" % [m.x, m.y, m.z])
	await wait(func(): return P.seq != s)
	await rest(0.25)
	ok("but at the wardrobe beside it", await put_on([["outfit", 16, 11, 11, 9]]) and seen("Ann").outfit == 16)
	await rest(1.1)
	await home_again()
	await open(0, 0, 0)
	ok("she changes at her wardrobe", await put_on([["outfit", 16, 11, 11, 9], ["head", 11, 10]]))
	var now := seen("Ann")
	ok("into exactly that", Wear.pieces(now) == [["outfit", 16, 11, 11, 9], ["head", 11, 10]], str(Wear.pieces(now)))
	ok("and is still the same person", FACE.all(func(k): return now[k] == me[k]))
	print("SCENE dressed")
	# clothes of a nation
	cmd("credits Ann 9000")
	await to_shop("clothes")
	var many: int = got.wardrobe.own.size()
	had = stats.credits
	Net.act("wardrobe_buy", ["clothes", ["outfit", 19]])
	await rest(0.6)
	ok("without a nation there is no uniform", got.wardrobe.own.size() == many and stats.credits == had)
	Net.act("nation", ["create", "Auria", "AUR", "Republic", 2, 10, 0])
	ok("she founds a nation", await wait(func(): return stats.credits < had, 3))
	Net.act("wardrobe_buy", ["clothes", ["outfit", 19]])
	Net.act("wardrobe_buy", ["clothes", ["back", 6]])
	ok("its uniform and cape are hers", await wait(func(): return got.wardrobe.own.size() == many + 2, 3), str(got.wardrobe.own))
	await home_again()
	await open(0, 0, 0)
	ok("she puts them on", await put_on([["outfit", 19], ["back", 6]]))
	now = seen("Ann")
	ok("in the colours of the nation, with its emblem", [now.outfit, now.crest, now.crest_a, now.crest_b, now.c1, now.c3, now.back_c] == [19, 3, 10, 0, 10, 0, 10], str(now))
	Net.act("nation", ["set", "emblem", 4, 15, 9])
	ok("a new emblem is on her clothes at once", await wait(func(): return seen("Ann").crest == 5, 4) and seen("Ann").c1 == 15 and seen("Ann").c3 == 9, str(seen("Ann")))
	Net.act("nation", ["leave"])
	ok("who leaves wears plain grey", await wait(func(): return seen("Ann").crest == 0, 4) and seen("Ann").c1 == 2 and seen("Ann").outfit == 19, str(seen("Ann")))
	await rest(1.1)
	await open(0, 0, 0)
	ok("and changes back", await put_on([["outfit", 16, 11, 11, 9], ["head", 11, 10]]) and Wear.pieces(seen("Ann")) == [["outfit", 16, 11, 11, 9], ["head", 11, 10]])

func one_ben() -> void:
	ok("Ben sees Ann in her new clothes", await wait(func(): return seen("Ann").get("outfit") == 16, 60))
	await go(0, 0, 3)
	await put("standing_mirror", 3, 0, 2)
	ok("a mirror is only a mirror", (await open(3, 0, 2)).is_empty() and Data.blocks.all(func(b): return not b.has("dress") or not b.id.contains("mirror") or b.id.begins_with("mirror_wardrobe")))
	await put("clothes_rail", 3, 0, 0)
	var own: Array = await open(3, 0, 0)
	ok("a clothes rail is a wardrobe too", own == Wear.pieces(Look.of(3)), str(own))
	var first := start_skin()
	await to_shop("clothes")
	cmd("credits Ben 500")
	await rest(0.2)
	Net.act("wardrobe_buy", ["clothes", ["outfit", 1, 4, 5, 6]])
	await wait(func(): return got.wardrobe.own.size() == own.size() + 1, 3)
	await home_again()
	await open(3, 0, 0)
	ok("he changes too", await put_on([["outfit", 1, 4, 5, 6]]))
	var a := SkinArt.open(first)[0] as Image
	var b := SkinArt.open(cards.Ben.skin)[0] as Image
	var face := Rect2i(SkinArt.side("head", "front").position * 2, Vector2i(16, 16))
	var chest := Rect2i(SkinArt.side("torso", "front").position * 2, Vector2i(16, 24))
	ok("his painted face stays, the painted shirt is off", a.get_region(face).get_data() == b.get_region(face).get_data() and a.get_region(chest).get_data() != b.get_region(chest).get_data())
	await rest(1.1)
	ok("and in his first clothes he is his own picture again", await put_on(own) and cards.Ben.skin == first)

func two_ann() -> void:
	ok("she comes back dressed as she was", SkinArt.open(got.welcome.skin)[1].outfit == 16)
	await go(0, 0, 3)
	ok("and still owns everything", (await open(0, 0, 0)).size() == Wear.pieces(Look.of(1, 1)).size() + 4, str(got.get("wardrobe")))
