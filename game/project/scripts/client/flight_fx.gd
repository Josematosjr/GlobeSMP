class_name FlightFx
extends Node3D
var p
var warp := 0.0
var heat := 0.0
func setup(player) -> void: p = player
func step(_dt: float) -> void: pass
func dust(_id: String, _b: int, _at: Array, _up: float, _dt: float) -> void: pass
func sound(_dt: float, _on: bool) -> void: pass
