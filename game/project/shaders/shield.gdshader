shader_type spatial;
// The shield of a ship, seen for a moment when something hits it: bright at the rim, with rings that run over it.
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
uniform float power = 0.0;
varying vec3 at;
void vertex() { at = VERTEX; }
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float ring = smoothstep(0.86, 1.0, sin((at.z * 1.4 + power * 2.0) * 9.0)) * 0.35;
	ALBEDO = vec3(0.25, 0.85, 1.0) * (rim + ring * (0.25 + rim)) * power * 0.9;
}
