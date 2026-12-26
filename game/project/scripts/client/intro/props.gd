extends RefCounted
## Things built from chunky pieces: the escape pod outside and in, small ships, the station.

const Forge := preload("res://scripts/client/intro/forge.gd")
const GREY := Color(0.62, 0.6, 0.62)
const PALE := Color(0.76, 0.74, 0.74)
const DARK := Color(0.2, 0.19, 0.23)
const COAL := Color(0.1, 0.095, 0.12)
const AMBER := Color(1.0, 0.55, 0.16)
const BLUE := Color(0.3, 0.7, 1.0)

## The last pod. Stands on its engines; nose is +Y, door faces +Z. About 5.4 m tall.
static func pod(door := true) -> ArrayMesh:
	var f := Forge.new()
	f.hull([[0.55, 1.75, 1.75], [0.8, 2.05, 2.05], [2.1, 1.98, 1.98], [3.6, 1.55, 1.55], [4.6, 1.05, 1.05], [5.1, 0.6, 0.6]], 8, PALE)
	f.hull([[0.2, 1.3, 1.3], [0.56, 1.7, 1.7]], 8, DARK)
	for i in 8:
		var a := TAU * i / 8.0
		f.at = Transform3D(Basis(Vector3.UP, -a + PI / 2), Vector3.ZERO)
		# upright ribs that follow the taper
		f.box(Vector3(0.3, 1.5, 0.28), Vector3(0, 1.45, 2.0), GREY if i % 2 else PALE, {"b": 0.06})
		f.box(Vector3(0.28, 1.65, 0.26), Vector3(0, 2.9, 1.76), GREY, {"b": 0.06, "rot": Vector3(-0.29, 0, 0)})
		f.box(Vector3(0.24, 1.15, 0.24), Vector3(0, 4.1, 1.27), PALE, {"b": 0.05, "rot": Vector3(-0.47, 0, 0)})
		f.box(Vector3(0.85, 0.16, 0.2), Vector3(0, 0.82, 2.02), DARK, {"b": 0.04})
		if i % 2 == 0:
			f.box(Vector3(0.6, 0.95, 0.75), Vector3(0, 0.42, 2.1), GREY, {"b": 0.09, "top": Vector2(0.8, 0.55)})
			f.box(Vector3(0.8, 0.2, 1.1), Vector3(0, 0.1, 2.25), DARK, {"b": 0.06})
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		f.at = Transform3D(Basis(Vector3.UP, -a + PI / 2), Vector3.ZERO)
		var front := i == 1 or i == 2
		if not front:
			f.box(Vector3(0.95, 0.14, 0.1), Vector3(0, 1.05, 1.93), AMBER, {"glow": 2.6, "b": 0.02})
			f.box(Vector3(0.9, 0.7, 0.12), Vector3(0, 1.75, 1.88), PALE.darkened(0.12), {"b": 0.05})
			f.box(Vector3(0.6, 0.12, 0.05), Vector3(0, 1.75, 1.95), DARK, {"b": 0.01})
		f.box(Vector3(0.62, 0.75, 0.1), Vector3(0, 3.02, 1.62), COAL, {"b": 0.04, "gloss": 0.8, "rot": Vector3(-0.29, 0, 0)})
		f.box(Vector3(0.44, 0.05, 0.05), Vector3(0, 3.28, 1.6), BLUE, {"glow": 1.6, "b": 0.0, "rot": Vector3(-0.29, 0, 0)})
		f.box(Vector3(0.4, 0.5, 0.1), Vector3(0, 4.15, 1.17), COAL, {"b": 0.04, "gloss": 0.8, "rot": Vector3(-0.47, 0, 0)})
	f.at = Transform3D.IDENTITY
	f.hull([[5.05, 0.62, 0.62], [5.3, 0.5, 0.5], [5.42, 0.25, 0.25]], 8, DARK)
	f.box(Vector3(0.1, 0.5, 0.1), Vector3(0.2, 5.6, 0), GREY)
	if door: # door frame with a cold blue light inside
		f.box(Vector3(1.7, 2.5, 0.5), Vector3(0, 1.75, 1.78), GREY, {"b": 0.12, "top": Vector2(0.82, 0.8)})
		f.box(Vector3(1.1, 2.0, 0.1), Vector3(0, 1.65, 2.02), COAL, {"b": 0.03})
		for s in [-1, 1]:
			f.box(Vector3(0.07, 1.8, 0.08), Vector3(s * 0.58, 1.65, 2.07), BLUE, {"glow": 2.4, "b": 0.0})
			f.box(Vector3(0.45, 0.16, 0.25), Vector3(s * 1.05, 0.72, 2.05), AMBER, {"glow": 2.8, "b": 0.03})
		f.box(Vector3(1.5, 0.16, 1.1), Vector3(0, 0.5, 2.35), DARK, {"b": 0.04})
		f.box(Vector3(1.4, 0.14, 0.9), Vector3(0, 0.22, 3.0), DARK, {"b": 0.04})
	for s in [-1, 1]:
		f.at = Transform3D(Basis(), Vector3(s * 0.72, 0, 0))
		f.hull([[-0.35, 0.62, 0.62], [0.05, 0.5, 0.5], [0.3, 0.42, 0.42]], 8, DARK)
		f.hull([[-0.37, 0.5, 0.5], [-0.33, 0.5, 0.5]], 8, Color(0.55, 0.85, 1.0), {"glow": 3.0})
	return f.mesh()

## The single sliding door panel.
static func pod_door() -> ArrayMesh:
	var f := Forge.new()
	f.box(Vector3(1.12, 2.02, 0.12), Vector3.ZERO, PALE, {"b": 0.05})
	f.box(Vector3(0.7, 0.62, 0.06), Vector3(0, 0.45, 0.06), Color(0.25, 0.5, 0.65), {"b": 0.02, "gloss": 0.85, "glow": 0.5})
	f.box(Vector3(0.9, 0.08, 0.05), Vector3(0, -0.15, 0.07), AMBER, {"glow": 2.0, "b": 0.0})
	f.box(Vector3(0.8, 0.5, 0.05), Vector3(0, -0.6, 0.06), GREY, {"b": 0.03})
	return f.mesh()

## Inside the pod: a wide slanted window ahead (-Z), padded frame, amber lamps. The seat is at the origin.
static func cabin(wide := 1.0, seat := true) -> ArrayMesh:
	var f := Forge.new()
	var g := Color(0.3, 0.27, 0.3)
	var w := 1.25 * wide
	# the window sits between these: bottom sill, top beam and two slanted posts
	f.box(Vector3(w * 2 + 1.6, 0.34, 0.5), Vector3(0, 0.42, -1.2), g, {"b": 0.07})
	f.box(Vector3(w * 2 + 1.0, 0.12, 0.62), Vector3(0, 0.62, -1.16), g.lightened(0.1), {"b": 0.04})
	f.box(Vector3(w * 2 + 1.0, 0.34, 0.5), Vector3(0, 2.02, -0.95), g, {"b": 0.07})
	for s in [-1, 1]:
		f.box(Vector3(0.24, 1.6, 0.34), Vector3(s * (w - 0.02), 1.24, -1.08), g.lightened(0.06), {"b": 0.06, "rot": Vector3(0.12, 0, s * 0.17)})
		f.box(Vector3(0.9, 1.9, 0.3), Vector3(s * (w + 0.52), 1.2, -0.98), g.darkened(0.25), {"b": 0.06, "rot": Vector3(0, s * -0.35, 0)})
		if seat: f.box(Vector3(0.12, 0.44, 0.08), Vector3(s * (w + 0.4), 1.55, -0.84), AMBER, {"glow": 2.0, "b": 0.02, "rot": Vector3(0, s * -0.35, 0)})
		f.box(Vector3(0.5, 0.07, 0.08), Vector3(s * w * 0.55, 0.7, -0.88), AMBER, {"glow": 2.2, "b": 0.01})
		f.box(Vector3(0.3, 2.6, 3.0), Vector3(s * (w + 0.95), 1.2, 0.6), g.darkened(0.35), {"b": 0.06})
		for z in [0.0, 0.9]:
			f.box(Vector3(0.14, 0.5, 0.55), Vector3(s * (w + 0.8), 1.4, z), g.darkened(0.1), {"b": 0.05})
			if seat: f.box(Vector3(0.05, 0.08, 0.4), Vector3(s * (w + 0.72), 1.75, z), AMBER, {"glow": 1.4, "b": 0.0})
	f.box(Vector3(w * 2 + 2.2, 0.3, 3.2), Vector3(0, 2.35, 0.5), g.darkened(0.35), {"b": 0.06})
	f.box(Vector3(w * 2 + 2.2, 0.2, 3.2), Vector3(0, -0.1, 0.5), g.darkened(0.4), {"b": 0.04})
	f.box(Vector3(w * 2 + 2.2, 2.6, 0.2), Vector3(0, 1.2, 2.1), g.darkened(0.45), {"b": 0.04})
	# console under the window
	f.box(Vector3(1.5, 0.1, 0.42), Vector3(0, 0.6, -0.72), DARK, {"b": 0.03, "rot": Vector3(0.35, 0, 0)})
	for i in 7: f.box(Vector3(0.12, 0.03, 0.08), Vector3(-0.54 + i * 0.18, 0.66, -0.7), [AMBER, BLUE, AMBER, Color(1, 0.25, 0.15)][i % 4], {"glow": 1.6, "b": 0.0, "rot": Vector3(0.35, 0, 0)})
	if not seat: return f.mesh()
	f.box(Vector3(0.62, 0.95, 0.16), Vector3(0, 0.78, 0.42), DARK, {"b": 0.05, "rot": Vector3(0.14, 0, 0)})
	f.box(Vector3(0.6, 0.16, 0.56), Vector3(0, 0.38, 0.1), DARK, {"b": 0.05})
	for s in [-1, 1]: f.box(Vector3(0.12, 0.12, 0.5), Vector3(s * 0.38, 0.62, 0.1), g, {"b": 0.03})
	return f.mesh()

## A chunky freighter or shuttle, nose toward -Z, about 10 m long.
static func ship(seed_: int) -> ArrayMesh:
	var f := Forge.new()
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var wide := r.randf_range(1.2, 2.2)
	f.box(Vector3(wide * 1.5, 1.3, 7.5), Vector3.ZERO, GREY, {"b": 0.12})
	f.box(Vector3(wide * 1.0, 0.9, 2.2), Vector3(0, 0.1, -4.6), PALE, {"b": 0.14, "top": Vector2(0.8, 0.8)})
	f.box(Vector3(wide * 0.8, 0.7, 2.0), Vector3(0, 0.95, -2.3), PALE, {"b": 0.1, "top": Vector2(0.75, 0.7)})
	f.box(Vector3(wide * 0.66, 0.25, 0.1), Vector3(0, 1.0, -3.3), AMBER, {"glow": 2.0, "b": 0.0})
	for s in [-1, 1]:
		f.box(Vector3(0.9, 1.1, 5.0), Vector3(s * wide, -0.1, 1.0), PALE.darkened(0.15), {"b": 0.12})
		f.box(Vector3(0.95, 0.2, 1.4), Vector3(s * wide, 0.35, 1.6), AMBER.darkened(0.15), {"b": 0.03})
		f.box(Vector3(0.7, 0.8, 0.6), Vector3(s * wide, -0.1, 3.7), DARK, {"b": 0.08})
		f.box(Vector3(0.5, 0.55, 0.1), Vector3(s * wide, -0.1, 4.0), BLUE, {"glow": 3.0, "b": 0.0})
		for z in 4: f.box(Vector3(0.06, 0.2, 0.4), Vector3(s * (wide + 0.46), 0.05, -0.8 + z * 0.9), AMBER, {"glow": 1.8, "b": 0.0})
	for z in 3: f.box(Vector3(wide, 0.7, 1.1), Vector3(0, 0.9, 0.2 + z * 1.25), Color(0.85, 0.42, 0.12) if r.randf() > 0.5 else DARK, {"b": 0.08})
	return f.mesh()
