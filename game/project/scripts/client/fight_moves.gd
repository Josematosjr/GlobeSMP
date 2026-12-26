class_name FightMoves
extends RefCounted
## How people fight: a stance for each kind of weapon and what every blow looks like, from outside (for Avatar) and in
## the own hand (for HandRig). Nothing is random: weapon, move and time give the pose, so everybody sees the same.
## A blow is three poses: drawn back, the moment it lands (Arms.STYLES.wind seconds after the click) and the follow-through.
## Angles as in avatar.gd: +x lifts a hanging limb forward, +y turns to the person's left.
##   t torso, h hips, ar fr right arm and forearm, al fl left, lr sr right leg and shin, ll sl left
##   b where the weapon points: 0 down, 1.57 ahead, 3.14 up; z rolls it in the fist, spin turns the whole body

const NAMES := {"t": Figure.TORSO, "h": Figure.HIPS, "ar": Figure.ARM_R, "fr": Figure.FORE_R, "al": Figure.ARM_L, "fl": Figure.FORE_L, "lr": Figure.LEG_R, "sr": Figure.SHIN_R, "ll": Figure.LEG_L, "sl": Figure.SHIN_L}
const V := Vector3.ZERO

const LEGS := {"ll": Vector3(0.52, 0, -0.06), "sl": Vector3(-0.6, 0, 0), "lr": Vector3(-0.36, 0, 0.12), "sr": Vector3(-0.38, 0, 0)}
const LOW := {"ll": Vector3(1.0, 0, -0.1), "sl": Vector3(-1.25, 0, 0), "lr": Vector3(-0.3, 0, 0.16), "sr": Vector3(-1.0, 0, 0)}
const DEEP := {"ll": Vector3(0.95, 0, -0.04), "sl": Vector3(-0.7, 0, 0), "lr": Vector3(-0.8, 0, 0.1), "sr": Vector3(-0.12, 0, 0)}

## Waiting for the next move. Every kind of weapon stands differently.
const STANCE := {
	"fist": {"t": Vector3(-0.14, -0.42, 0), "ar": Vector3(0.62, -0.1, 0.1), "fr": Vector3(1.9, 0, 0), "al": Vector3(1.0, 0.1, -0.1), "fl": Vector3(1.55, 0, 0)},
	"dagger": {"t": Vector3(-0.3, -0.3, 0), "ar": Vector3(0.45, -0.35, 0.2), "fr": Vector3(1.35, 0, 0), "al": Vector3(0.75, -0.35, -0.1), "fl": Vector3(1.5, 0, 0), "b": 1.75, "low": 1},
	"sword": {"t": Vector3(-0.1, -0.5, 0), "ar": Vector3(0.62, -0.1, 0.15), "fr": Vector3(0.95, 0, 0), "al": Vector3(0.3, 0.45, -0.35), "fl": Vector3(1.0, 0, 0), "b": 2.35},
	"axe": {"t": Vector3(-0.12, -0.62, 0), "ar": Vector3(1.05, -0.75, 0.1), "fr": Vector3(1.45, 0, 0), "al": Vector3(0.85, -0.2, 0), "fl": Vector3(1.0, 0, 0), "b": 3.5},
	"spear": {"t": Vector3(-0.08, -0.85, 0), "ar": Vector3(-0.25, -0.1, 0.2), "fr": Vector3(1.35, 0, 0), "al": Vector3(0.95, 0.5, 0), "fl": Vector3(0.55, 0, 0), "b": 1.68},
	"hammer": {"t": Vector3(-0.05, -0.5, 0), "ar": Vector3(0.55, 0.1, 0.05), "fr": Vector3(1.2, 0, 0), "al": Vector3(0.75, -0.55, 0), "fl": Vector3(1.15, 0, 0), "b": 3.25},
	"bow": {"t": Vector3(0, -0.6, 0), "ar": Vector3(0.45, 0.2, 0.1), "fr": Vector3(1.0, 0, 0), "al": Vector3(0.75, 0.35, 0), "fl": Vector3(0.35, 0, 0)},
	"blaster": {"t": Vector3(-0.05, -0.3, 0), "ar": Vector3(0.55, 0.05, 0.05), "fr": Vector3(0.85, 0, 0), "al": Vector3(0.6, -0.35, 0), "fl": Vector3(1.05, 0, 0)},
	"rifle": {"t": Vector3(-0.04, -0.5, 0), "ar": Vector3(0.3, 0.1, 0.1), "fr": Vector3(0.95, 0, 0), "al": Vector3(0.85, -0.05, 0), "fl": Vector3(0.6, 0, 0)},
	"cannon": {"t": Vector3(0.04, -0.4, 0), "ar": Vector3(-0.1, 0.15, 0.2), "fr": Vector3(1.55, 0, 0), "al": Vector3(0.75, -0.1, 0), "fl": Vector3(0.7, 0, 0)},
	"throw": {"t": Vector3(-0.04, -0.65, 0), "ar": Vector3(1.6, -0.75, 0), "fr": Vector3(1.7, 0, 0), "al": Vector3(1.05, 0.45, 0), "fl": Vector3(0.35, 0, 0), "b": 3.0},
	"bomb": {"t": Vector3(-0.04, -0.4, 0), "ar": Vector3(0.7, 0.1, 0), "fr": Vector3(1.3, 0, 0), "al": Vector3(0.7, -0.3, 0), "fl": Vector3(1.3, 0, 0)},
}
## Aiming and holding up a guard.
const AIMING := {
	"bow": {"t": Vector3(0, -1.05, 0), "ar": Vector3(1.5, -0.55, 0), "fr": Vector3(2.15, 0, 0), "al": Vector3(1.52, 0.98, 0), "fl": Vector3(0.04, 0, 0)},
	"blaster": {"t": Vector3(-0.05, -0.15, 0), "ar": Vector3(1.42, 0.22, 0), "fr": Vector3(0.14, 0, 0), "al": Vector3(1.28, -0.42, 0), "fl": Vector3(0.4, 0, 0)},
	"rifle": {"t": Vector3(-0.03, -0.55, 0), "ar": Vector3(0.95, 0.4, 0.05), "fr": Vector3(0.75, 0, 0), "al": Vector3(1.42, -0.12, 0), "fl": Vector3(0.1, 0, 0)},
	"cannon": {"t": Vector3(0.08, -0.35, 0), "ar": Vector3(0.1, 0.3, 0.1), "fr": Vector3(1.45, 0, 0), "al": Vector3(1.0, -0.4, 0), "fl": Vector3(0.55, 0, 0)},
	"throw": {"t": Vector3(0.12, -0.95, 0), "ar": Vector3(2.0, -0.6, 0), "fr": Vector3(1.5, 0, 0), "al": Vector3(1.45, 0.85, 0), "fl": Vector3(0.1, 0, 0), "b": 3.3},
	"bomb": {"t": Vector3(0.15, -0.9, 0), "ar": Vector3(1.3, -1.0, 0), "fr": Vector3(1.2, 0, 0), "al": Vector3(1.4, 0.8, 0), "fl": Vector3(0.1, 0, 0)},
}
const SHIELD_UP := {"t": Vector3(-0.2, 0.3, 0), "al": Vector3(1.32, -1.2, 0), "fl": Vector3(0.5, 0, 0)}
const SHIELD_LOW := {"al": Vector3(0.62, -0.35, -0.12), "fl": Vector3(1.15, 0, 0)}
const WEAPON_UP := {"t": Vector3(-0.08, -0.12, 0), "ar": Vector3(1.05, 0.55, 0), "fr": Vector3(0.95, 0, 0), "al": Vector3(1.15, -0.5, 0), "fl": Vector3(1.0, 0, 0), "b": 3.1, "z": 1.05}

## Blows from outside: [drawn back, it lands, follow-through].
const BLOWS := {
	"cut_r": [{"t": Vector3(0.02, -1.0, 0), "ar": Vector3(1.3, -1.15, 0), "fr": Vector3(0.9, 0, 0), "b": 2.7, "al": Vector3(0.7, 0.2, -0.3)}, {"t": Vector3(-0.16, 0.15, 0), "ar": Vector3(1.4, -0.05, 0), "fr": Vector3(0.1, 0, 0), "b": 1.6}, {"t": Vector3(-0.18, 0.85, 0), "ar": Vector3(1.15, 0.95, 0), "fr": Vector3(0.4, 0, 0), "b": 1.35, "al": Vector3(-0.3, 0, -0.5)}],
	"cut_l": [{"t": Vector3(-0.05, 0.8, 0), "ar": Vector3(1.25, 1.1, 0), "fr": Vector3(1.0, 0, 0), "b": 2.6}, {"t": Vector3(-0.12, 0.0, 0), "ar": Vector3(1.45, 0.1, 0), "fr": Vector3(0.1, 0, 0), "b": 1.6}, {"t": Vector3(-0.05, -0.85, 0), "ar": Vector3(1.4, -1.05, 0), "fr": Vector3(0.2, 0, 0), "b": 1.75, "al": Vector3(0.6, 0.4, -0.5)}],
	"over": [{"t": Vector3(0.22, -0.4, 0), "ar": Vector3(2.75, -0.15, 0), "fr": Vector3(0.75, 0, 0), "b": 4.3, "al": Vector3(1.2, 0.1, 0)}, {"t": Vector3(-0.38, 0.2, 0), "ar": Vector3(1.35, 0.1, 0), "fr": Vector3(0.12, 0, 0), "b": 1.5}, {"t": Vector3(-0.58, 0.35, 0), "ar": Vector3(0.7, 0.25, 0), "fr": Vector3(0.1, 0, 0), "b": 1.3, "al": Vector3(-0.5, 0, -0.3)}],
	"stab": [{"t": Vector3(0.02, -1.0, 0), "ar": Vector3(-0.55, -0.1, 0.25), "fr": Vector3(2.0, 0, 0), "b": 1.6, "al": Vector3(1.25, 0.7, 0)}, {"t": Vector3(-0.28, 0.6, 0), "ar": Vector3(1.52, -0.45, 0), "fr": Vector3(0.02, 0, 0), "b": 1.58, "al": Vector3(-0.6, 0, -0.35), "deep": 1}, {"t": Vector3(-0.2, 0.35, 0), "ar": Vector3(1.3, -0.25, 0), "fr": Vector3(0.4, 0, 0), "b": 1.62, "deep": 0.6}],
	"smash": [{"t": Vector3(0.3, -0.12, 0), "ar": Vector3(2.7, 0.25, 0), "fr": Vector3(0.7, 0, 0), "al": Vector3(2.6, -0.3, 0), "fl": Vector3(0.75, 0, 0), "b": 4.4}, {"t": Vector3(-0.5, 0.05, 0), "ar": Vector3(1.35, 0.3, 0), "fr": Vector3(0.1, 0, 0), "al": Vector3(1.35, -0.35, 0), "fl": Vector3(0.12, 0, 0), "b": 1.75, "crouch": 0.5}, {"t": Vector3(-0.72, 0.05, 0), "ar": Vector3(0.95, 0.3, 0), "fr": Vector3(0.1, 0, 0), "al": Vector3(0.95, -0.35, 0), "fl": Vector3(0.1, 0, 0), "b": 1.5, "crouch": 0.9}],
	"side": [{"t": Vector3(0.0, -1.2, 0), "ar": Vector3(1.15, -0.75, 0), "fr": Vector3(0.7, 0, 0), "al": Vector3(1.3, -1.0, 0), "fl": Vector3(0.6, 0, 0), "b": 2.3}, {"t": Vector3(-0.18, 0.15, 0), "ar": Vector3(1.35, 0.15, 0), "fr": Vector3(0.1, 0, 0), "al": Vector3(1.35, -0.4, 0), "fl": Vector3(0.15, 0, 0), "b": 1.55}, {"t": Vector3(-0.2, 1.1, 0), "ar": Vector3(1.2, 0.8, 0), "fr": Vector3(0.3, 0, 0), "al": Vector3(1.0, 0.2, 0), "fl": Vector3(0.6, 0, 0), "b": 1.5}],
	"rise": [{"t": Vector3(-0.45, -0.7, 0), "ar": Vector3(0.1, -0.5, 0), "fr": Vector3(0.2, 0, 0), "al": Vector3(0.6, -0.6, 0), "b": 0.35, "crouch": 0.7}, {"t": Vector3(-0.05, 0.2, 0), "ar": Vector3(1.45, 0.05, 0), "fr": Vector3(0.12, 0, 0), "al": Vector3(1.35, -0.4, 0), "b": 1.8}, {"t": Vector3(0.25, 0.6, 0), "ar": Vector3(2.6, 0.3, 0), "fr": Vector3(0.2, 0, 0), "al": Vector3(2.3, -0.3, 0), "b": 3.3}],
	"spin": [{"t": Vector3(-0.1, -0.9, 0), "ar": Vector3(1.35, -1.0, 0), "fr": Vector3(0.4, 0, 0), "b": 1.7, "spin": -0.5}, {"t": Vector3(-0.15, -0.2, 0), "ar": Vector3(1.5, -0.6, 0), "fr": Vector3(0.05, 0, 0), "b": 1.6, "spin": 5.2}, {"t": Vector3(-0.15, 0.5, 0), "ar": Vector3(1.35, 0.3, 0), "fr": Vector3(0.2, 0, 0), "b": 1.5, "spin": 6.283}],
	"low": [{"t": Vector3(-0.45, -1.0, 0), "ar": Vector3(0.75, -1.2, 0), "fr": Vector3(0.5, 0, 0), "b": 2.0, "crouch": 1}, {"t": Vector3(-0.7, 0.1, 0), "ar": Vector3(0.9, 0, 0), "fr": Vector3(0.05, 0, 0), "b": 1.95, "crouch": 1}, {"t": Vector3(-0.55, 0.95, 0), "ar": Vector3(0.8, 1.0, 0), "fr": Vector3(0.2, 0, 0), "b": 1.9, "crouch": 1}],
	"reap": [{"t": Vector3(-0.35, -0.9, 0), "ar": Vector3(-0.35, -0.3, 0.45), "fr": Vector3(1.7, 0, 0), "al": Vector3(1.2, 0.5, 0), "fl": Vector3(0.7, 0, 0), "b": 1.9, "crouch": 0.7}, {"t": Vector3(-0.4, 0.75, 0), "ar": Vector3(1.6, -0.3, 0), "fr": Vector3(0.05, 0, 0), "al": Vector3(-0.9, 0, -0.5), "b": 1.6, "deep": 1.6}, {"t": Vector3(-0.3, 0.9, 0), "ar": Vector3(1.35, 0.7, 0), "fr": Vector3(0.2, 0, 0), "al": Vector3(-0.6, 0, -0.6), "b": 1.4, "deep": 1.2}],
	"cleave": [{"t": Vector3(0.25, -0.85, 0.1), "ar": Vector3(2.7, -0.55, 0.1), "fr": Vector3(0.95, 0, 0), "al": Vector3(2.35, -0.85, 0), "fl": Vector3(0.8, 0, 0), "b": 4.5}, {"t": Vector3(-0.45, 0.25, 0), "ar": Vector3(1.4, 0.2, 0), "fr": Vector3(0.1, 0, 0), "al": Vector3(1.35, -0.4, 0), "fl": Vector3(0.12, 0, 0), "b": 1.6, "deep": 0.9}, {"t": Vector3(-0.75, 0.8, 0), "ar": Vector3(0.6, 0.75, 0), "fr": Vector3(0.1, 0, 0), "al": Vector3(0.7, 0.2, 0), "fl": Vector3(0.3, 0, 0), "b": 1.2, "crouch": 0.5, "deep": 0.8}],
	"impale": [{"t": Vector3(-0.05, -1.2, 0), "ar": Vector3(-0.8, -0.1, 0.25), "fr": Vector3(1.9, 0, 0), "al": Vector3(1.0, -0.6, 0), "fl": Vector3(0.9, 0, 0), "b": 1.62, "crouch": 0.45}, {"t": Vector3(-0.42, 0.65, 0), "ar": Vector3(1.58, -0.5, 0), "fr": Vector3(0.0, 0, 0), "al": Vector3(1.1, -0.5, 0), "fl": Vector3(0.3, 0, 0), "b": 1.57, "deep": 1.7}, {"t": Vector3(-0.35, 0.5, 0), "ar": Vector3(1.45, -0.35, 0), "fr": Vector3(0.15, 0, 0), "al": Vector3(1.0, -0.4, 0), "fl": Vector3(0.5, 0, 0), "b": 1.6, "deep": 1.4}],
	"quake": [{"t": Vector3(0.42, 0.0, 0), "ar": Vector3(3.0, 0.3, 0), "fr": Vector3(0.6, 0, 0), "al": Vector3(3.0, -0.3, 0), "fl": Vector3(0.6, 0, 0), "b": 4.75}, {"t": Vector3(-0.7, 0.0, 0), "ar": Vector3(1.2, 0.3, 0), "fr": Vector3(0.05, 0, 0), "al": Vector3(1.2, -0.35, 0), "fl": Vector3(0.05, 0, 0), "b": 1.45, "crouch": 1.0, "deep": 0.5}, {"t": Vector3(-0.85, 0.0, 0), "ar": Vector3(0.9, 0.3, 0), "fr": Vector3(0.05, 0, 0), "al": Vector3(0.9, -0.35, 0), "fl": Vector3(0.05, 0, 0), "b": 1.3, "crouch": 1.2, "deep": 0.5}],
	"jab_r": [{"t": Vector3(-0.05, -0.8, 0), "ar": Vector3(0.1, -0.2, 0.15), "fr": Vector3(2.2, 0, 0)}, {"t": Vector3(-0.22, 0.55, 0), "ar": Vector3(1.55, -0.35, 0), "fr": Vector3(0.03, 0, 0)}, {"t": Vector3(-0.15, 0.2, 0), "ar": Vector3(1.1, -0.2, 0), "fr": Vector3(1.1, 0, 0)}],
	"jab_l": [{"t": Vector3(-0.05, 0.3, 0), "al": Vector3(0.2, 0.2, -0.15), "fl": Vector3(2.2, 0, 0)}, {"t": Vector3(-0.2, -0.75, 0), "al": Vector3(1.55, 0.6, 0), "fl": Vector3(0.03, 0, 0)}, {"t": Vector3(-0.12, -0.5, 0), "al": Vector3(1.1, 0.3, 0), "fl": Vector3(1.1, 0, 0)}],
	"hook": [{"t": Vector3(-0.35, -0.9, 0), "ar": Vector3(-0.1, -0.3, 0.2), "fr": Vector3(1.5, 0, 0), "crouch": 0.6}, {"t": Vector3(0.05, 0.6, 0), "ar": Vector3(1.4, 0.1, 0), "fr": Vector3(1.5, 0, 0)}, {"t": Vector3(0.2, 0.9, 0), "ar": Vector3(2.4, 0.3, 0), "fr": Vector3(1.1, 0, 0)}],
	"throw": [{"t": Vector3(0.18, -1.05, 0), "ar": Vector3(2.5, -0.6, 0), "fr": Vector3(1.4, 0, 0), "al": Vector3(1.5, 0.9, 0), "b": 3.8}, {"t": Vector3(-0.3, 0.4, 0), "ar": Vector3(1.8, -0.25, 0), "fr": Vector3(0.1, 0, 0), "al": Vector3(0.2, 0, -0.4), "b": 1.7}, {"t": Vector3(-0.55, 0.85, 0), "ar": Vector3(0.5, 0.5, 0), "fr": Vector3(0.2, 0, 0), "al": Vector3(-0.6, 0, -0.4), "b": 1.0}],
}
## The same in the own hand: [where the hand goes, how the wrist turns] for each of the three.
const OWN := {
	"cut_r": [[Vector3(0.1, 0.12, 0.08), Vector3(0.3, -0.75, -0.5)], [Vector3(-0.24, 0.07, -0.2), Vector3(-0.85, 0.35, 0.75)], [Vector3(-0.52, -0.05, -0.02), Vector3(-1.0, 1.35, 1.2)]],
	"cut_l": [[Vector3(-0.44, 0.1, -0.04), Vector3(-0.4, 1.35, 1.0)], [Vector3(-0.16, 0.08, -0.22), Vector3(-0.9, 0.15, -0.2)], [Vector3(0.16, 0.0, 0.0), Vector3(-0.7, -0.95, -1.05)]],
	"over": [[Vector3(-0.06, 0.26, 0.12), Vector3(0.75, 0.05, 0.05)], [Vector3(-0.2, 0.04, -0.26), Vector3(-1.15, 0.2, 0.2)], [Vector3(-0.22, -0.2, -0.14), Vector3(-1.8, 0.25, 0.25)]],
	"stab": [[Vector3(0.05, 0.04, 0.2), Vector3(-0.35, -0.2, 0.1)], [Vector3(-0.2, 0.1, -0.44), Vector3(-0.74, 0.0, 0.1)], [Vector3(-0.12, 0.06, -0.16), Vector3(-0.6, 0.0, 0.1)]],
	"smash": [[Vector3(-0.26, 0.34, 0.12), Vector3(0.95, 0.0, 0.0)], [Vector3(-0.3, 0.02, -0.3), Vector3(-1.25, 0.05, 0.1)], [Vector3(-0.3, -0.28, -0.16), Vector3(-1.9, 0.05, 0.1)]],
	"side": [[Vector3(0.14, 0.05, 0.1), Vector3(-0.2, -1.2, -0.7)], [Vector3(-0.28, 0.06, -0.26), Vector3(-1.0, 0.2, 0.8)], [Vector3(-0.62, 0.0, 0.0), Vector3(-1.1, 1.5, 1.1)]],
	"rise": [[Vector3(0.05, -0.3, 0.04), Vector3(-2.0, -0.2, -0.4)], [Vector3(-0.2, 0.05, -0.28), Vector3(-0.85, 0.2, 0.1)], [Vector3(-0.2, 0.34, 0.0), Vector3(0.5, 0.3, 0.2)]],
	"spin": [[Vector3(0.2, 0.0, 0.1), Vector3(-0.6, -1.3, -1.0)], [Vector3(-0.22, 0.06, -0.24), Vector3(-1.0, 0.1, 1.0)], [Vector3(-0.66, 0.0, 0.05), Vector3(-1.0, 1.6, 1.3)]],
	"low": [[Vector3(0.12, -0.1, 0.05), Vector3(-1.1, -1.0, -0.9)], [Vector3(-0.24, -0.1, -0.24), Vector3(-1.4, 0.2, 0.9)], [Vector3(-0.56, -0.14, 0.0), Vector3(-1.4, 1.2, 1.2)]],
	"reap": [[Vector3(0.14, -0.12, 0.2), Vector3(-0.6, -0.9, -0.7)], [Vector3(-0.24, 0.1, -0.5), Vector3(-0.8, 0.1, 0.3)], [Vector3(-0.5, 0.08, -0.3), Vector3(-0.8, 1.0, 0.9)]],
	"cleave": [[Vector3(0.04, 0.32, 0.12), Vector3(0.9, -0.4, -0.35)], [Vector3(-0.26, 0.04, -0.28), Vector3(-1.15, 0.2, 0.4)], [Vector3(-0.5, -0.26, -0.1), Vector3(-1.8, 0.8, 0.8)]],
	"impale": [[Vector3(0.06, 0.05, 0.3), Vector3(-0.45, -0.15, 0.1)], [Vector3(-0.22, 0.12, -0.58), Vector3(-0.72, 0.0, 0.1)], [Vector3(-0.2, 0.1, -0.44), Vector3(-0.68, 0.0, 0.1)]],
	"quake": [[Vector3(-0.1, 0.2, 0.0), Vector3(0.75, 0.1, 0.1)], [Vector3(-0.3, -0.08, -0.34), Vector3(-1.5, 0.05, 0.1)], [Vector3(-0.3, -0.34, -0.2), Vector3(-1.95, 0.05, 0.1)]],
	"jab_r": [[Vector3(0.04, -0.02, 0.16), V], [Vector3(-0.26, 0.16, -0.42), Vector3(-0.35, 0.35, 0)], [Vector3(-0.1, 0.05, -0.1), V]],
	"jab_l": [[Vector3(0.06, 0.0, 0.1), V], [Vector3(-0.3, 0.12, -0.36), Vector3(-0.2, 0.6, 0.4)], [Vector3(-0.1, 0.03, -0.1), V]],
	"hook": [[Vector3(0.08, -0.2, 0.12), Vector3(-0.3, 0, 0)], [Vector3(-0.3, 0.14, -0.34), Vector3(0.2, 0.6, 0)], [Vector3(-0.3, 0.32, -0.12), Vector3(0.5, 0.6, 0)]],
	"throw": [[Vector3(0.06, 0.3, 0.26), Vector3(0.9, 0.0, 0.0)], [Vector3(-0.22, 0.12, -0.42), Vector3(-1.1, 0.1, 0.0)], [Vector3(-0.24, -0.26, -0.1), Vector3(-1.8, 0.2, 0.2)]],
}
## Which blows a weapon strikes: three in a row, then out of a run, out of a jump, crouching. Seconds a blow takes in all.
const ROWS := {
	"fist": ["jab_l", "jab_r", "hook", "jab_r", "smash", "low", 0.34],
	"dagger": ["stab", "cut_l", "spin", "stab", "over", "low", 0.32],
	"sword": ["cut_r", "cut_l", "over", "stab", "smash", "low", 0.46],
	"axe": ["over", "cut_l", "spin", "side", "smash", "low", 0.6],
	"spear": ["stab", "side", "stab", "stab", "smash", "low", 0.52],
	"hammer": ["side", "rise", "smash", "side", "smash", "low", 0.85],
	"throw": ["cut_r", "cut_l", "over", "stab", "over", "low", 0.42],
}
## The heavy blow of each: which one, and how long it takes once it is let go.
const HARD := {"dagger": ["reap", 0.5], "sword": ["spin", 0.62], "axe": ["cleave", 0.75], "spear": ["impale", 0.65], "hammer": ["quake", 0.95]}
static func row(kind: String) -> Array: return ROWS.get(kind, ["over", "over", "over", "stab", "smash", "low", 0.32])
static func blow(kind: String, move: int) -> String:
	if move == Arms.THROW: return "throw"
	if move == Arms.HEAVY: return HARD.get(kind, HARD.sword)[0]
	return row(kind)[clampi(move, Arms.ONE, Arms.SWEEP) - 1]
static func long(kind: String, move: int) -> float:
	match move:
		Arms.THROW: return 0.42
		Arms.HEAVY: return HARD.get(kind, HARD.sword)[1]
		Arms.SHOOT: return {"cannon": 0.7, "rifle": 0.5, "bow": 0.35}.get(kind, 0.2)
		Arms.DODGE: return 0.42
		Arms.RELOAD: return 9.0
		Arms.HURT: return 0.35
		Arms.BROKEN: return Arms.BROKEN_FOR
		Arms.CHEER: return 2.4
	return row(kind)[6]
static func wind(kind: String, move: int) -> float: return 0.12 if move == Arms.THROW else float(Arms.STYLES.get(kind, Arms.TOOL).wind)

## Where in the three poses a blow is after t seconds: [which one, share of the way to the next, how much of it at all].
static func moment(kind: String, move: int, t: float) -> Array:
	var w := wind(kind, move)
	var end := long(kind, move)
	var back := w * 0.6
	if t < back: return [0, 0.0, smoothstep(0.0, 1.0, t / back) if move != Arms.HEAVY else 1.0] # a heavy one is drawn back already
	if t < w: return [0, pow((t - back) / (w - back), 1.4), 1.0]
	var follow := minf(w + 0.1, end)
	if t < follow: return [1, 1.0 - pow(1.0 - (t - w) / (follow - w), 2.0), 1.0]
	return [2, 0.0, 1.0 - smoothstep(0.0, 1.0, clampf((t - follow) / maxf(end - follow, 0.05), 0.0, 1.0))]

## The own hand: [where it goes, how the wrist turns].
static func own(kind: String, move: int, t: float) -> Array:
	var m := moment(kind, move, t)
	var o: Array = OWN[blow(kind, move)]
	var a: Array = o[m[0]]
	var b: Array = o[mini(m[0] + 1, 2)]
	return [(a[0] as Vector3).lerp(b[0], m[1]) * m[2], (a[1] as Vector3).lerp(b[1], m[1]) * m[2]]

# ------------------------------------------------------------------ from outside
## Lays stance, guard, aim and blow over the angles p of somebody who stands, walks or runs.
## f: {"kind", "off" (has a shield), "ready", "guard", "aim" (0 to 1), "move", "t", "kick"}, pitch: how high they look, still: 1 standing, 0 running.
## Returns [weapon's turn in the fist, turn of the whole body, how low they crouch].
static func pose(p: PackedVector3Array, f: Dictionary, pitch: float, still: float) -> Array:
	var kind: String = f.kind
	var weapon := -INF
	var roll := 0.0
	var spin := 0.0
	var low := 0.0
	var st: Dictionary = STANCE.get(kind, STANCE.fist)
	var on: float = f.ready
	var walk := clampf(still + 0.35, 0.0, 1.0)
	if on > 0.001:
		_mix(p, st, on * walk)
		_mix(p, LOW if st.has("low") else LEGS, on * still * (0.8 if st.has("low") else 1.0))
		low = 0.0
		weapon = float(st.get("b", -INF)) # a barrel or a bomb simply follows the arm
		if f.off: _mix(p, SHIELD_LOW, on * walk)
	var aim: float = f.aim
	if aim > 0.001 and AIMING.has(kind):
		_mix(p, AIMING[kind], aim)
		_mix(p, LEGS, aim * still * 0.6)
		var up := pitch * aim
		p[Figure.ARM_R].x += up
		p[Figure.ARM_L].x += up
		if AIMING[kind].has("b"): weapon = AIMING[kind].b
	elif aim > 0.001 and HARD.has(kind): # a heavy blow is coming
		var o: Dictionary = BLOWS[HARD[kind][0]][0]
		_mix(p, o, aim)
		_mix(p, LEGS, aim * still)
		weapon = lerpf(weapon if weapon > -9 else 2.2, o.get("b", 2.2), aim)
		low = float(o.get("crouch", 0.0)) * aim
	var guard: float = f.guard
	if guard > 0.001:
		var g: Dictionary = SHIELD_UP if f.off else WEAPON_UP
		_mix(p, g, guard)
		_mix(p, LEGS, guard * still)
		p[Figure.ARM_L].x += pitch * 0.5 * guard
		if g.has("b"):
			weapon = lerpf(weapon if weapon > -9 else 2.2, g.b, guard)
			roll = float(g.z) * guard
	var kick: float = f.get("kick", 0.0) # a shot pushes back
	if kick > 0.0:
		p[Figure.ARM_R].x += 0.14 * kick
		p[Figure.ARM_L].x += 0.07 * kick
		p[Figure.TORSO].x += 0.12 * kick
	var move: int = f.move
	var t: float = f.t
	if move == Arms.NONE or t > long(kind, move): return [weapon, spin, low, roll]
	if Arms.strikes(move) or move == Arms.THROW:
		var m := moment(kind, move, t)
		var o: Array = BLOWS[blow(kind, move)]
		var a: Dictionary = o[m[0]]
		var b: Dictionary = o[mini(m[0] + 1, 2)]
		for k in NAMES:
			if not a.has(k) and not b.has(k): continue
			var i: int = NAMES[k]
			var to: Vector3 = (a.get(k, p[i]) as Vector3).lerp(b.get(k, p[i]), m[1])
			p[i] = p[i].lerp(to, m[2])
		p[Figure.ARM_R].x += pitch * 0.8 * m[2]
		if f.off and guard < 0.5 and blow(kind, move) in ["side", "smash", "rise"]: _mix(p, SHIELD_LOW, m[2] * 0.7)
		var rest := weapon if weapon > -9 else 2.2
		if st.has("b"): weapon = lerpf(rest, lerpf(a.get("b", rest), b.get("b", rest), m[1]), m[2])
		spin = lerpf(a.get("spin", 0.0), b.get("spin", 0.0), m[1])
		if m[0] < 2: spin *= m[2]
		elif a.has("spin"): spin = 0.0 # all the way round is where it began
		low = maxf(low, lerpf(a.get("crouch", 0.0), b.get("crouch", 0.0), m[1]) * m[2])
		var deep: float = lerpf(a.get("deep", 0.0), b.get("deep", 0.0), m[1]) * m[2] * still * (1.0 if move in [Arms.LUNGE, Arms.HEAVY] or kind == "spear" else 0.6)
		if deep > 0.0: _mix(p, DEEP, deep)
		return [weapon, spin, low, roll]
	var k := t / long(kind, move)
	match move:
		Arms.DODGE:
			var q := sin(minf(k * 1.25, 1.0) * PI)
			low = q
			_mix(p, {"t": Vector3(-0.55, 0.2, 0), "ar": Vector3(0.9, 0.3, 0.2), "fr": Vector3(1.6, 0, 0), "al": Vector3(0.9, -0.3, -0.2), "fl": Vector3(1.6, 0, 0)}, q * 0.85)
		Arms.RELOAD:
			var q := minf(t * 6.0, 1.0)
			_mix(p, {"t": Vector3(-0.12, -0.2, 0), "ar": Vector3(0.75, 0.25, 0), "fr": Vector3(1.15, 0, 0), "al": Vector3(0.62 + sin(t * 7.0) * 0.3, -0.7, 0), "fl": Vector3(1.25 + cos(t * 7.0) * 0.35, 0, 0)}, q)
			p[Figure.HEAD].x -= 0.35 * q
		Arms.HURT:
			var q := sin(minf(k * 1.6, 1.0) * PI) * (1.0 - k)
			p[Figure.TORSO] += Vector3(0.35, 0.3, 0) * q
			p[Figure.HEAD].x += 0.3 * q
		Arms.BROKEN:
			var q := minf(k * 9.0, 1.0) * (1.0 - smoothstep(0.75, 1.0, k))
			_mix(p, {"t": Vector3(-0.35 + sin(t * 9.0) * 0.08, sin(t * 6.0) * 0.12, 0.08), "ar": Vector3(0.25, -0.35, 0.3), "fr": Vector3(0.3, 0, 0), "al": Vector3(0.25, 0.35, -0.3), "fl": Vector3(0.3, 0, 0), "ll": Vector3(0.55, 0, -0.12), "sl": Vector3(-0.8, 0, 0), "lr": Vector3(0.1, 0, 0.14), "sr": Vector3(-0.7, 0, 0)}, q)
			p[Figure.HEAD] += Vector3(-0.4, sin(t * 5.0) * 0.25, 0) * q
			if st.has("b"): weapon = lerpf(weapon if weapon > -9 else 2.2, 0.4, q)
		Arms.CHEER:
			var q := minf(k * 8.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, k))
			_mix(p, {"t": Vector3(0.18, 0, 0), "ar": Vector3(2.75 + sin(t * 11.0) * 0.18, 0, 0.2), "fr": Vector3(0.25, 0, 0), "al": Vector3(2.4 + sin(t * 11.0 + 0.6) * 0.18, 0, -0.45), "fl": Vector3(0.5, 0, 0)}, q)
			if st.has("b"): weapon = lerpf(weapon if weapon > -9 else 2.2, 3.1, q)
	return [weapon, spin, low, roll]

static func _mix(p: PackedVector3Array, o: Dictionary, k: float) -> void:
	for n in o:
		if NAMES.has(n): p[NAMES[n]] = p[NAMES[n]].lerp(o[n], k)
