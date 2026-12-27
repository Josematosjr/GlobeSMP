shader_type spatial;
render_mode unshaded, shadows_disabled;
// Bolts, energy balls and the line behind an arrow: one clean colour with a white middle. COLOR.a: how much it glows.
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	vec3 n = abs(at) * 2.0;
	float edge = max(min(n.x, n.y), max(min(n.y, n.z), min(n.x, n.z))); // 0 in the middle of a face, 1 along its edges
	vec3 c = COLOR.rgb;
	ALBEDO = mix(c, mix(c, vec3(1.0), 0.72), step(edge, 0.55)) * (1.0 + COLOR.a * 0.9);
}
