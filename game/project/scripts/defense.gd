class_name Defense
extends RefCounted
## Numbers of the territorial defense, for both sides. What the devices do: server/part_defense.gd.
## They buy time and tell their people. They never make land invincible: few shots, a warning first, and they can be shot down.

const WAKE := 48.0 ## a device sleeps unless somebody is this near
const PER_PLOT := 12 ## turrets and sensors on one plot of 64 by 64
const TURRETS := 4 ## of these, turrets
const WALLS := 256 ## barriers on one plot
const TURRET := "auto_turret"
const SENSOR := "sensor_beacon"
const BARRIER := "energy_barrier"

const RANGE := 24.0 ## of a turret
const SENSES := 32.0 ## of a sensor
const HIT := 2.0 ## harm to a person; creatures get what turret_bolt has in combat.json
const AT_ONCE := 2 ## turrets that shoot at the same one
const PAUSE := 1.0 ## seconds between two shots
const SPREAD := 0.022 ## how badly it aims, in radians
const SPEED := 70.0
const WARNING := 8.0 ## seconds between the warning and the first shot at a person
const MAX_AMMO := 150
const CELLS := {"energy_cell": 12, "fuel_cell": 30, "helion_cell": 120} ## item -> shots

const HP := {TURRET: 60.0, SENSOR: 30.0, BARRIER: 40.0}
const OUT := 120.0 ## seconds a shot-down turret or sensor is out of order
const DOWN := 20.0 ## and a barrier
const CALM := 20.0 ## seconds without a hit until a device mends itself
const MENDS := 1.0 ## health a second
const PULSE := 5.0

const EYE := 1.38 ## how high the barrel is above the floor
const MUZZLE := 0.95 ## how far in front of the middle a shot starts

enum {READY, EMPTY, BROKEN, JAMMED} ## how a device is
const STATE := ["Ready", "No shots left", "Out of order", "Jammed"]

static func aim(way: Vector3) -> Vector2: return Vector2(atan2(way.x, way.z), atan2(way.y, Vector2(way.x, way.z).length())) ## how the head has to turn: yaw, pitch
