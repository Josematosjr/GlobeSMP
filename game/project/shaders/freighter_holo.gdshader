shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// Pictures of light that hang in the air. UV.x: strength, UV.y: number of the room it stands for, -1 for none.
uniform float hot = -5.0; // the room where something is wrong
uniform float seen = 1.0;
varying flat vec2 what;
varying vec3 col;
varying float high;
void vertex() { what = UV; col = pow(COLOR.rgb, vec3(2.2)); high = VERTEX.y; }
void fragment() {
	bool bad = abs(what.y - hot) < 0.4;
	vec3 c = bad ? vec3(1.0, 0.12, 0.06) * (0.5 + 1.2 * step(0.5, fract(TIME * 1.6))) : col;
	ALBEDO = c * what.x * 0.72 * (0.82 + 0.18 * sin(high * 90.0 - TIME * 6.0)) * (0.94 + 0.06 * sin(TIME * 23.0)) * seen;
}
