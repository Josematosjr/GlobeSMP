extends ServerPart
## The one way to tell a player that something happens and to ask what they want to do, and the one way to show what
## they are busy with. Nobody makes a second box on the screen for this.
##
## s.part("news").alert(p, {...}): a card on the right. Fields, all but id and title may be left out:
##   id "bounty:12", title, text, icon (a name in client/glyph.gd), color "#ff5a5a", seconds 20,
##   answers ["Hunt", "Guard"]: at most three, for the keys J, K and L. from: the part that gets answered(p, id, n).
##   who: somebody who says the text, with their face beside it: {"species", "gender", "seed", "kind"} as in jobs.gd.
##   rows [["pin", "Destination", "Maple Court"], ...]: lines with an icon in front, a fourth value is a color.
##   first true: before all other cards, only for danger.
##   urgent true: also shown in the middle of a group game. Danger and requests that keep are anyway, everything else isn't.
##   keep 600: a request that can wait. Not answered on the screen, it can be opened again for so many seconds.
##     On news without answers: something about the player that waits so long for the end of a group game.
##   stale 8: news that nobody wants to read later than that. player: the id of somebody, for their face.
## One card is on the screen at a time, see client/alert_queue.gd. The seconds begin when the player sees it: the part in
## from then hears saw(p, id), for clocks of its own.
## s.part("news").drop(p, id): the question is over.
## s.part("news").track(p, id, {...}): a line in the list of what the player is busy with: title, text, icon, color,
##   have and count (a bar), seconds (runs down by itself), at [b, x, y, z] (a mark in the world and on the compass).
##   The same id again changes it, {} takes it away. Not saved: send it again in joined().

var asked := {} ## peer -> {id: {"from": part, "n": how many answers, "until": ms, "secs": from when it is seen, "seen"}}

func acts() -> Dictionary: return {"news_answer": 2, "news_seen": 1}
func left(p: Dictionary) -> void: asked.erase(p.peer)

func alert(p: Dictionary, d: Dictionary) -> void:
	var sec := float(d.get("seconds", 20.0 if d.has("answers") else 7.0))
	var a: Array = d.get("answers", []).slice(0, 3)
	if not a.is_empty(): asked.get_or_add(p.peer, {})[d.id] = {"from": d.get("from", ""), "n": a.size(), "secs": 0.0 if d.has("keep") else sec, "seen": false,
		"until": Time.get_ticks_msec() + int((float(d.get("keep", AlertQueue.WAIT)) + sec) * 1000) + 1500}
	var o := {"id": d.id, "title": d.title, "text": d.get("text", ""), "icon": d.get("icon", ""), "color": d.get("color", ""), "seconds": sec, "answers": a, "first": d.get("first", false)}
	for k in ["who", "rows", "keep", "stale", "player", "urgent"]: if d.has(k): o[k] = d[k]
	s.send(p, "alert", o)

func alert_all(d: Dictionary, but := {}) -> void: for p in s.players.values(): if p.ready and p.started and p != but: alert(p, d)

func drop(p: Dictionary, id: String) -> void:
	if asked.has(p.peer): asked[p.peer].erase(id)
	s.send(p, "alert_drop", id)

func track(p: Dictionary, id: String, d: Dictionary) -> void: s.send(p, "track", [id, d])

func act(p: Dictionary, kind: String, a: Array) -> void: # id, which answer
	var id := str(a[0])
	var q: Dictionary = asked.get(p.peer, {}).get(id, {})
	if q.is_empty(): return
	if kind == "news_seen":
		if q.seen or Time.get_ticks_msec() > q.until: return
		q.seen = true
		if q.secs > 0.0: q.until = Time.get_ticks_msec() + int(q.secs * 1000) + 1500
		for r in s.parts: if r.name == q.from: r.saw(p, id)
		return
	asked[p.peer].erase(id) # one answer
	var n := int(a[1])
	if n < 0 or n >= q.n or Time.get_ticks_msec() > q.until: return
	for r in s.parts: if r.name == q.from: r.answered(p, id, n)

func joined(p: Dictionary) -> void: s.friends.remind(p)
## Requests of players who want to be friends come through here, because friends are no part.
func answered(p: Dictionary, id: String, n: int) -> void: if n != 1: s.friends.act(p, [id.trim_prefix("friend:"), n == 0])
