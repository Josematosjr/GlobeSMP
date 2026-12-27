class_name Stowaway
extends RefCounted
## What both sides know about the game Stowaway. The ship: freighter.gd. The rules: server/round_stowaway.gd.
## The crew of a freighter does its jobs. One of them doesn't belong to it: the Stowaway ices people when nobody looks
## and breaks things. Whoever finds somebody in the ice starts an inquiry: all look for evidence, then they meet at the
## table on the bridge, say what they saw, and vote.

enum {INTRO, WORK, MUSTER, VERDICT, INQUIRY, EPILOGUE}
const REACH := 3.2 ## for consoles, people and ducts
const SPEED := 4.2 ## of those who are run by the server
const RUN := 5.4 ## and in an alarm
const COOL := 30.0 ## seconds until the Stowaway can ice somebody again
const CUT := 35.0 ## and break something again
const SHUT := 14.0 ## seconds that doors stay locked
const SHUT_COOL := 40.0
const INQUIRE := 40.0 ## at most this long everybody looks for evidence
const VERDICT_TIME := 8.0
const INTRO_TIME := 7.0
const EPILOGUE_TIME := 11.0
const SIGHT := 14.0
const DARK := 5.0 ## how far one sees without light
const WATCH := 45.0 ## after so many seconds everybody's duty is somewhere else
const LOCKED := 90.0 ## the longest that somebody sits in the Brig

## What the Stowaway can break: name, seconds until it is the end of the ship (0 never), what everybody is told, what one does at the panel.
const TROUBLES := {
	"lights": ["Lights", 0.0, "The lights are out. The switches are in the Engine room.", "Switch the lights on"],
	"leak": ["Coolant leak", 50.0, "Close the valves in the Coolant room and the Medbay", "Close the valve"],
	"course": ["Off course", 50.0, "Both helms on the bridge have to be steadied at the same time", "Steady the helm"],
	"comms": ["Radio silence", 0.0, "No job list, no signs, no bell. The relay is in Comms.", "Tune the relay"],
	"doors": ["Lock the doors", 0.0, "", ""]}
const ORDER := ["lights", "leak", "course", "comms", "doors"] ## of the keys 1 to 5
const HELMS := 7.0 ## seconds in which both helms have to be steadied

## Everybody has a post: name, and the rooms they work in, one after the other, a watch each.
const ROLES := [
	["Captain", ["Bridge", "Comms", "Mess"]], ["Engineer", ["Engine room", "Coolant room", "Mess"]], ["Medic", ["Medbay", "Quarters", "Mess"]],
	["Botanist", ["Greenhouse", "Mess", "Medbay"]], ["Quartermaster", ["Cargo hold", "Airlock", "Mess"]], ["Signaller", ["Comms", "Bridge", "Quarters"]],
	["Mechanic", ["Coolant room", "Airlock", "Engine room"]], ["Cook", ["Mess", "Greenhouse", "Quarters"]], ["Pilot", ["Bridge", "Cargo hold", "Quarters"]], ["Stoker", ["Engine room", "Cargo hold", "Coolant room"]]]
static func duty(role: int, watch: int) -> String: return ROLES[role % ROLES.size()][1][posmod(watch, 3)]

## Three things that are known of everybody. One of them stays behind where somebody was iced.
const TRAITS := [["amber scarf", "teal scarf"], ["large boots", "small boots"], ["right-handed", "left-handed"]]
const LEFT := [["A thread of an amber scarf", "A thread of a teal scarf"], ["The print of a large boot", "The print of a small boot"], ["The frost was thrown with the right hand", "The frost was thrown with the left hand"]]
static func traits(bits: int) -> String: return ", ".join(range(3).map(func(k): return TRAITS[k][(bits >> k) & 1]))

const SAYS := {"where": "I was %s.", "saw": "I saw %s %s.", "act": "I saw %s do it!", "suspect": "I don't trust %s.", "clear": "%s was with me.", "no": "I saw nothing."}

## What the crew says while it works, for those who stand near. "" is for everybody, the rest by post or by trouble.
const TALK := {
	"": ["Four more days to port.", "Did you hear that in the ducts?", "I could sleep for a week.", "Who ate the last of the soup?", "Mind the wet floor.", "Is it just me, or is it cold in here?", "I never go to the cargo hold alone.", "Don't stand behind me like that."],
	"Captain": ["Keep her steady.", "Everybody at their post?"], "Engineer": ["She hums a little high today.", "Don't touch the reactor."], "Medic": ["Drink more water.", "No frostbite today, please."],
	"Botanist": ["The tomatoes like you.", "They grow better with music."], "Quartermaster": ["One crate too many. Again.", "Who moved my crates?"], "Signaller": ["Only static since noon.", "Somebody answers. No, just us."],
	"Mechanic": ["Hand me the big one.", "It held yesterday."], "Cook": ["Dinner is late, don't ask.", "Soup or soup?"], "Pilot": ["I could fly this asleep.", "Stars look right to me."], "Stoker": ["Warmest place on the ship.", "Feed her and she runs."],
	"lights": ["Who turned that off?", "Stay together!", "I can't see a thing."], "leak": ["Coolant leak! Move!", "To the valves!"], "course": ["We're turning!", "To the helms!"], "comms": ["The radio is dead.", "Hello? Anybody?"],
	"inquiry": ["Nobody touch anything.", "Look for prints.", "Who was here last?", "Poor soul.", "Check the door log!"]}
