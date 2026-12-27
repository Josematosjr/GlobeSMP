extends ServerPart
## Money set aside: a bounty until somebody earns it, the bets of a match, the till of a stall, what a player is owed
## who isn't here. Everybody moves it with s.pay(from, "pot:<name>", ...) and s.pay("pot:<name>", to, ...), so it is
## in the ledger and can't get lost or doubled when the server stops. s.purse("pot:<name>") says how much is in one.

var pots := {} ## name -> {"n": credits}

func start() -> void: pots = s.store.things("pot")
func kinds() -> Dictionary: return {"pot": pots}
func holds(id: String) -> int: return int(pots.get(id, {}).get("n", 0))

func add(id: String, n: int) -> void: ## only for s.pay()
	var left := holds(id) + n
	if left > 0: pots[id] = {"n": left}
	else: pots.erase(id)
	s.mark("pot", id)

## Somebody who has played here before.
func known(id: String) -> bool: return s.late.has(id) or not s.store.db.query("SELECT id FROM players WHERE id=?", [id]).is_empty()

func joined(p: Dictionary) -> void:
	var n := holds("owed:" + p.id)
	if n > 0 and s.pay("pot:owed:" + p.id, p.id, n, "while away"): s.tell(p, "You received %s while you were away." % Kit.money(n), "#ffe08a")
