class_name Stowaway
extends RefCounted
## What both sides know about the game Stowaway. The ship: freighter.gd. The rules: server/round_stowaway.gd.
## The crew (Hands) do the jobs of a freighter. One of them doesn't belong to it: the Stowaway ices people when nobody
## looks and breaks things. Whoever finds somebody in the ice calls a Muster, where all talk and vote who goes ashore.

enum {INTRO, WORK, MUSTER, VERDICT}
const REACH := 3.2 ## for consoles, people and ducts
const SPEED := 4.2 ## of those who are run by the server
const COOL := 30.0 ## seconds until the Stowaway can ice somebody again
const CUT := 35.0 ## and break something again
const LEAK := 45.0 ## seconds until a leak is the end of the ship
const VERDICT_TIME := 7.0
const INTRO_TIME := 6.0
const SIGHT := 14.0
const DARK := 5.0 ## how far one sees without light
const SAYS := {"where": "I was in the %s.", "suspect": "I don't trust %s.", "clear": "%s was with me.", "no": "I saw nothing."}
