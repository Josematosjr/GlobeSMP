extends ClientPart
## Shops on the player's side: the server says "shop", ShopView shows it. Services go to whichever part knows them.

var view: ShopView
var stand: Trade.Stand ## the shop the player deals with, also while another screen of it is open

func reset() -> void:
	view = null
	stand = null

func msg(kind: String, d: Variant) -> bool:
	match kind:
		"shop":
			stand = Trade.Stand.from(d)
			show_shop()
		"shop_news":
			stand = Trade.Stand.from(d)
			if _open(): view.news(stand)
		"shop_done": c.sfx.play("craft", -4)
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

func close() -> void:
	if _open(): c.show_menu(null)
	view = null
	stand = null
	Net.act("trade_close", [])

func _input(e: InputEvent) -> void:
	if not _open() or not e is InputEventKey or not e.pressed or e.echo: return
	if (e.physical_keycode if e.physical_keycode else e.keycode) not in [KEY_ESCAPE, KEY_E]: return
	get_viewport().set_input_as_handled()
	close()
