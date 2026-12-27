class_name Report
## Where everybody is, 15 times a second. The server packs each person and creature once, small, and hands the same bytes to
## everybody who sees them (GlobeWorld.share_out and share_near pick who that is); net.gd unpacks them again. In the game it looks like this:
## person: [peer, body, x, y, z, yaw, pitch, anim, item in hand, ship or craft, how that is turned, flies it, body yaw, swings, eats, bits of Arms, place in the room of the ship]
## creature: [number, kind, x, y, z, yaw, hurt, look], and for one that fights like a person also [item in hand, other hand, bits of Arms, pitch].
## Those four travel in a second record right behind the first, so that all other creatures stay small.
## A new value goes at the end of all of these: the list above, put_person() and people().

const FINE := 512.0 ## places are exact to 2 mm, up to 4 million blocks from the middle
const TURN := 32767.0 / PI
const DECK := 4000.0 ## where somebody stands in the room of a ship, up to 8 metres from its middle
const BEAST := 23 ## bytes of a creature
const ARMS := 0xffff ## stands where the kind is: this record belongs to the creature before it
static var _ids: Array = [] ## of items. Both sides have the same ones, or they would not play together
static var _num := {}

static func _items() -> void:
	_ids = Data.items.keys()
	for i in Data.items: if Data.items[i].has("serving"): _ids.append("dish:" + i) # eats from it, see client/dining.gd
	for i in _ids.size(): _num[_ids[i]] = i + 1

static func _place(to: PackedByteArray, at: int, x: float, y: float, z: float) -> void:
	to.encode_s32(at, clampi(roundi(x * FINE), -0x7fffffff, 0x7fffffff))
	to.encode_s32(at + 4, clampi(roundi(y * FINE), -0x7fffffff, 0x7fffffff))
	to.encode_s32(at + 8, clampi(roundi(z * FINE), -0x7fffffff, 0x7fffffff))
static func _yaw(a: float) -> int: return roundi(wrapf(a, -PI, PI) * TURN)

## Adds one person to the end.
static func put_person(to: PackedByteArray, e: Array) -> void:
	if _ids.is_empty(): _items()
	var at := to.size()
	var veh: PackedByteArray = e[9].to_utf8_buffer()
	var q: Array = e[10]
	var deck: Array = e[16] if e.size() > 16 else []
	to.resize(at + 34 + veh.size() + q.size() * 2 + deck.size() * 2)
	to.encode_u32(at, e[0])
	to.encode_s8(at + 4, e[1])
	_place(to, at + 5, e[2], e[3], e[4])
	to.encode_s16(at + 17, _yaw(e[5]))
	to.encode_s16(at + 19, _yaw(e[6]))
	to.encode_u8(at + 21, e[7])
	to.encode_u16(at + 22, _num.get(e[8], 0))
	to.encode_u8(at + 24, int(e[11]) | int(e[14]) << 1 | (4 if deck.size() == 3 else 0))
	to.encode_s16(at + 25, _yaw(e[12]))
	to.encode_u8(at + 27, e[13] & 255)
	to.encode_u32(at + 28, e[15])
	to.encode_u8(at + 32, veh.size())
	to.encode_u8(at + 33, q.size())
	at += 34
	for i in veh.size(): to[at + i] = veh[i]
	at += veh.size()
	for i in q.size(): to.encode_s16(at + i * 2, clampi(roundi(float(q[i]) * (32767.0 if i < 4 else 1024.0)), -32767, 32767)) # the turn, then the engines
	at += q.size() * 2
	for i in deck.size(): to.encode_s16(at + i * 2, clampi(roundi(float(deck[i]) * DECK), -32767, 32767))

static func people(d: PackedByteArray) -> Array:
	if _ids.is_empty(): _items()
	var out := []
	var at := 0
	while at + 34 <= d.size():
		var n := d.decode_u8(at + 32)
		var m := d.decode_u8(at + 33)
		var in_room := at + 33 < d.size() and d.decode_u8(at + 24) & 4 != 0
		var end := at + 34 + n + m * 2 + (6 if in_room else 0)
		if end > d.size(): break
		var q := []
		for i in m: q.append(d.decode_s16(at + 34 + n + i * 2) / (32767.0 if i < 4 else 1024.0))
		var item := d.decode_u16(at + 22)
		var f := d.decode_u8(at + 24)
		out.append([d.decode_u32(at), d.decode_s8(at + 4), d.decode_s32(at + 5) / FINE, d.decode_s32(at + 9) / FINE, d.decode_s32(at + 13) / FINE, d.decode_s16(at + 17) / TURN, d.decode_s16(at + 19) / TURN,
			d.decode_u8(at + 21), _name(item), d.slice(at + 34, at + 34 + n).get_string_from_utf8(), q, f & 1 == 1, d.decode_s16(at + 25) / TURN, d.decode_u8(at + 27), f & 2 == 2, d.decode_u32(at + 28), [d.decode_s16(end - 6) / DECK, d.decode_s16(end - 4) / DECK, d.decode_s16(end - 2) / DECK] if in_room else []])
		at = end
	return out

static func _room(to: PackedByteArray, at: int) -> void: if at + BEAST > to.size(): to.resize(at + BEAST * 16)

static func put_beast(to: PackedByteArray, at: int, id: int, a: Dictionary) -> void:
	_room(to, at)
	to.encode_u32(at, id)
	to.encode_u16(at + 4, a.kind)
	_place(to, at + 6, a.x, a.y, a.z)
	to.encode_s16(at + 18, _yaw(a.yaw))
	to.encode_u8(at + 20, clampi(roundi(a.hurt * 40.0), 0, 255))
	to.encode_s16(at + 21, int(a.get("look", 0)))

static func put_arms(to: PackedByteArray, at: int, a: Dictionary, bits: int) -> void:
	if _ids.is_empty(): _items()
	_room(to, at)
	to.encode_u16(at + 4, ARMS)
	to.encode_u16(at + 6, _num.get(a.held, 0))
	to.encode_u16(at + 8, _num.get(a.off, 0))
	to.encode_u32(at + 10, bits)
	to.encode_s16(at + 14, _yaw(a.pitch))
static func _name(item: int) -> String: return _ids[item - 1] if item > 0 and item <= _ids.size() else ""

static func beasts(d: PackedByteArray) -> Array:
	if _ids.is_empty(): _items()
	var out := []
	for at in range(0, d.size() - BEAST + 1, BEAST):
		if d.decode_u16(at + 4) == ARMS:
			if not out.is_empty(): out[-1].append_array([_name(d.decode_u16(at + 6)), _name(d.decode_u16(at + 8)), d.decode_u32(at + 10), d.decode_s16(at + 14) / TURN])
			continue
		out.append([d.decode_u32(at), d.decode_u16(at + 4), d.decode_s32(at + 6) / FINE, d.decode_s32(at + 10) / FINE, d.decode_s32(at + 14) / FINE, d.decode_s16(at + 18) / TURN, d.decode_u8(at + 20) / 40.0, d.decode_s16(at + 21)])
	return out
