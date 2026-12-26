## Every twentieth player opens a game of Stowaway with the crew, another one of Orbit: things are lent, a ship is built.
const PLAY := {5: "stowaway", 13: "orbit"} ## number 5 lives on the station and stays where the game puts them

static func begin(b: BotCrowd.Bot) -> void: if PLAY.has(b.i % 20): b.act("game", ["open", PLAY[b.i % 20]])
static func busy(b: BotCrowd.Bot, n: int) -> void: if n == 2 and PLAY.has(b.i % 20): b.act("game", ["start"])
