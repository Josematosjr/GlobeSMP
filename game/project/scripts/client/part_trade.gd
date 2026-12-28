extends ClientPart
## Shops on the player's side: the server says "shop", ShopView shows it. Services go to whichever part knows them.

var view: ShopView
var chair: Salon
var stand: Trade.Stand ## the shop the player deals with, also while another screen of it is open

func reset() -> void:
	view = null
	stand = null
	chair = null

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"shop":
			stand = Trade.Stand.from(d)
			if stand.only() == "" or c.state != "play" or not service(stand, stand.only()): show_shop()
		"shop_news":
			stand = Trade.Stand.from(d)
			if _open(): view.news(stand)
		"shop_done":
			c.sfx.play({"meal": "eat", "round": "chime", "room": "soft", "order": "chime"}.get(d, "craft"), -4)
			if d == "hair" and _sits(): chair.done()
		"orders":
			if _open():
				view.board = d
				view.fill()
		"contracts":
			if _open():
				view.deals = d
				view.fill()
		"shop_cheer": if c.part("aliens"): c.part("aliens").cheer()
		_: return false
	return true

func _open() -> bool: return view != null and is_instance_valid(view) and c.menu == view

## Back to the counter, also from the screen of a service.
func show_shop() -> void:
	if stand == null or c.state != "play": return
	if c.ui.name_ != "": c.ui.close()
	view = ShopView.new()
	view.open(c, stand)
	c.show_menu(view)

func _sits() -> bool: return chair != null and is_instance_valid(chair) and c.menu == chair

func service(d: Trade.Stand, what: String) -> bool:
	if what != "hair": return false
	chair = Salon.new()
	chair.open(c, d.name)
	c.show_menu(chair)
	chair.pay.connect(func(now): Net.act("trade_serve", ["hair", now]))
	return true

func close() -> void:
	if _open(): c.show_menu(null)
	view = null
	stand = null
	Net.act("trade_close", [])

func _input(e: InputEvent) -> void:
	if not (_open() or _sits()) or not e is InputEventKey or not e.pressed or e.echo: return
	if (e.physical_keycode if e.physical_keycode else e.keycode) not in [KEY_ESCAPE, KEY_E]: return
	get_viewport().set_input_as_handled()
	if not _sits(): close()
	elif stand and stand.only() == "": show_shop()
	else: _up()

## Out of the barber's chair.
func _up() -> void:
	c.show_menu(null)
	chair = null
	close()
	c.part("home")._stand()
